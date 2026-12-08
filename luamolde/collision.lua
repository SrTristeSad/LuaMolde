-- Conservative oriented-box proxies for anatomy ellipsoids.
local Rig=require('luamolde.rig')
local Anatomy=require('luamolde.anatomy')
local C={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function num(x,d,lo,hi)
  if x==nil then x=d end
  assert(finite(x) and x>=lo and x<=hi,'invalid collision parameter');return x
end
local function vec(v)
  assert(type(v)=='table' and finite(v[1]) and finite(v[2]) and finite(v[3]),'invalid collision vector')
  return {v[1],v[2],v[3]}
end
local function dot(a,b) return a[1]*b[1]+a[2]*b[2]+a[3]*b[3] end
local function cross(a,b) return {a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]} end
local function sub(a,b) return {a[1]-b[1],a[2]-b[2],a[3]-b[3]} end
local function axes(v)
  local m=v.matrix;local a={}
  for j=1,3 do a[j]={m[1][j],m[2][j],m[3][j]} end
  return a
end
local function radius(v,a,n)
  return v.radii[1]*math.abs(dot(a[1],n))+v.radii[2]*math.abs(dot(a[2],n))+v.radii[3]*math.abs(dot(a[3],n))
end
-- Separating axis test: touching within epsilon is not a collision.
function C.overlap(a,b,epsilon)
  epsilon=num(epsilon,1e-6,0,1e9)
  local aa,bb=axes(a),axes(b);local d=sub(b.center,a.center)
  local minDepth=math.huge;local normal
  local function test(n)
    local length=math.sqrt(dot(n,n));if length<1e-10 then return true end
    n={n[1]/length,n[2]/length,n[3]/length}
    local separation=dot(d,n)
    local depth=radius(a,aa,n)+radius(b,bb,n)-math.abs(separation)
    if depth<=epsilon then return false end
    if depth<minDepth then
      minDepth=depth;normal=separation<0 and {-n[1],-n[2],-n[3]} or n
    end
    return true
  end
  for i=1,3 do if not test(aa[i]) or not test(bb[i]) then return false end end
  for i=1,3 do for j=1,3 do if not test(cross(aa[i],bb[j])) then return false end end end
  return true,minDepth,normal
end
function C.new(anatomy,options)
  options=options or {};local rig=anatomy.binding.rig
  local model={anatomy=anatomy,pairs={},epsilon=num(options.epsilon,1e-6,0,1e9)}
  local names,excluded={},{}
  for i,v in ipairs(anatomy.volumes) do assert(not names[v.name],'duplicate volume name');names[v.name]=i end
  local function key(a,b) return math.min(a,b)..':'..math.max(a,b) end
  for _,p in ipairs(options.ignore or {}) do
    local a,b=assert(names[p[1]],'unknown ignored volume'),assert(names[p[2]],'unknown ignored volume')
    assert(a~=b,'invalid ignored pair');excluded[key(a,b)]=true
  end
  for i,a in ipairs(anatomy.volumes) do for j=i+1,#anatomy.volumes do
    local b=anatomy.volumes[j]
    local adjacent=rig.bones[a.bone].parent==b.bone or rig.bones[b.bone].parent==a.bone
    if a.bone~=b.bone and (options.includeAdjacent or not adjacent) and not excluded[key(i,j)] then
      model.pairs[#model.pairs+1]={i,j}
    end
  end end
  return model
end
function C.check(model,pose,volumes)
  assert(pose.rig==model.anatomy.binding.rig,'incompatible collision pose')
  volumes=volumes or Anatomy.volumes(model.anatomy,pose)
  assert(#volumes==#model.anatomy.volumes,'incompatible volume count')
  for i,v in ipairs(volumes) do assert(v.name==model.anatomy.volumes[i].name,'incompatible volume order') end
  local hits={}
  for _,p in ipairs(model.pairs) do
    local a,b=volumes[p[1]],volumes[p[2]]
    local hit,depth,normal=C.overlap(a,b,model.epsilon)
    if hit then hits[#hits+1]={a=a.name,b=b.name,depth=depth,normal=normal} end
  end
  return {clear=#hits==0,hits=hits,pairs=#model.pairs}
end
-- Sample a path from an accepted pose; stop at its first blocked sample.
-- This is not continuous collision detection and cannot resolve an initial overlap.
function C.guard(model,from,to,options)
  options=options or {};local rig=model.anatomy.binding.rig
  local steps=num(options.steps,32,1,256);assert(steps%1==0,'integer steps required')
  local refinements=num(options.refinements,10,0,24);assert(refinements%1==0,'integer refinements required')
  local a=Rig.pose(rig,from.angles,vec(from.translation or {0,0,0}))
  local b=Rig.pose(rig,to.angles,vec(to.translation or {0,0,0}))
  local ta,tb=from.translation or {0,0,0},to.translation or {0,0,0}
  local function sample(t)
    local angles,translation={},{}
    for i,bone in ipairs(rig.bones) do
      local x,y=a.bones[i].angles,b.bones[i].angles;local v={}
      for j=1,3 do v[j]=x[j]+(y[j]-x[j])*t end;angles[bone.name]=v
    end
    for j=1,3 do translation[j]=ta[j]+(tb[j]-ta[j])*t end
    return Rig.pose(rig,angles,translation),angles,translation
  end
  local start=C.check(model,a)
  if not start.clear then local p,ang,tr=sample(0);return p,{fraction=0,blocked=true,initialOverlap=true,hits=start.hits,angles=ang,translation=tr} end
  local lo=0;local blocked
  for i=1,steps do
    local t=i/steps;local p=sample(t);local report=C.check(model,p)
    if not report.clear then
      blocked=report;local hi=t
      for _=1,refinements do
        local mid=(lo+hi)/2;local midpoint=sample(mid);local check=C.check(model,midpoint)
        if check.clear then lo=mid else hi=mid;blocked=check end
      end
      break
    end
    lo=t
  end
  local p,ang,tr=sample(lo)
  return p,{fraction=lo,blocked=blocked~=nil,initialOverlap=false,hits=blocked and blocked.hits or {},angles=ang,translation=tr}
end
return C
