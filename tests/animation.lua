local lm=require('luamolde')
local A,R=lm.Animation,lm.Rig
local function near(a,b) assert(math.abs(a-b)<1e-8,('expected %g got %g'):format(b,a)) end
local rig=R.new{{name='upper',length=10},{name='lower',parent='upper',length=8,min={0,0,0},max={0,0,140}}}
local clip=A.clip(rig,{{time=0},{time=1,angles={lower={0,0,200}},translation={2,0,0}},{time=2}},{loop=true})
near(A.sample(clip,.5).angles.lower[3],70);near(A.sample(clip,1).angles.lower[3],140);near(A.sample(clip,2.5).translation[1],1)
local hold=A.clip(rig,{{time=0,easing='step',angles={lower={0,0,20}}},{time=1,angles={lower={0,0,60}}}})
near(A.sample(hold,.99).angles.lower[3],20);near(A.sample(hold,1).angles.lower[3],60)
local smooth=A.clip(rig,{{time=0,easing='smooth'},{time=1,angles={lower={0,0,100}}}})
near(A.sample(smooth,.25).angles.lower[3],15.625)
local p,q=A.player(clip),A.player(clip);A.update(p,.5);near(q.time,0)
A.play(p,hold,1);near(A.current(p).angles.lower[3],70);A.update(p,.5);near(A.current(p).angles.lower[3],45)
A.play(p,smooth,1);near(A.current(p).angles.lower[3],45);A.update(p,1);near(A.current(p).angles.lower[3],100)
p.paused=true;A.update(p,1);near(p.time,1);p.paused=false
A.play(p,clip);p.rate=2;A.update(p,.25);near(p.time,.5)
local mesh=lm.Mesh.build(lm.Pattern.new{segments=16,step=1,sections={{y=0,rx=2,rz=2},{y=18,rx=2,rz=2}}})
local weights={};for _,v in ipairs(mesh.vertices) do local t=math.max(0,math.min(1,(v.y-8)/4));weights[v.physical]={upper=1-t,lower=t} end
local binding=R.bind(rig,mesh,weights)
local anatomy=lm.Anatomy.new(binding,{upper='limb',lower='limb'})
local tissue=lm.Tissue.new(anatomy);local ts=lm.Tissue.state(tissue,R.pose(rig))
local muscle=lm.Muscle.new(binding,{{name='flex',bone='upper',from={bone='upper',point={0,4,0}},to={bone='lower',point={0,6,0}}}})
local ms=lm.Muscle.state(muscle);p=A.player(clip)
for i=1,120 do
  local out,pose,report=A.deform(p,1/60,binding,{muscle={model=muscle,state=ms},tissue={model=tissue,state=ts}})
  assert(report and pose.bones[2].angles[3]>=0 and pose.bones[2].angles[3]<=140)
  for _,s in ipairs(mesh.seams) do local a,b=out.vertices[s[1]],out.vertices[s[2]];near(a.x,b.x);near(a.y,b.y);near(a.z,b.z);assert(a.u~=b.u) end
end
assert(not pcall(A.clip,rig,{{time=0},{time=0}}));assert(not pcall(A.update,p,-1))
print('Animation tests passed: keyframes, loop, interrupted fades and 120 integrated frames')
