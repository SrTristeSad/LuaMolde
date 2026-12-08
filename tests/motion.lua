local lm=require('luamolde')
local A,M,R=lm.Animation,lm.Motion,lm.Rig
local function near(a,b) assert(math.abs(a-b)<1e-8,('expected %g got %g'):format(b,a)) end
local rig=R.new{{name='body',length=5},{name='left',parent='body',length=6},{name='lk',parent='left',length=5,min={-100,0,0},max={0,0,0}},{name='right',parent='body',length=6},{name='rk',parent='right',length=5,min={-100,0,0},max={0,0,0}}}
local map={hipL='left',hipR='right',kneeL={bone='lk',sign=-1},kneeR={bone='rk',sign=-1},spine='body'}
local count=0
for _,kind in ipairs({'walk','run','idle','squat','jump'}) do
 local c=M.clip(rig,map,kind,{samples=40})
 local first,last=A.sample(c,0),A.sample(c,c.duration)
 for name,a in pairs(first.angles) do for j=1,3 do near(a[j],last.angles[name][j]) end end
 near(first.translation[2],last.translation[2])
 for i=0,100 do
  local s=A.sample(c,c.duration*i/100);local pose=R.pose(rig,s.angles,s.translation)
  for j,b in ipairs(pose.bones) do
   local d=0;for k=1,3 do d=d+(b.tip[k]-b.origin[k])^2 end
   near(math.sqrt(d),rig.bones[j].length)
   if j==3 or j==5 then assert(b.angles[1]<=0 and b.angles[1]>=-100) end
  end
  count=count+1
 end
 if kind=='walk' or kind=='run' then
  local s=A.sample(c,c.duration/4);assert(s.angles.left[1]>0 and s.angles.right[1]<0 and s.angles.lk[1]<0)
 elseif kind=='jump' then assert(not c.loop);near(A.sample(c,c.duration/2).translation[2],2.75)
 elseif kind=='squat' then assert(not c.loop);assert(A.sample(c,c.duration/2).translation[2]<0) end
end
local p=A.player(M.clip(rig,map,'walk'));A.update(p,.2);local before=A.current(p);A.play(p,M.clip(rig,map,'run'),.2);near(A.current(p).angles.left[1],before.angles.left[1]);A.update(p,.2);assert(not p.fade)
assert(not pcall(M.clip,rig,{},'walk'));assert(not pcall(M.clip,rig,{spine={bone='body',axis=1.5}},'idle'))
print('Motion tests passed: '..count..' sampled poses, cycles, limits and transitions')
