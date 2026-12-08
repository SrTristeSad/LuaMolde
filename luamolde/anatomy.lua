-- Procedural internal volumes fitted to labelled bones in the rest mesh.
local A={}
local Rig=require('luamolde.rig')
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function num(x,d,lo,hi)
  if x==nil then x=d end
  assert(finite(x) and x>=lo and x<=hi,'invalid anatomy parameter');return x
end
local profiles={
  limb={{'core','rigid',{0,0,0},{.28,.95,.28}}, {'muscle','muscle',{0,0,0},{.78,.82,.78}}},
  torso={{'frame','rigid',{0,.2,0},{.58,.65,.48}}, {'abdomen','muscle',{0,-.35,-.15},{.7,.42,.64}}, {'padding','soft',{0,0,0},{.88,.88,.88}}},
  head={{'skull','rigid',{0,.12,.08},{.8,.78,.73}}, {'nose','cartilage',{0,-.08,-.68},{.16,.22,.22}}, {'cheekL','soft',{-.45,-.28,-.42},{.3,.28,.32}}, {'cheekR','soft',{.45,-.28,-.42},{.3,.28,.32}}},
  joint={{'support','cartilage',{0,0,0},{.72,.7,.72}}}
}
local detailed=require('luamolde.anatomy_profiles')
for name,rules in pairs(detailed.profiles) do profiles[name]=rules end
local materials={rigid=1,cartilage=.8,muscle=.55,soft=.25,fat=.15}
local function localPoint(b,p)
  local x,y,z=p[1]-b.origin[1],p[2]-b.origin[2],p[3]-b.origin[3]
  local m=b.matrix;local q={}
  for j=1,3 do q[j]=m[1][j]*x+m[2][j]*y+m[3][j]*z end
  return q
end
local function worldPoint(b,p)
  local q={};for j=1,3 do local m=b.matrix[j];q[j]=b.origin[j]+m[1]*p[1]+m[2]*p[2]+m[3]*p[3] end;return q
end
function A.new(binding,roles,options)
  assert(type(roles)=='table','bone roles required');options=options or {}
  local rig=binding.rig
  local muscle=num(options.muscle,1,.1,2)
  local padding=num(options.padding,1,.1,2)
  local threshold=num(options.minWeight,.35,0.01,1)
  local features={}
  for name,value in pairs(options.features or {}) do
    assert(detailed.features[name],'unknown anatomy feature: '..tostring(name))
    features[name]=num(value,1,.25,2)
  end
  local model={binding=binding,volumes={},byPoint={}}
  for name,role in pairs(roles) do assert(rig.names[name] and profiles[role],'unknown anatomy bone or role') end
  for index,b in ipairs(rig.bones) do
    local role=roles[b.name]
    if role then
      local lo,hi={math.huge,math.huge,math.huge},{-math.huge,-math.huge,-math.huge}
      local ids={}
      for id,p in pairs(binding.points) do
        for _,e in ipairs(p.entries) do
          if e.index==index and e.weight>=threshold then
            ids[#ids+1]=id
            for j=1,3 do lo[j]=math.min(lo[j],e.localPoint[j]);hi[j]=math.max(hi[j],e.localPoint[j]) end
          end
        end
      end
      assert(#ids>=4,'not enough skin samples for bone '..b.name)
      local center,half={},{}
      for j=1,3 do center[j]=(lo[j]+hi[j])/2;half[j]=(hi[j]-lo[j])/2;assert(half[j]>1e-8,'degenerate anatomy bounds') end
      for _,rule in ipairs(profiles[role]) do
        local kind=rule[2];local scale=kind=='muscle' and muscle or (kind=='soft' or kind=='fat') and padding or 1
        local feature=rule[5]
        if feature then scale=scale*(features[feature] or 1) end
        local v={name=b.name..'.'..rule[1],kind=kind,bone=index,center={},radii={},rigidity=materials[kind],feature=feature}
        for j=1,3 do v.center[j]=center[j]+half[j]*rule[3][j];v.radii[j]=half[j]*rule[4][j]*scale end
        model.volumes[#model.volumes+1]=v
        for _,id in ipairs(ids) do
          local list=model.byPoint[id] or {};model.byPoint[id]=list;list[#list+1]=v
        end
      end
    end
  end
  return model
end
-- Expose volumes in the current pose, for inspection or a renderer.
function A.volumes(model,pose)
  assert(pose.rig==model.binding.rig,'incompatible pose')
  local out={}
  for i,v in ipairs(model.volumes) do
    local b=pose.bones[v.bone]
    out[i]={name=v.name,kind=v.kind,center=worldPoint(b,v.center),radii={v.radii[1],v.radii[2],v.radii[3]},matrix=b.matrix,rigidity=v.rigidity,feature=v.feature}
  end
  return out
end
local function measure(v,b,p)
  local q=localPoint(b,p);local d={};local n=0
  for j=1,3 do d[j]=q[j]-v.center[j];n=n+(d[j]/v.radii[j])^2 end
  return math.sqrt(n),d
end
-- Project penetrant skin samples to internal ellipsoids. Optional source is
-- an already deformed mesh (e.g. Muscle.deform); physical IDs must match.
function A.deform(model,pose,source,iterations)
  assert(pose.rig==model.binding.rig,'incompatible pose')
  iterations=num(iterations,8,1,64);assert(iterations%1==0,'integer iterations required')
  source=source or Rig.deform(model.binding,pose)
  local rest=model.binding.mesh
  assert(#source.vertices==#rest.vertices,'incompatible source mesh')
  local out={};for k,v in pairs(source) do out[k]=v end;out.vertices={}
  local positions={};local moved,remaining,maxPenetration=0,0,0
  for i,v in ipairs(source.vertices) do
    local id=v.physical;assert(id==rest.vertices[i].physical,'incompatible source vertex')
    assert(finite(v.x) and finite(v.y) and finite(v.z),'invalid source position')
    if not positions[id] then
      local p={v.x,v.y,v.z};local list=model.byPoint[id] or {};local changed=false
      for _=1,iterations do
        local hit=false
        for _,vol in ipairs(list) do
          local b=pose.bones[vol.bone];local n,d=measure(vol,b,p)
          if n<1-1e-9 then
            if n<1e-12 then d={vol.radii[1],0,0};n=1 end
            local q={};for j=1,3 do q[j]=vol.center[j]+d[j]/n end
            p=worldPoint(b,q);hit=true;changed=true
          end
        end
        if not hit then break end
      end
      local pen=0
      for _,vol in ipairs(list) do local n=measure(vol,pose.bones[vol.bone],p);pen=math.max(pen,1-n) end
      if pen>1e-7 then remaining=remaining+1;maxPenetration=math.max(maxPenetration,pen) end
      if changed then moved=moved+1 end;positions[id]=p
    end
    local w={};for k,x in pairs(v) do w[k]=x end
    local p=positions[id];w.x,w.y,w.z=p[1],p[2],p[3];out.vertices[i]=w
  end
  out.physical=nil;out.report=nil;out.frames=nil
  return out,{moved=moved,remaining=remaining,maxNormalizedPenetration=maxPenetration}
end
return A
