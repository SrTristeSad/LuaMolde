-- Bounded strain correction on welded vertices. No engine dependencies.
local S={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function num(x,d,lo,hi)
  if x==nil then x=d end
  assert(finite(x) and x>=lo and x<=hi,'invalid skin parameter');return x
end
local function point(v)
  assert(finite(v.x) and finite(v.y) and finite(v.z),'invalid skin vertex')
  return {v.x,v.y,v.z}
end
local function dist(a,b)
  local x,y,z=b[1]-a[1],b[2]-a[2],b[3]-a[3]
  return math.sqrt(x*x+y*y+z*z),x,y,z
end
local function copy(t) local o={};for k,v in pairs(t) do o[k]=v end;return o end
function S.new(mesh)
  local m={mesh=mesh,ids={},index={},rest={},edges={},sizes={}}
  for i,v in ipairs(mesh.vertices) do
    local id=v.physical;assert(finite(id) and id>0 and id%1==0,'invalid physical ID')
    local p=point(v);local k=m.index[id]
    if k then assert(dist(p,m.rest[k])<=1e-7,'unwelded rest vertex')
    else k=#m.ids+1;m.index[id]=k;m.ids[k]=id;m.rest[k]=p end
  end
  local seen,counts={},{}
  for i=1,#m.ids do m.sizes[i]=0;counts[i]=0 end
  for _,f in ipairs(mesh.faces) do
    assert(#f==3,'triangular faces required')
    for j=1,3 do
      local a=m.index[assert(mesh.vertices[f[j]]).physical]
      local b=m.index[assert(mesh.vertices[f[j%3+1]]).physical]
      assert(a~=b,'degenerate physical edge')
      if a>b then a,b=b,a end
      local key=a..':'..b
      if not seen[key] then
        seen[key]=true;local d=dist(m.rest[a],m.rest[b]);assert(d>1e-9,'zero rest edge')
        m.edges[#m.edges+1]={a=a,b=b,length=d}
        m.sizes[a]=m.sizes[a]+d;m.sizes[b]=m.sizes[b]+d;counts[a]=counts[a]+1;counts[b]=counts[b]+1
      end
    end
  end
  for i=1,#m.ids do assert(counts[i]>0,'isolated physical vertex');m.sizes[i]=m.sizes[i]/counts[i] end
  return m
end
-- Blend regional correction mobility by the existing normalized skin weights.
-- Zero freezes the point for this correction stage; one is the old behavior.
function S.mobility(binding,byBone,default)
  byBone=byBone or {};default=num(default,1,0,1)
  local byIndex={}
  for name,value in pairs(byBone) do
    local i=assert(binding.rig.names[name],'unknown mobility bone')
    byIndex[i]=num(value,nil,0,1)
  end
  local result={}
  for id,p in pairs(binding.points) do
    local value=0
    for _,e in ipairs(p.entries) do
      local q=byIndex[e.index];if q==nil then q=default end
      value=value+q*e.weight
    end
    result[id]=math.max(0,math.min(1,value))
  end
  return result
end
local function errors(model,p,lo,hi)
  local short,long,loss=0,0,0
  for _,e in ipairs(model.edges) do
    local ratio=dist(p[e.a],p[e.b])/e.length
    if ratio<lo then short=short+1;loss=loss+(lo-ratio)^2
    elseif ratio>hi then long=long+1;loss=loss+(ratio-hi)^2 end
  end
  return {compressed=short,stretched=long,error=loss}
end
function S.correct(model,source,options)
  options=options or {};local lo=num(options.minRatio,.8,.01,1);local hi=num(options.maxRatio,1.3,1,10)
  local iterations=num(options.iterations,5,0,32);assert(iterations%1==0,'integer iterations required')
  local strength=num(options.strength,.65,0,1);local limit=num(options.maxOffset,.4,0,2)
  local pins=options.pins or {};for id in pairs(pins) do assert(model.index[id],'unknown pinned vertex') end
  local mobility=options.mobility or {};for id,value in pairs(mobility) do assert(model.index[id],'unknown mobility vertex');num(value,nil,0,1) end
  local movable={}
  for i,id in ipairs(model.ids) do
    movable[i]=pins[id] and 0 or (mobility[id] or 1)
  end
  assert(#source.vertices==#model.mesh.vertices,'incompatible skin mesh')
  local p,anchor={},{}
  for i,v in ipairs(source.vertices) do
    assert(v.physical==model.mesh.vertices[i].physical,'incompatible vertex order')
    local k=model.index[v.physical];local q=point(v)
    if p[k] then assert(dist(p[k],q)<=1e-7,'unwelded source vertex')
    else p[k]=q;anchor[k]={q[1],q[2],q[3]} end
  end
  local before=errors(model,p,lo,hi);local best=before
  for _=1,iterations do
    local delta,counts={},{}
    for i=1,#p do delta[i]={0,0,0};counts[i]=0 end
    for _,e in ipairs(model.edges) do
      local a,b=e.a,e.b;local d,x,y,z=dist(p[a],p[b]);local goal=math.max(lo*e.length,math.min(hi*e.length,d))
      local wa,wb=movable[a],movable[b]
      if d>1e-9 and math.abs(d-goal)>1e-9 and wa+wb>0 then
        local count=(wa>0 and 1 or 0)+(wb>0 and 1 or 0)
        local f=(d-goal)/d/count;local q={x*f,y*f,z*f}
        if wa>0 then counts[a]=counts[a]+1;for j=1,3 do delta[a][j]=delta[a][j]+q[j]*wa end end
        if wb>0 then counts[b]=counts[b]+1;for j=1,3 do delta[b][j]=delta[b][j]-q[j]*wb end end
      end
    end
    local candidate={}
    for i,v in ipairs(p) do
      local q={};local f=counts[i]>0 and strength/counts[i] or 0
      for j=1,3 do q[j]=v[j]+delta[i][j]*f end
      local d,x,y,z=dist(anchor[i],q);local max=limit*model.sizes[i]*movable[i]
      if d>max and d>0 then q={anchor[i][1]+x*max/d,anchor[i][2]+y*max/d,anchor[i][3]+z*max/d} end
      candidate[i]=q
    end
    local report=errors(model,candidate,lo,hi)
    if report.error>=best.error-1e-12 then break end
    p,best=candidate,report
  end
  local out=copy(source);out.vertices={}
  for i,v in ipairs(source.vertices) do local q=p[model.index[v.physical]];local w=copy(v);w.x,w.y,w.z=q[1],q[2],q[3];out.vertices[i]=w end
  out.physical=nil;out.report=nil;out.frames=nil
  return out,{before=before,after=best}
end
return S
