local O=require('luamolde').Origami
local model=O.new{points={{0,0},{1,0},{1,1},{0,1},{2,0},{2,1},{3,0},{3,1}},panels={
  {vertices={1,2,3,4}},
  {vertices={2,5,6,3},hinge={parent=1,a=2,b=3,angle=90,min=-120,max=120}},
  {vertices={5,7,8,6},hinge={parent=2,a=5,b=6,angle=-90}}}}
local function dist(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
local function near(a,b) assert(math.abs(a-b)<1e-8,('expected %g got %g'):format(b,a)) end
local flat=O.pose(model,nil,0)
local count=0
for a=-180,180,15 do for b=-180,180,15 do
  local pose=O.pose(model,{[2]=a,[3]=b})
  for _,s in ipairs(pose.seams) do near(dist(pose.vertices[s[1]],pose.vertices[s[2]]),0) end
  for _,f in ipairs(pose.faces) do for i=1,3 do
    local x,y=f[i],f[i%3+1];near(dist(pose.vertices[x],pose.vertices[y]),dist(flat.vertices[x],flat.vertices[y]))
  end end
  assert(pose.angles[2]>=-120 and pose.angles[2]<=120)
  count=count+1
end end
local folded=O.pose(model)
near(folded.vertices[folded.panels[2][5]].z,-1)
near(folded.vertices[folded.panels[3][7]].x,2)
assert(not pcall(O.new,{points={{0,0},{1,0},{0,1}},panels={{vertices={1,2,3}},{vertices={1,2,3},hinge={parent=3,a=1,b=2}}}}))
assert(not pcall(O.pose,model,{[2]=0/0}))
print('Origami tests passed: '..count..' poses')
