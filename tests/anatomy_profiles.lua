local lm=require('luamolde')
local A,R=lm.Anatomy,lm.Rig
local function near(a,b) assert(math.abs(a-b)<1e-8,('expected %g got %g'):format(b,a)) end
local rig=R.new{{name='body',length=10}}
local mesh=lm.Mesh.build(lm.Pattern.new{segments=16,step=1,sections={{y=0,rx=2,rz=2},{y=10,rx=2,rz=2}}})
local weights={};for _,v in ipairs(mesh.vertices) do weights[v.physical]={body=1} end
local binding=R.bind(rig,mesh,weights)
local function byName(m)
  local out={};for _,v in ipairs(m.volumes) do out[v.name]=v end;return out
end
local m=A.new(binding,{body='torsoDetailed'})
local b=byName(m)
assert(#m.volumes==8 and b['body.pectoralL'].kind=='muscle')
near(b['body.pectoralL'].center[1],-b['body.pectoralR'].center[1])
assert(b['body.pectoralL'].center[3]<0 and b['body.back'].center[3]>0)
local big=byName(A.new(binding,{body='torsoDetailed'},{features={chest=1.4,fat=.7}}))
for j=1,3 do
  near(big['body.pectoralL'].radii[j],b['body.pectoralL'].radii[j]*1.4)
  near(big['body.subcutaneous'].radii[j],b['body.subcutaneous'].radii[j]*.7)
  near(big['body.abdomen'].radii[j],b['body.abdomen'].radii[j])
  near(big['body.frame'].radii[j],b['body.frame'].radii[j])
end
local pose=R.pose(rig,{body={0,0,90}},{1,2,3})
local vols=A.volumes(m,pose);assert(vols[2].feature=='chest')
local p=b['body.pectoralL'].center
near(vols[2].center[1],1-p[2]);near(vols[2].center[2],2+p[1]);near(vols[2].center[3],3+p[3])
for role,count in pairs({pelvisDetailed=4,upperArm=5,forearm=4,thigh=4,calf=5,headDetailed=7}) do
  assert(#A.new(binding,{body=role}).volumes==count)
end
assert(#A.new(binding,{body='torso'}).volumes==3)
assert(not pcall(A.new,binding,{body='torsoDetailed'},{features={chest=0}}))
assert(not pcall(A.new,binding,{body='torsoDetailed'},{features={unknown=1}}))
local H=require('examples.humanoid')
local h=H.new({segments=12,anatomy={features={chest=1.1,calves=1.2}}})
assert(#h.anatomy.volumes==55)
local names=byName(h.anatomy)
assert(names['pelvis.gluteL'] and names['armL.deltoid'] and names['kneeR.soleus'] and names['head.nose'])
for i=1,20 do
  H.update(h,1/60,0,-1,false)
  local seen={}
  for _,v in ipairs(h.skin.vertices) do
    assert(v.x==v.x and v.y==v.y and v.z==v.z and math.abs(v.x)<math.huge and math.abs(v.y)<math.huge and math.abs(v.z)<math.huge)
    local q=seen[v.physical]
    if q then near(v.x,q.x);near(v.y,q.y);near(v.z,q.z) else seen[v.physical]=v end
  end
end
local legacy=H.new({segments=12,detailedAnatomy=false})
assert(#legacy.anatomy.volumes==23)
print('Detailed anatomy tests passed: 7 profiles, independent scales, rigid transforms and 20 integrated frames')
