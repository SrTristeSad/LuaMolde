local lm=require('luamolde')
local I,R=lm.IK,lm.Rig
local function near(a,b,e) assert(math.abs(a-b)<(e or 1e-8),('expected %g got %g'):format(b,a)) end
local rig=R.new{{name='root',length=2},{name='upper',parent='root',length=5,min={0,0,-180},max={0,0,180}},{name='lower',parent='upper',length=4,min={0,0,0},max={0,0,150}},{name='other',parent='root',length=2}}
local count=0
for a=-90,90,30 do for b=30,120,30 do
  local initial={root={10,20,30},other={1,2,3}}
  local goal=R.pose(rig,{root=initial.root,upper={0,0,a},lower={0,0,b}},{1,2,3}).bones[3].tip
  local p,r=I.solve(rig,'lower',goal,{root='upper',angles=initial,translation={1,2,3},iterations=200,tolerance=.005})
  assert(r.reached,('planar goal not reached: %g at %g %g'):format(r.error,a,b))
  for j=1,3 do near(p.bones[1].angles[j],initial.root[j]);near(p.bones[4].angles[j],initial.other[j]) end
  assert(p.bones[3].angles[3]>=0 and p.bones[3].angles[3]<=150)
  for i,bone in ipairs(p.bones) do local n=0;for j=1,3 do n=n+(bone.tip[j]-bone.origin[j])^2 end;near(math.sqrt(n),rig.bones[i].length) end
  count=count+1
end end
local p,r=I.solve(rig,'lower',{0,8,0},{root='upper',iterations=200,tolerance=.005});assert(r.reached,r.error)
local _,far=I.solve(rig,'lower',{0,100,0},{root='upper'});assert(not far.reached);near(far.error,89)
local spatial=R.new{{name='a',length=5,rest={20,10,30}},{name='b',parent='a',length=4,rest={10,15,-20}}}
for _,v in ipairs({{1,5,2},{-2,3,4},{3,4,-2},{0,0,6}}) do
  local _,q=I.solve(spatial,'b',v,{iterations=200,tolerance=.005});assert(q.reached,q.error);count=count+1
end
assert(not pcall(I.solve,rig,'lower',{0,0,0},{root='other'}))
assert(not pcall(I.solve,rig,'missing',{0,0,0}))
print('IK tests passed: '..count..' generated goals, singularity, limits and unreachable target')
