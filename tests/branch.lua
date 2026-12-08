local lm=require('luamolde')
local function tube()
  return lm.Mesh.build(lm.Pattern.new{segments=12,step=.5,sections={{y=0,rx=2,rz=2},{y=6,rx=2,rz=2}}})
end
local m=tube();local before=#m.faces
local holes={{name='right',row1=4,row2=7,col1=3,col2=6},{name='left',row1=4,row2=7,col1=9,col2=12}}
local cut=lm.Branch.cut(m,holes)
assert(#m.faces==before and #cut.faces==before-36)
assert(#cut.vertices==#m.vertices-8 and #cut.ports.right==13 and #cut.ports.left==13)
local open=lm.Surface.assemble({cut},{})
assert(open.report.boundaryEdges==48 and open.report.orientationErrors==0 and open.report.nonmanifoldEdges==0)
local a=lm.Surface.sweep(tube(),function(y) return {3+y,2,0},{1,0,0} end,{0,1,0})
local b=lm.Surface.sweep(tube(),function(y) return {-3-y,2,0},{-1,0,0} end,{0,1,0})
local mesh,info=lm.Junction.assemble({cut,a,b},{{a=1,ap='right',b=2},{a=1,ap='left',b=3}})
assert(#info==2 and mesh.report.boundaryEdges==48 and mesh.report.orientationErrors==0 and mesh.report.nonmanifoldEdges==0)
local seen={};for _,f in ipairs(mesh.faces) do for _,id in ipairs(f) do seen[id]=true end end
for i in ipairs(mesh.vertices) do assert(seen[i],'unused render vertex') end
assert(not pcall(lm.Branch.cut,m,{{name='bad',row1=1,row2=3,col1=3,col2=6}}))
assert(not pcall(lm.Branch.cut,m,{holes[1],{name='overlap',row1=6,row2=8,col1=4,col2=7}}))
local H=require('examples.humanoid')
for _,n in ipairs({12,16}) do
  local h=H.new({segments=n})
  assert(#h.junctions==3 and h.mesh.report.closed)
  local shared={}
  for i,v in ipairs(h.mesh.vertices) do
    local p=shared[v.physical] or {};p[v.part]=true;shared[v.physical]=p
  end
  for _,link in ipairs(h.junctions) do
    local sa,sb=0,0
    for _,p in pairs(shared) do
      if p[link.part] and p[link.a] then sa=sa+1 end
      if p[link.part] and p[link.b] then sb=sb+1 end
    end
    assert(sa==n and sb==n)
  end
  for frame=1,30 do
    H.update(h,1/60,0,-1,false);local positions={}
    for _,v in ipairs(h.skin.vertices) do
      local p=positions[v.physical]
      if p then assert(math.abs(v.x-p.x)+math.abs(v.y-p.y)+math.abs(v.z-p.z)<1e-8) else positions[v.physical]=v end
    end
  end
end
print('Branch tests passed: two openings, topology, welded shoulders and 60 integrated frames')
