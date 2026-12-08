-- Generate a rig from labelled spatial landmarks and bind a welded mesh.
local R=require('luamolde.rig')
local A={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function vec(v) assert(type(v)=='table' and finite(v[1]) and finite(v[2]) and finite(v[3]),'invalid landmark');return {v[1],v[2],v[3]} end
local function sub(a,b) return {a[1]-b[1],a[2]-b[2],a[3]-b[3]} end
local function mul(a,s) return {a[1]*s,a[2]*s,a[3]*s} end
local function dot(a,b) return a[1]*b[1]+a[2]*b[2]+a[3]*b[3] end
local function cross(a,b) return {a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]} end
local function unit(a) local n=math.sqrt(dot(a,a));assert(n>1e-9 and finite(n),'degenerate direction');return mul(a,1/n),n end
local function atan2(y,x)
  if x>0 then return math.atan(y/x) elseif x<0 then return math.atan(y/x)+(y>=0 and math.pi or -math.pi) elseif y~=0 then return y>0 and math.pi/2 or -math.pi/2 end
  return 0
end
local function euler(x,y,z)
  local b=math.asin(math.max(-1,math.min(1,-x[3])))
  local a,c
  if math.abs(math.cos(b))>1e-7 then a=atan2(y[3],z[3]);c=atan2(x[2],x[1])
  else a=0;c=atan2(-y[1],y[2]) end
  return {math.deg(a),math.deg(b),math.deg(c)}
end
local function localVector(frame,v)
  return {dot(frame.x,v),dot(frame.y,v),dot(frame.z,v)}
end
function A.generate(markers,bones)
  assert(type(markers)=='table' and type(bones)=='table' and #bones>0,'landmarks and bones required')
  local specs,frames,roles={},{},{}
  for i,b in ipairs(bones) do
    assert(type(b.name)=='string' and b.name~='' and not frames[b.name],'invalid bone name')
    local p,q=vec(markers[b.from]),vec(markers[b.to]);local y,length=unit(sub(q,p))
    local hint=b.back and vec(b.back) or {0,0,1}
    local z=sub(hint,mul(y,dot(hint,y)))
    if dot(z,z)<1e-12 and not b.back then hint={1,0,0};z=sub(hint,mul(y,dot(hint,y))) end
    z=unit(z);local x=unit(cross(y,z));z=cross(x,y)
    local parent=b.parent and frames[b.parent]
    assert((i==1 and not b.parent) or (i>1 and parent),'parent must precede child')
    local lx,ly,lz,offset=x,y,z,p
    if parent then lx,ly,lz=localVector(parent,x),localVector(parent,y),localVector(parent,z);offset=localVector(parent,sub(p,parent.origin)) end
    specs[i]={name=b.name,parent=b.parent,length=length,offset=offset,rest=euler(lx,ly,lz),min=b.min,max=b.max}
    frames[b.name]={origin=p,x=x,y=y,z=z};roles[b.name]=b.role
  end
  return R.new(specs),roles
end
local function distance2(p,b)
  local d=sub(b.tip,b.origin);local v=sub(p,b.origin)
  local t=math.max(0,math.min(1,dot(v,d)/dot(d,d)))
  local q=sub(v,mul(d,t));return dot(q,q)
end
-- Optional parts map restricts candidates for each mesh part. At a shared
-- physical vertex, candidate sets are unioned to avoid opening the seam.
function A.weights(rig,mesh,options)
  options=options or {};local count=options.maxInfluences or 4;local smooth=options.smooth or .1
  assert(finite(count) and count%1==0 and count>=1 and count<=8,'invalid influence count')
  assert(finite(smooth) and smooth>0,'invalid smoothing distance')
  local groups=options.parts or {};local allowed={}
  for part,names in pairs(groups) do
    assert(type(names)=='table' and #names>0,'empty part bone list');local set={};allowed[part]=set
    for _,name in ipairs(names) do local i=assert(rig.names[name],'unknown part bone');set[i]=true end
  end
  local points={}
  for _,v in ipairs(mesh.vertices) do
    local id=v.physical;assert(finite(id) and id>0 and id%1==0,'missing physical ID')
    local p=vec({v.x,v.y,v.z});local entry=points[id]
    if not entry then entry={p=p,set={}};points[id]=entry else local d=sub(p,entry.p);assert(dot(d,d)<=1e-12,'unwelded physical vertex') end
    local group=allowed[v.part]
    if not group then entry.all=true else for i in pairs(group) do entry.set[i]=true end end
  end
  local out={}
  for id,entry in pairs(points) do
    local candidates={}
    for i,b in ipairs(rig.rest.bones) do if entry.all or entry.set[i] then candidates[#candidates+1]={i=i,d=distance2(entry.p,b)} end end
    table.sort(candidates,function(a,b) if a.d==b.d then return a.i<b.i end;return a.d<b.d end)
    local w,sum={},0;local base=candidates[1].d+smooth^2
    for j=1,math.min(count,#candidates) do local c=candidates[j];local value=(base/(c.d+smooth^2))^2;w[rig.bones[c.i].name]=value;sum=sum+value end
    for name,value in pairs(w) do w[name]=value/sum end;out[id]=w
  end
  return out
end
function A.bind(markers,bones,mesh,options)
  local rig,roles=A.generate(markers,bones)
  local weights=A.weights(rig,mesh,options)
  return R.bind(rig,mesh,weights),roles,weights
end
return A
