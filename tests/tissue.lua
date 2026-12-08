local lm=require('luamolde')
local T,R=lm.Tissue,lm.Rig
local function near(a,b,e) assert(math.abs(a-b)<(e or 1e-8),('expected %g got %g'):format(b,a)) end
local rig=R.new{{name='torso',length=10}}
local mesh=lm.Mesh.build(lm.Pattern.new{segments=16,step=1,sections={{y=0,rx=2,rz=2},{y=10,rx=2,rz=2}}})
local weights={};for _,v in ipairs(mesh.vertices) do weights[v.physical]={torso=1} end
local binding=R.bind(rig,mesh,weights)
local anatomy=lm.Anatomy.new(binding,{torso='torso'},{padding=1.3})
local model=T.new(anatomy);local rest=R.pose(rig);local s=T.state(model,rest)
local v0=T.volumes(model,s,rest);assert(#v0==3 and v0[3].kind=='soft')
local shifted=R.pose(rig,nil,{1,0,0})
T.update(model,s,shifted,1/60,{compression={['torso.padding']=1}})
local v=T.volumes(model,s,shifted);local target=lm.Anatomy.volumes(anatomy,shifted)
near(v[1].center[1],target[1].center[1]);assert(v[3].center[1]<target[3].center[1])
assert(target[3].center[1]-v[3].center[1]<=model.items[3].maxTravel+1e-8)
assert(v[3].compression>0 and v[3].compression<model.items[3].maxCompression)
near(v[3].radii[1]*v[3].radii[2]*v[3].radii[3],v0[3].radii[1]*v0[3].radii[2]*v0[3].radii[3])
for i=1,240 do T.update(model,s,shifted,1/240) end
v=T.volumes(model,s,shifted);near(v[3].center[1],target[3].center[1],1e-6);near(v[3].compression,0,1e-6)
local out=T.deform(model,s,shifted)
for _,seam in ipairs(mesh.seams) do local a,b=out.vertices[seam[1]],out.vertices[seam[2]];near(a.x,b.x);near(a.y,b.y);near(a.z,b.z);assert(a.u~=b.u) end
for i,p in ipairs(out.vertices) do near(p.u,mesh.vertices[i].u);near(p.v,mesh.vertices[i].v) end
local force={forces={['torso.padding']={1e6,0,0}}}
for i=1,240 do T.update(model,s,shifted,1/240,force) end
v=T.volumes(model,s,shifted);near(v[3].center[1]-target[3].center[1],model.items[3].maxTravel)
local other=T.state(model,rest);near(other.items[3].center[1],v0[3].center[1])
assert(not pcall(T.update,model,s,rest,-1));assert(not pcall(T.update,model,s,rest,.1,{compression={['torso.padding']=2}}))
assert(not pcall(T.new,anatomy,{materials={bad={}}}))
near(anatomy.volumes[3].radii[1],v0[3].radii[1])
print('Tissue tests passed: lag, bounds, compression, recovery, seams and isolated state')
