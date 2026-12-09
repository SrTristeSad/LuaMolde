-- Two calibrated orthographic drawings -> elliptical sections and landmarks.
-- Pixel coordinates use image edges (0..width, 0..height); world +Y is up.
local Pattern=require('luamolde.pattern')
local Mesh=require('luamolde.mesh')
local AutoRig=require('luamolde.autorig')
local D={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function bounded(x,a,b) return finite(x) and x>=a and x<=b end
local function copy(t) local r={};for k,v in pairs(t) do r[k]=v end;return r end
local function view(v,height)
  assert(type(v)=='table' and finite(v.width) and finite(v.height) and v.width>0 and v.height>0,'invalid image dimensions')
  assert(bounded(v.originX,0,v.width) and bounded(v.top,0,v.height) and bounded(v.bottom,0,v.height) and v.top<v.bottom,'invalid image calibration')
  return {width=v.width,height=v.height,originX=v.originX,top=v.top,bottom=v.bottom,scale=height/(v.bottom-v.top)}
end
function D.new(spec)
  assert(type(spec)=='table' and finite(spec.height) and spec.height>0,'positive world height required')
  local tolerance=spec.tolerance
  if tolerance==nil then tolerance=.01 end
  assert(bounded(tolerance,0,.1),'invalid alignment tolerance')
  return {height=spec.height,front=view(spec.front,spec.height),side=view(spec.side,spec.height),tolerance=tolerance}
end
local function xy(v,x,y)
  assert(bounded(x,0,v.width) and bounded(y,v.top,v.bottom),'point outside calibrated drawing')
  return (x-v.originX)*v.scale,(v.bottom-y)*v.scale
end
local function aligned(m,a,b)
  assert(math.abs(a-b)<=m.height*m.tolerance+1e-9,'front and side heights disagree')
  return (a+b)*.5
end
function D.landmarks(m,labels)
  local out={}
  for name,p in pairs(labels) do
    assert(type(name)=='string' and name~='' and type(p.front)=='table' and type(p.side)=='table','invalid landmark')
    local x,y=xy(m.front,p.front[1],p.front[2])
    local z,t=xy(m.side,p.side[1],p.side[2])
    out[name]={x,aligned(m,y,t),z}
  end
  return out
end
local function interval(v,row)
  assert(type(row)=='table','contour row required')
  local a,y=xy(v,row[1],row[3]);local b=xy(v,row[2],row[3])
  assert(b>a,'positive contour width required')
  return (a+b)*.5,(b-a)*.5,y
end
-- Front/side row records are {left pixel edge,right pixel edge,y pixel}.
function D.sections(m,rows)
  assert(type(rows)=='table' and #rows>=2,'two contour rows required')
  local out={}
  for i,r in ipairs(rows) do
    local x,rx,y=interval(m.front,r.front)
    local z,rz,t=interval(m.side,r.side)
    local h=aligned(m,y,t)
    assert(i==1 or h>out[i-1].y,'contour rows must rise from bottom to top')
    out[i]={y=h,x=x,z=z,rx=rx,rz=rz}
  end
  return out
end
-- Scan a single contiguous opaque run. Pixel centers determine row height,
-- pixel edges determine width. Disjoint silhouettes require separate parts.
function D.scan(image,row,threshold)
  threshold=threshold or .5
  assert(bounded(threshold,0,1) and threshold>0,'invalid alpha threshold')
  local w,h=image:getDimensions()
  assert(finite(row) and row%1==0 and row>=0 and row<h,'invalid image row')
  local first,last,ended
  for x=0,w-1 do
    local _,_,_,a=image:getPixel(x,row)
    assert(finite(a),'image must expose normalized alpha')
    if a>=threshold then
      assert(not ended,'multiple opaque runs; annotate separate parts')
      first=first or x;last=x
    elseif first~=nil then ended=true end
  end
  assert(first~=nil,'empty silhouette row')
  return {first,last+1,row+.5}
end
local function cap(mesh,ring,start)
  local n=#ring-1;local x,y,z=0,0,0
  for j=1,n do local p=mesh.vertices[ring[j]];x=x+p.x/n;y=y+p.y/n;z=z+p.z/n end
  mesh.physicalCount=mesh.physicalCount+1;local id=#mesh.vertices+1
  mesh.vertices[id]={x=x,y=y,z=z,flatX=0,flatY=start and 0 or mesh.length,u=.5,v=start and 0 or 1,physical=mesh.physicalCount}
  for j=1,n do mesh.faces[#mesh.faces+1]=start and {id,ring[j],ring[j+1]} or {id,ring[j+1],ring[j]} end
  mesh.ports[start and 'start' or 'finish']=nil
end
function D.tube(m,rows,options)
  options=options or {};local sections=D.sections(m,rows)
  local origin=sections[1].y;local spec={}
  local n=options.segments or 24
  assert(finite(n) and n%4==0 and n>=4 and n<=256,'drawing segments must be a multiple of four')
  for i,s in ipairs(sections) do spec[i]={y=s.y-origin,rx=s.rx,rz=s.rz} end
  local pattern=Pattern.new{segments=n,step=options.step or m.height/36,sections=spec}
  local mesh=Mesh.build(pattern);local k=1
  for _,ring in ipairs(mesh.rings) do
    local y=mesh.vertices[ring[1]].y+origin
    while k<#sections-1 and y>sections[k+1].y do k=k+1 end
    local a,b=sections[k],sections[k+1]
    local t=math.max(0,math.min(1,(y-a.y)/(b.y-a.y)))
    local x=a.x+(b.x-a.x)*t;local z=a.z+(b.z-a.z)*t
    for _,id in ipairs(ring) do local v=mesh.vertices[id];v.x=v.x+x;v.y=y;v.z=v.z+z end
  end
  if options.closed or options.capStart then cap(mesh,mesh.rings[1],true) end
  if options.closed or options.capFinish then cap(mesh,mesh.rings[#mesh.rings],false) end
  return mesh,pattern,sections
end
-- A single-view projection deliberately maps both sides of the object.
-- The original unwrapped coordinates and physical IDs remain intact.
function D.uv(m,mesh,which)
  which=which or 'front';assert(which=='front' or which=='side','unknown texture projection')
  local v=m[which];local out=copy(mesh);out.vertices={}
  for i,p in ipairs(mesh.vertices) do
    local q=copy(p);local x=(which=='front' and p.x or p.z)/v.scale+v.originX
    local y=v.bottom-p.y/v.scale
    assert(bounded(x,-1e-7,v.width+1e-7) and bounded(y,-1e-7,v.height+1e-7),'mesh outside texture image')
    q.u=math.max(0,math.min(1,x/v.width));q.v=math.max(0,math.min(1,y/v.height));out.vertices[i]=q
  end
  return out
end
function D.bind(m,mesh,labels,bones,options)
  return AutoRig.bind(D.landmarks(m,labels),bones,mesh,options)
end
return D
