local lm=require('luamolde')
local J=lm.Junction
local function near(a,b) assert(math.abs(a-b)<1e-7,('expected %g got %g'):format(b,a)) end
local function tube(y,r,reverse)
  local m=lm.Mesh.build(lm.Pattern.new{segments=12,step=.5,sections={{y=0,rx=r,rz=r},{y=2,rx=r,rz=r}}})
  return lm.Surface.sweep(m,function(t) return {0,y+(reverse and -t or t),0},{0,reverse and -1 or 1,0} end)
end
local a,b=tube(0,1),tube(3,1.5)
local mesh,info=J.assemble({a,b},{{a=1,b=2,rows=3}})
assert(#info==1 and info[1].part==3 and #mesh.parts==3)
assert(mesh.report.boundaryEdges==24 and mesh.report.orientationErrors==0 and mesh.report.nonmanifoldEdges==0)
assert(mesh.report.degenerateFaces==0 and #mesh.report.gaps==0)
local first=mesh.parts[3].first;local v=mesh.vertices[first+13]
near(v.y,2+1/3)
local rig=lm.Rig.new{{name='a',length=2},{name='b',parent='a',offset={0,3,0},length=2}}
local weights=lm.AutoRig.weights(rig,mesh,{parts={[1]={'a'},[2]={'b'},[3]={'a','b'}}})
local binding=lm.Rig.bind(rig,mesh,weights)
local out=lm.Rig.deform(binding,lm.Rig.pose(rig,{b={0,0,75}}))
local seen={}
for i,p in ipairs(out.vertices) do
  local q=seen[p.physical];if q then near(p.x,q.x);near(p.y,q.y);near(p.z,q.z) else seen[p.physical]=p end
  near(p.u,mesh.vertices[i].u);near(p.v,mesh.vertices[i].v)
end
local c=tube(0,1,true)
local rev=J.assemble({c,b},{{a=1,ap='start',b=2,rows=4}})
assert(rev.report.orientationErrors==0 and rev.report.boundaryEdges==24)
assert(not pcall(J.assemble,{a,b},{{a=1,b=2},{a=1,b=2}}))
assert(not pcall(J.bridge,a,'finish',b,'start',{rows=0}))
local H=require('examples.humanoid');local h=H.new({segments=12})
assert(h.mesh.report.closed and #h.junctions==1 and #h.mesh.parts==11)
H.update(h,1/60,0,-1,false)
local neck=h.mesh.parts[h.junctions[1].part]
assert(neck.first<neck.last)
local ids={};for i=neck.first,neck.last do ids[h.mesh.vertices[i].physical]=true end
local shared=0;for i=1,neck.first-1 do if ids[h.mesh.vertices[i].physical] then shared=shared+1 end end
assert(shared>=24)
print('Junction tests passed: transition, winding, welded deformation and humanoid neck')
