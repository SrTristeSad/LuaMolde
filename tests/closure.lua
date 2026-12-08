local cube=require('examples.cube')
local C=require('luamolde.closure')
local P,M=require('luamolde.pattern'),require('luamolde.mesh')
for i=0,99 do
  local m=cube.build(i/100);assert(not m.report.closed,'premature closure')
end
local m=cube.build(1)
assert(m.report.closed and m.physicalCount==8 and #m.faces==12 and #m.vertices==24)
assert(m.report.boundaryEdges==0 and m.report.maxGap<1e-8)
for _,p in ipairs(m.physical) do
  for _,v in ipairs({p.x,p.y,p.z}) do assert(math.min(math.abs(v),math.abs(v-1))<1e-8) end
end
local tube=M.build(P.new{segments=12,step=10,sections={{y=0,rx=8,rz=5},{y=20,rx=6,rz=4}}})
local t=C.build(tube)
assert(not t.report.closed and t.report.boundaryEdges==24 and t.physicalCount==tube.physicalCount)
assert(t.vertices[1].u~=t.vertices[13].u and t.vertices[1].physical==t.vertices[13].physical)
assert(not pcall(C.build,tube,{{1,2,1,2}}))
local bad={vertices={{x=0,y=0,z=0},{x=1,y=0,z=0},{x=0,y=1,z=0}},faces={{1,2,3},{1,2,3}}}
assert(C.build(bad).report.orientationErrors==3)
assert(not C.build(bad).report.closed)
print('Closure tests passed: 100 open states, cube, tube and invalid topology')
