-- Hierarchical rigid bones and linear blend skinning. Degrees, local +Y bones.
local R={}
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function vec(v)
  assert(type(v)=='table' and finite(v[1]) and finite(v[2]) and finite(v[3]),'invalid vector')
  return {v[1],v[2],v[3]}
end
local function add(a,b) return {a[1]+b[1],a[2]+b[2],a[3]+b[3]} end
local function sub(a,b) return {a[1]-b[1],a[2]-b[2],a[3]-b[3]} end
local function mul(a,s) return {a[1]*s,a[2]*s,a[3]*s} end
local function dot(a,b) return a[1]*b[1]+a[2]*b[2]+a[3]*b[3] end
local function apply(m,v) return {dot(m[1],v),dot(m[2],v),dot(m[3],v)} end
local function transpose(m)
  return {{m[1][1],m[2][1],m[3][1]},{m[1][2],m[2][2],m[3][2]},{m[1][3],m[2][3],m[3][3]}}
end
local function mm(a,b)
  local t=transpose(b);local m={}
  for i=1,3 do m[i]={dot(a[i],t[1]),dot(a[i],t[2]),dot(a[i],t[3])} end
  return m
end
local function rotation(v)
  local x,y,z=math.rad(v[1]),math.rad(v[2]),math.rad(v[3])
  local a,b,c,d,e,f=math.cos(x),math.sin(x),math.cos(y),math.sin(y),math.cos(z),math.sin(z)
  return mm({{e,-f,0},{f,e,0},{0,0,1}},mm({{c,0,d},{0,1,0},{-d,0,c}},{{1,0,0},{0,a,-b},{0,b,a}}))
end
function R.new(spec)
  assert(type(spec)=='table' and #spec>0,'bones required')
  local rig={bones={},names={}}
  for i,b in ipairs(spec) do
    assert(type(b.name)=='string' and b.name~='' and not rig.names[b.name],'invalid or duplicate bone name')
    assert(finite(b.length) and b.length>0,'invalid bone length')
    local parent=b.parent and rig.names[b.parent]
    assert((i==1 and not b.parent) or (i>1 and parent),'parent must precede child')
    local lo=vec(b.min or {-180,-180,-180});local hi=vec(b.max or {180,180,180})
    for j=1,3 do assert(lo[j]<=0 and hi[j]>=0 and lo[j]>=-180 and hi[j]<=180,'invalid limits') end
    local offset=vec(b.offset or {0,parent and rig.bones[parent].length or 0,0})
    rig.bones[i]={name=b.name,parent=parent,length=b.length,offset=offset,rest=rotation(vec(b.rest or {0,0,0})),min=lo,max=hi}
    rig.names[b.name]=i
  end
  rig.rest=R.pose(rig)
  return rig
end
function R.pose(rig,angles,translation)
  angles=angles or {};translation=vec(translation or {0,0,0})
  for name in pairs(angles) do assert(rig.names[name],'unknown bone: '..tostring(name)) end
  local pose={rig=rig,bones={}}
  for i,b in ipairs(rig.bones) do
    local a=vec(angles[b.name] or {0,0,0})
    for j=1,3 do a[j]=math.max(b.min[j],math.min(b.max[j],a[j])) end
    local m=mm(b.rest,rotation(a));local origin
    if b.parent then
      local p=pose.bones[b.parent];origin=add(p.origin,apply(p.matrix,b.offset));m=mm(p.matrix,m)
    else origin=add(translation,b.offset) end
    pose.bones[i]={origin=origin,tip=add(origin,apply(m,{0,b.length,0})),matrix=m,angles=a}
  end
  return pose
end
-- Weights are keyed by physical vertex ID, then by bone name.
-- Explicit authoring avoids guessing anatomical influences from distance.
function R.bind(rig,mesh,weights)
  assert(type(weights)=='table','weights required')
  local binding={rig=rig,mesh=mesh,points={}}
  for _,v in ipairs(mesh.vertices) do
    local id=v.physical;assert(type(id)=='number' and id%1==0 and id>0,'missing physical ID')
    local p=vec({v.x,v.y,v.z});local old=binding.points[id]
    if old then assert(dot(sub(p,old.rest),sub(p,old.rest))<=1e-12,'unwelded physical vertex')
    else
      local w=weights[id];assert(type(w)=='table','missing vertex weights')
      local sum=0;local entries={}
      for name,value in pairs(w) do
        local index=rig.names[name];assert(index and finite(value) and value>=0,'invalid weight')
        if value>0 then entries[#entries+1]={index=index,weight=value};sum=sum+value end
      end
      assert(finite(sum) and sum>0,'zero or invalid weight sum')
      table.sort(entries,function(a,b) return a.index<b.index end)
      for _,e in ipairs(entries) do
        local rest=rig.rest.bones[e.index];e.weight=e.weight/sum
        e.localPoint=apply(transpose(rest.matrix),sub(p,rest.origin))
      end
      binding.points[id]={rest=p,entries=entries}
    end
  end
  return binding
end
function R.deform(binding,pose)
  assert(pose.rig==binding.rig,'pose belongs to another rig')
  local positions={}
  for id,p in pairs(binding.points) do
    local result={0,0,0}
    for _,e in ipairs(p.entries) do
      local bone=pose.bones[e.index]
      result=add(result,mul(add(bone.origin,apply(bone.matrix,e.localPoint)),e.weight))
    end
    positions[id]=result
  end
  local out={};for k,v in pairs(binding.mesh) do out[k]=v end;out.vertices={}
  for i,v in ipairs(binding.mesh.vertices) do
    local copy={};for k,x in pairs(v) do copy[k]=x end
    local p=positions[v.physical];copy.x,copy.y,copy.z=p[1],p[2],p[3];out.vertices[i]=copy
  end
  out.physical=nil;out.report=nil;out.frames=nil -- cached geometric data is stale
  return out
end
return R
