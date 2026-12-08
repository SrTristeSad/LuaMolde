local lm=require('luamolde')
local R=lm.Rig
local function near(a,b) assert(math.abs(a-b)<1e-8,('expected %g got %g'):format(b,a)) end
local function length(a,b) return math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2) end
local rig=R.new{{name='upper',length=10},{name='lower',parent='upper',length=8,min={0,0,0},max={0,0,140}}}
local mesh=lm.Mesh.build(lm.Pattern.new{segments=16,step=1,sections={{y=0,rx=2,rz=2},{y=18,rx=2,rz=2}}})
local weights={}
for _,v in ipairs(mesh.vertices) do local t=math.max(0,math.min(1,(v.y-8)/4));weights[v.physical]={upper=1-t,lower=t} end
local bind=R.bind(rig,mesh,weights)
local rest=R.deform(bind,R.pose(rig))
for i,v in ipairs(rest.vertices) do local p=mesh.vertices[i];near(v.x,p.x);near(v.y,p.y);near(v.z,p.z) end
local count=0
for a=-90,90,15 do for b=-20,160,10 do
  local pose=R.pose(rig,{upper={a,20,a},lower={30,20,b}},{1,2,3})
  near(length(pose.bones[1].origin,pose.bones[1].tip),10)
  near(length(pose.bones[2].origin,pose.bones[2].tip),8)
  near(length(pose.bones[1].tip,pose.bones[2].origin),0)
  near(pose.bones[2].angles[3],math.max(0,math.min(140,b)))
  near(pose.bones[2].angles[1],0);near(pose.bones[2].angles[2],0)
  local out=R.deform(bind,pose)
  for _,s in ipairs(mesh.seams) do local x,y=out.vertices[s[1]],out.vertices[s[2]];near(x.x,y.x);near(x.y,y.y);near(x.z,y.z);assert(x.u~=y.u) end
  count=count+1
end end
local p=R.pose(rig,{lower={0,0,90}})
near(p.bones[2].tip[1],-8);near(p.bones[2].tip[2],10)
local out=R.deform(bind,p)
local last=out.vertices[mesh.rings[#mesh.rings][1]]
near(last.x,-8);near(last.y,10);near(last.z,-2)
assert(not pcall(R.pose,rig,{unknown={0,0,0}}))
assert(not pcall(R.bind,rig,mesh,{}))
assert(not pcall(R.new,{{name='bad',length=0}}))
print('Rig tests passed: '..count..' poses')
