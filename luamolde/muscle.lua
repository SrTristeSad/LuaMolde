-- Local muscle bulges driven by skeletal attachment length; pure Lua.
local Rig=require('luamolde.rig')
local M={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function number(x,default,lo,hi)
  if x==nil then x=default end
  assert(finite(x) and x>=lo and x<=hi,'invalid muscle parameter')
  return x
end
local function vec(v)
  assert(type(v)=='table' and finite(v[1]) and finite(v[2]) and finite(v[3]),'invalid attachment')
  return {v[1],v[2],v[3]}
end
local function apply(m,v)
  local r={};for i=1,3 do r[i]=m[i][1]*v[1]+m[i][2]*v[2]+m[i][3]*v[3] end;return r
end
local function anchor(rig,s)
  assert(type(s)=='table' and rig.names[s.bone],'unknown attachment bone')
  return {index=rig.names[s.bone],point=vec(s.point)}
end
local function world(pose,a)
  local b=pose.bones[a.index];local p=apply(b.matrix,a.point)
  for i=1,3 do p[i]=p[i]+b.origin[i] end;return p
end
local function distance(a,b)
  return math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2)
end
function M.new(binding,spec)
  assert(type(spec)=='table','muscles required')
  local rig=binding.rig
  local model={binding=binding,muscles={},names={}}
  for i,s in ipairs(spec) do
    assert(type(s.name)=='string' and s.name~='' and not model.names[s.name],'invalid muscle name')
    local bone=assert(rig.names[s.bone],'unknown region bone')
    local length=rig.bones[bone].length
    local y0=number(s.y0,0,0,length);local y1=number(s.y1,length,0,length)
    assert(y1>y0,'empty muscle region')
    local a,b=anchor(rig,s.from),anchor(rig,s.to)
    local rest=distance(world(rig.rest,a),world(rig.rest,b))
    assert(finite(rest) and rest>1e-8,'coincident muscle attachments')
    local m={name=s.name,bone=bone,from=a,to=b,restLength=rest,
      maxShortening=number(s.maxShortening,.25,.001,.8),
      gain=number(s.gain,1,0,2),response=number(s.response,12,0,1000),
      stiffness=number(s.stiffness,0,0,1e9),offsets={}}
    local direction=s.direction and vec(s.direction)
    if direction then
      local n=math.sqrt(direction[1]^2+direction[3]^2)
      assert(n>1e-8,'direction must have a radial component')
      direction={direction[1]/n,0,direction[3]/n}
    end
    for id,p in pairs(binding.points) do
      for _,e in ipairs(p.entries) do if e.index==bone then
        local v=e.localPoint;local t=(v[2]-y0)/(y1-y0)
        if t>0 and t<1 then
          local w=math.sin(math.pi*t)^2*e.weight
          if direction then
            local n=math.sqrt(v[1]^2+v[3]^2)
            w=n>1e-8 and w*math.max(0,(v[1]*direction[1]+v[3]*direction[3])/n)^2 or 0
          end
          if w>0 then m.offsets[id]={v[1]*w,0,v[3]*w} end
        end
      end end
    end
    model.muscles[i]=m;model.names[m.name]=i
  end
  return model
end
function M.state(model)
  local state={model=model,activation={}}
  for i=1,#model.muscles do state.activation[i]=0 end
  return state
end
-- dt=nil gives an immediate pose evaluation; dt>=0 smooths activation.
-- Tension is a diagnostic scalar, not a force applied to the skeleton.
function M.update(model,state,pose,dt,overrides)
  assert(state.model==model and pose.rig==model.binding.rig,'incompatible muscle state or pose')
  assert(dt==nil or (finite(dt) and dt>=0),'invalid dt')
  overrides=overrides or {}
  for name,value in pairs(overrides) do assert(model.names[name] and finite(value) and value>=0 and value<=1,'invalid activation override') end
  local report={}
  for i,m in ipairs(model.muscles) do
    local len=distance(world(pose,m.from),world(pose,m.to))
    local strain=len/m.restLength-1
    local target=overrides[m.name]
    if target==nil then target=math.max(0,math.min(1,-strain/m.maxShortening)) end
    local a=target
    if dt~=nil then a=target+(state.activation[i]-target)*math.exp(-m.response*dt) end
    state.activation[i]=a
    -- Circular cross-section approximation: A*L constant during shortening.
    local bulge=m.gain*(1/math.sqrt(1-m.maxShortening*a)-1)
    report[m.name]={length=len,strain=strain,target=target,activation=a,bulge=bulge,tension=m.stiffness*math.max(0,len-m.restLength)}
  end
  return report
end
function M.deform(model,state,pose)
  assert(state.model==model and pose.rig==model.binding.rig,'incompatible muscle state or pose')
  local out=Rig.deform(model.binding,pose);local offsets={}
  for i,m in ipairs(model.muscles) do
    local a=state.activation[i]
    assert(finite(a) and a>=0 and a<=1,'invalid activation state')
    local factor=m.gain*(1/math.sqrt(1-m.maxShortening*a)-1)
    for id,localOffset in pairs(m.offsets) do
      local v=apply(pose.bones[m.bone].matrix,localOffset)
      local p=offsets[id] or {0,0,0};offsets[id]=p
      for j=1,3 do p[j]=p[j]+v[j]*factor end
    end
  end
  for _,v in ipairs(out.vertices) do
    local p=offsets[v.physical]
    if p then v.x,v.y,v.z=v.x+p[1],v.y+p[2],v.z+p[3] end
  end
  return out
end
return M
