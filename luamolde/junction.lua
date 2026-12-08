-- Bridge two open tubular ports, retaining independent texture charts.
local S=require('luamolde.surface')
local J={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function integer(x,lo,hi) return finite(x) and x%1==0 and x>=lo and x<=hi end
local function at(i,dir,shift,n) return ((i-1)*dir+shift)%n+1 end
local function distance(a,b) return (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2 end
local function port(part,name)
  local direction=(part.portDirections or {})[name] or (name=='start' and -1 or name=='finish' and 1)
  assert(direction==1 or direction==-1,'port needs a boundary direction')
  local r=assert(part.ports and part.ports[name],'missing open port')
  assert(#r>=4,'port needs at least three edges')
  local first,last=part.vertices[r[1]],part.vertices[r[#r]]
  assert(first and last and first.physical==last.physical and distance(first,last)<1e-12,'port seam must close')
  local seen={}
  for j=1,#r-1 do
    local v=assert(part.vertices[r[j]],'invalid port vertex')
    assert(not seen[v.physical],'repeated port vertex');seen[v.physical]=true
  end
  return r,direction
end
local function area2(a,b,c)
  local x,y,z=b.x-a.x,b.y-a.y,b.z-a.z
  local u,v,w=c.x-a.x,c.y-a.y,c.z-a.z
  return (y*w-z*v)^2+(z*u-x*w)^2+(x*v-y*u)^2
end
-- The input loops must follow Mesh.build winding. rows is the number of
-- longitudinal subdivisions; a cyclic offset is selected by squared distance.
function J.bridge(a,ap,b,bp,options)
  options=options or {};ap=ap or 'finish';bp=bp or 'start'
  local ar,ad=port(a,ap);local br,bd=port(b,bp);assert(#ar==#br,'port resolutions must match')
  local n=#ar-1;local rows=options.rows or 4
  assert(integer(rows,1,128),'invalid junction rows')
  bd=-bd -- second loop must oppose the terminal boundary winding
  local shift=options.shift
  if shift~=nil then assert(integer(shift,0,n-1),'invalid junction shift')
  else
    local best=math.huge
    for s=0,n-1 do
      local score=0
      for i=1,n do score=score+distance(a.vertices[ar[at(i,ad,0,n)]],b.vertices[br[at(i,bd,s,n)]]) end
      if score<best then best,shift=score,s end
    end
  end
  local m={vertices={},faces={},rings={},seams={},physicalCount=0}
  for row=0,rows do
    local t=row/rows;local ring={}
    for j=1,n+1 do
      local i=(j-1)%n+1
      local p=a.vertices[ar[at(i,ad,0,n)]]
      local q=b.vertices[br[at(i,bd,shift,n)]]
      local v={x=p.x+(q.x-p.x)*t,y=p.y+(q.y-p.y)*t,z=p.z+(q.z-p.z)*t,u=(j-1)/n,v=t}
      if row==0 then v.x,v.y,v.z=p.x,p.y,p.z elseif row==rows then v.x,v.y,v.z=q.x,q.y,q.z end
      if j<=n then m.physicalCount=m.physicalCount+1;v.physical=m.physicalCount else v.physical=m.vertices[ring[1]].physical end
      ring[j]=#m.vertices+1;m.vertices[ring[j]]=v
    end
    m.seams[#m.seams+1]={ring[1],ring[n+1]}
    local prev=m.rings[#m.rings]
    if prev then for j=1,n do
      m.faces[#m.faces+1]={prev[j],ring[j],prev[j+1]}
      m.faces[#m.faces+1]={prev[j+1],ring[j],ring[j+1]}
    end end
    m.rings[#m.rings+1]=ring
  end
  for _,f in ipairs(m.faces) do
    assert(area2(m.vertices[f[1]],m.vertices[f[2]],m.vertices[f[3]])>0,'degenerate junction; use a direct weld or separate the ports')
  end
  m.ports={start=m.rings[1],finish=m.rings[#m.rings]}
  return m,{aReverse=ad==-1,bReverse=bd==-1,shift=shift}
end
-- Does not modify the input parts. The transition is an additional part so
-- callers can assign a union of the neighboring bones to AutoRig.
function J.assemble(parts,links,tolerance)
  assert(type(parts)=='table' and #parts>0,'parts required')
  local all,welds,info,used={},{},{},{}
  for i,p in ipairs(parts) do all[i]=p;used[i]={} end
  for _,l in ipairs(links or {}) do
    assert(integer(l.a,1,#parts) and integer(l.b,1,#parts) and l.a~=l.b,'invalid junction parts')
    local ap,bp=l.ap or 'finish',l.bp or 'start'
    assert(not used[l.a][ap] and not used[l.b][bp],'port already used')
    local bridge,match=J.bridge(parts[l.a],ap,parts[l.b],bp,l)
    used[l.a][ap],used[l.b][bp]=true,true
    local id=#all+1;all[id]=bridge
    welds[#welds+1]={a=id,ap='start',b=l.a,bp=ap,reverse=match.aReverse}
    welds[#welds+1]={a=id,ap='finish',b=l.b,bp=bp,reverse=match.bReverse,shift=match.shift}
    info[#info+1]={part=id,a=l.a,b=l.b,ap=ap,bp=bp,shift=match.shift}
  end
  return S.assemble(all,welds,tolerance),info
end
return J
