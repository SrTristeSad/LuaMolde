local lm=require('luamolde')
local T=lm.Topology
local function tetra(offset)
  local m={vertices={},faces={{1,3,2},{1,2,4},{2,3,4},{3,1,4}}}
  for i=1,4 do m.vertices[i]={physical=i+offset} end
  return m
end
local a=tetra(0);local r=T.inspect(a)
assert(r.closed and r.manifold and r.components==1 and r.euler==2 and r.edges==6)
local two=tetra(0)
for i=1,4 do two.vertices[i+4]={physical=i+4} end
for _,f in ipairs(a.faces) do two.faces[#two.faces+1]={f[1]+4,f[2]+4,f[3]+4} end
r=T.inspect(two);assert(r.closed and r.components==2 and r.euler==4)
-- Two closed tetrahedra touching at one vertex have valid edge counts but a disconnected vertex link.
two.vertices[5].physical=1
r=T.inspect(two);assert(r.components==1 and not r.manifold and r.nonmanifoldVertices==1)
local open=tetra(0);table.remove(open.faces)
r=T.inspect(open);assert(r.manifold and not r.closed and r.boundaryEdges==3)
local duplicate=tetra(0);duplicate.vertices[5]={physical=1};duplicate.faces[1][1]=5
r=T.inspect(duplicate);assert(r.closed and r.vertices==4)
local H=require('examples.humanoid')
for _,n in ipairs({8,12,16,24,32}) do
  local h=H.new({segments=n})
  assert(#h.junctions==9 and h.topology.closed and h.topology.components==1 and h.topology.euler==2)
  for _,v in ipairs(h.mesh.vertices) do
    assert(h.binding.points[v.physical])
  end
  H.update(h,1/60,1,0,false)
  local p=T.inspect(h.skin);assert(p.closed and p.components==1 and p.euler==2)
end
print('Topology tests passed: welded IDs, disconnected shells, pinched vertex and five humanoid resolutions')
