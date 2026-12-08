local lm=require('luamolde')
local A,R=lm.AutoRig,lm.Rig
local function near(a,b) assert(math.abs(a-b)<1e-7,('expected %g got %g'):format(b,a)) end
local markers={a={0,0,0},b={0,10,0},c={0,18,0},d={5,10,0},e={0,10,4},f={-3,9,-2}}
local bones={{name='upper',from='a',to='b',role='limb'},{name='lower',parent='upper',from='b',to='c',min={0,0,0},max={0,0,140}},{name='side',parent='upper',from='b',to='d'},{name='depth',parent='side',from='b',to='e'},{name='diagonal',parent='depth',from='e',to='f'}}
local rig,roles=A.generate(markers,bones);assert(roles.upper=='limb')
for i,b in ipairs(bones) do for j=1,3 do near(rig.rest.bones[i].origin[j],markers[b.from][j]);near(rig.rest.bones[i].tip[j],markers[b.to][j]) end end
local mesh=lm.Mesh.build(lm.Pattern.new{segments=16,step=1,sections={{y=0,rx=2,rz=2},{y=18,rx=2,rz=2}}})
for _,v in ipairs(mesh.vertices) do v.part=1 end
local binding,labels,weights=A.bind(markers,{bones[1],bones[2]},mesh,{parts={[1]={'upper','lower'}},smooth=.1})
for _,w in pairs(weights) do near(w.upper+w.lower,1) end
assert(weights[mesh.vertices[1].physical].upper>.99)
assert(weights[mesh.vertices[#mesh.vertices].physical].lower>.99)
local rest=R.deform(binding,R.pose(binding.rig))
for i,v in ipairs(rest.vertices) do local p=mesh.vertices[i];near(v.x,p.x);near(v.y,p.y);near(v.z,p.z) end
local model=lm.Anatomy.new(binding,labels);assert(#model.volumes==2)
for angle=0,140,5 do
  local pose=R.pose(binding.rig,{lower={0,0,angle}});local out=lm.Anatomy.deform(model,pose)
  for _,s in ipairs(mesh.seams) do local a,b=out.vertices[s[1]],out.vertices[s[2]];near(a.x,b.x);near(a.y,b.y);near(a.z,b.z);assert(a.u~=b.u) end
end
local seam=mesh.seams[1];mesh.vertices[seam[2]].part=2
local restricted=A.weights(binding.rig,mesh,{parts={[1]={'upper'},[2]={'lower'}}})
assert(restricted[mesh.vertices[seam[1]].physical].lower>0)
assert(not pcall(A.generate,markers,{{name='bad',from='a',to='a'}}))
assert(not pcall(A.weights,rig,mesh,{parts={[1]={'missing'}}}))
print('AutoRig tests passed: spatial landmarks, weights, 29 poses and anatomy integration')
