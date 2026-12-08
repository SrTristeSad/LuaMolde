local lm=require('luamolde')
local A,R=lm.Anatomy,lm.Rig
local function near(a,b) assert(math.abs(a-b)<1e-8,('expected %g got %g'):format(b,a)) end
local rig=R.new{{name='limb',length=10}}
local mesh=lm.Mesh.build(lm.Pattern.new{segments=16,step=1,sections={{y=0,rx=2,rz=2},{y=10,rx=2,rz=2}}})
local weights={};for _,v in ipairs(mesh.vertices) do weights[v.physical]={limb=1} end
local binding=R.bind(rig,mesh,weights)
local model=A.new(binding,{limb='limb'},{muscle=1.5})
assert(#model.volumes==2 and model.volumes[2].kind=='muscle')
local pose=R.pose(rig)
local out,report=A.deform(model,pose)
assert(report.moved>0 and report.remaining==0)
local idx=mesh.rings[6][1];near(out.vertices[idx].z,-2*.78*1.5);near(mesh.vertices[idx].z,-2)
for _,s in ipairs(mesh.seams) do
 local a,b=out.vertices[s[1]],out.vertices[s[2]];near(a.x,b.x);near(a.y,b.y);near(a.z,b.z);assert(a.u~=b.u)
end
local rotated=R.pose(rig,{limb={0,0,90}},{1,2,3})
local result=A.deform(model,rotated)
for i,v in ipairs(result.vertices) do local p=out.vertices[i];near(v.x,1-p.y);near(v.y,2+p.x);near(v.z,3+p.z);near(v.u,p.u);near(v.v,p.v) end
local vols=A.volumes(model,rotated);near(vols[1].center[1],-4);near(vols[1].center[2],2);near(vols[1].center[3],3)
local head=A.new(binding,{limb='head'});assert(#head.volumes==4 and head.volumes[2].kind=='cartilage')
local torso=A.new(binding,{limb='torso'});assert(#torso.volumes==3)
local original,stats=A.deform(A.new(binding,{}),pose);assert(stats.moved==0);near(original.vertices[idx].z,-2)
assert(not pcall(A.new,binding,{missing='head'}));assert(not pcall(A.new,binding,{limb='bad'}));assert(not pcall(A.deform,model,pose,nil,0))
print('Anatomy tests passed: procedural profiles, envelope, seams, UV and rigid covariance')
