local lm=require('luamolde')
local R,M=lm.Rig,lm.Muscle
local function near(a,b) assert(math.abs(a-b)<1e-8,('expected %g got %g'):format(b,a)) end
local rig=R.new{{name='upper',length=10},{name='lower',parent='upper',length=8,min={0,0,0},max={0,0,140}}}
local mesh=lm.Mesh.build(lm.Pattern.new{segments=16,step=1,sections={{y=0,rx=2,rz=2},{y=18,rx=2,rz=2}}})
local weights={}
for _,v in ipairs(mesh.vertices) do local t=math.max(0,math.min(1,(v.y-8)/4));weights[v.physical]={upper=1-t,lower=t} end
local bind=R.bind(rig,mesh,weights)
local model=M.new(bind,{{name='flexor',bone='upper',from={bone='upper',point={0,4,0}},to={bone='lower',point={0,6,0}},direction={0,0,-1},stiffness=10},
 {name='tendon',bone='upper',from={bone='upper',point={-2,10,0}},to={bone='lower',point={0,2,0}},gain=0,stiffness=10}})
local s=M.state(model)
local rest=R.pose(rig);local report=M.update(model,s,rest)
near(report.flexor.activation,0);near(report.flexor.length,12)
local original=M.deform(model,s,rest)
for i,v in ipairs(original.vertices) do near(v.x,mesh.vertices[i].x);near(v.y,mesh.vertices[i].y);near(v.z,mesh.vertices[i].z) end
local idx=mesh.rings[6][1];local back=mesh.rings[6][9]
for angle=0,140 do
 local pose=R.pose(rig,{lower={0,0,angle}})
 local r=M.update(model,s,pose);local out=M.deform(model,s,pose)
 assert(r.flexor.activation>=0 and r.flexor.activation<=1 and r.tendon.tension>=0)
 near(out.vertices[idx].z,-2*(1+r.flexor.bulge));near(out.vertices[back].z,2)
 for _,seam in ipairs(mesh.seams) do
  local a,b=out.vertices[seam[1]],out.vertices[seam[2]];near(a.x,b.x);near(a.y,b.y);near(a.z,b.z);assert(a.u~=b.u)
 end
 for i,v in ipairs(out.vertices) do near(v.u,mesh.vertices[i].u);near(v.v,mesh.vertices[i].v) end
end
local pose=R.pose(rig,{lower={0,0,90}})
local r=M.update(model,s,pose);near(r.flexor.activation,1);assert(r.flexor.bulge>0)
local base=M.deform(model,s,pose)
local rotated=R.pose(rig,{upper={0,0,90},lower={0,0,90}},{1,2,3})
M.update(model,s,rotated);local out=M.deform(model,s,rotated)
for i,v in ipairs(out.vertices) do local p=base.vertices[i];near(v.x,1-p.y);near(v.y,2+p.x);near(v.z,3+p.z) end
local a,b=M.state(model),M.state(model)
M.update(model,a,pose,1)
for i=1,100 do M.update(model,b,pose,.01) end
near(a.activation[1],b.activation[1]);assert(a.activation[1]>0 and a.activation[1]<1)
M.update(model,a,rest,nil,{flexor=.5});near(a.activation[1],.5)
M.update(model,a,rest,1);assert(a.activation[1]<.001)
assert(not pcall(M.update,model,a,pose,-1));assert(not pcall(M.update,model,a,pose,nil,{flexor=2}))
near(mesh.vertices[idx].z,-2)
print('Muscle tests passed: 141 poses, seams, rigid covariance and time response')
