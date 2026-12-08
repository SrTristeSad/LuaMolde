local P=require("luamolde.pattern")
local M={}
-- Render vertices have separate UVs at the seam. Physical IDs identify
-- the same material point, so skinning/physics can preserve the seam.
function M.build(p)
  local m={vertices={},faces={},rings={},seams={},physicalCount=0,length=p.length,segments=p.segments}
  local rows=P.rows(p)
  local width=0
  for _,y in ipairs(rows) do local s=P.outline(p,y);width=math.max(width,s[#s]) end
  m.flatWidth=width
  for i,y in ipairs(rows) do
    local a,b=P.section(p,y)
    local arc=P.outline(p,y)
    local ring={}
    for j=0,p.segments do
      local t=2*math.pi*(j%p.segments)/p.segments
      local flat=arc[j+1]-arc[#arc]/2
      local id=#m.vertices+1
      local physical
      if j==p.segments then physical=m.vertices[ring[1]].physical
      else m.physicalCount=m.physicalCount+1;physical=m.physicalCount end
      m.vertices[id]={x=a*math.sin(t),y=y,z=-b*math.cos(t),
        flatX=flat,flatY=y,u=flat/width+.5,v=y/p.length,physical=physical}
      ring[j+1]=id
    end
    m.rings[i]=ring
    m.seams[i]={ring[1],ring[#ring]}
    if i>1 then
      local prev=m.rings[i-1]
      for j=1,p.segments do
        m.faces[#m.faces+1]={prev[j],ring[j],prev[j+1]}
        m.faces[#m.faces+1]={prev[j+1],ring[j],ring[j+1]}
      end
    end
  end
  m.ports={start=m.rings[1],finish=m.rings[#m.rings]}
  return m
end
function M.position(mesh,closure)
  assert(type(closure)=="number" and closure>=0 and closure<=1,"closure must be 0..1")
  local out={}
  for i,v in ipairs(mesh.vertices) do
    out[i]={x=v.flatX*(1-closure)+v.x*closure,y=v.y,z=v.z*closure,u=v.u,v=v.v,physical=v.physical}
  end
  return out
end
return M
