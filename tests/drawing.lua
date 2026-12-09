local lm=require('luamolde')
local D=lm.Drawing
local function near(a,b) assert(math.abs(a-b)<1e-7,('expected %g got %g'):format(b,a)) end
local m=D.new{height=10,front={width=200,height=200,originX=100,top=20,bottom=120},side={width=400,height=400,originX=200,top=40,bottom=240}}
local rows={{front={80,120,120},side={180,220,240}},{front={100,140,20},side={220,260,40}}}
local marks=D.landmarks(m,{a={front={100,120},side={200,240}},b={front={120,20},side={240,40}}})
near(marks.b[1],2);near(marks.b[2],10);near(marks.b[3],2)
local mesh,p=D.tube(m,rows,{segments=8,step=2,closed=true})
local r=lm.Topology.inspect(mesh);assert(r.closed and r.components==1 and r.euler==2)
near(p.sections[1].rx,2);near(p.sections[1].rz,1)
local ring=mesh.rings[2];near(mesh.vertices[ring[3]].x,2.4);near(mesh.vertices[ring[1]].z,-.6)
local tex=D.uv(m,mesh)
near(tex.vertices[ring[3]].u,.62);near(tex.vertices[ring[3]].v,.5)
near(mesh.vertices[ring[3]].v,.2)
local side=D.uv(m,mesh,'side');near(side.vertices[ring[1]].u,.47)
assert(tex.vertices[ring[1]].physical==tex.vertices[ring[9]].physical)
local binding=D.bind(m,tex,{a={front={100,120},side={200,240}},b={front={120,20},side={240,40}}},{{name='root',from='a',to='b'}})
local posed=lm.Rig.deform(binding,lm.Rig.pose(binding.rig,{root={30,0,0}}))
assert(lm.Topology.inspect(posed).closed)
for i,v in ipairs(posed.vertices) do near(v.u,tex.vertices[i].u);near(v.v,tex.vertices[i].v) end
local image={}
function image:getDimensions() return 10,10 end
function image:getPixel(x,y) return 1,1,1,(x>=2 and x<=6) and 1 or 0 end
local row=D.scan(image,4);near(row[1],2);near(row[2],7);near(row[3],4.5)
function image:getPixel(x,y) return 1,1,1,(x==2 or x==6) and 1 or 0 end
assert(not pcall(D.scan,image,4))
assert(not pcall(D.scan,image,-1))
assert(not pcall(D.landmarks,m,{bad={front={100,120},side={200,40}}}))
assert(not pcall(D.tube,m,{rows[2],rows[1]}))
assert(not pcall(D.tube,m,rows,{segments=7}))
local demo=require('examples.drawing').new()
assert(lm.Topology.inspect(demo.mesh).closed and #demo.binding.rig.bones==2)
local changed=lm.Rig.deform(demo.binding,lm.Rig.pose(demo.binding.rig,{lower={60,0,0}}))
assert(lm.Topology.inspect(changed).closed)
assert(loadfile('main.lua'))
print('Drawing tests: two view calibration, contour reconstruction, closed mesh, UV, landmarks, alpha scan and rig')
