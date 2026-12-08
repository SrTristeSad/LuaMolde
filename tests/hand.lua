local lm=require('luamolde')
local H=require('examples.humanoid')
local function near(a,b) assert(math.abs(a-b)<1e-7) end
local h=H.new({detailedHands=true})
assert(#h.rig.bones==43 and #h.parts==20 and #h.junctions==19)
assert(h.topology.closed and h.topology.components==1 and h.topology.euler==2)
for _,side in ipairs({'L','R'}) do
  local data=h.hands[side];assert(#data.digits==5)
  local palm=lm.Hand.palm(h.rig,data)
  assert(#palm.ports.start==33)
  local open=lm.Surface.assemble({palm},{})
  assert(open.report.boundaryEdges==62 and open.report.orientationErrors==0 and open.report.nonmanifoldEdges==0)
  for _,digit in ipairs(data.digits) do
    assert(#palm.ports[digit.name]==7)
    assert(#digit.bones==(digit.name=='thumb' and 2 or 3))
  end
end
local digit=h.hands.R.digits[1];local tip=h.rig.names[digit.bones[3]]
local rest=h.pose.bones[tip].tip
H.grasp(h,'R',1)
for i=1,24 do
  H.update(h,1/60,0,0,false)
  local seen={}
  for _,v in ipairs(h.skin.vertices) do
    local p=seen[v.physical];if p then near(v.x,p.x);near(v.y,p.y);near(v.z,p.z) else seen[v.physical]=v end
  end
end
assert(h.grip.R>.99 and h.grip.L==0)
assert(h.pose.bones[tip].angles[1]<-50)
local p=h.pose.bones[tip].tip
assert(math.abs(p[1]-rest[1])+math.abs(p[2]-rest[2])+math.abs(p[3]-rest[3])>.1)
H.grasp(h,'R',0)
for i=1,24 do H.update(h,1/60,0,0,false) end
assert(h.grip.R<.01)
assert(not pcall(H.grasp,h,'X',1))
assert(not pcall(H.new,{segments=12,detailedHands=true}))
assert(#H.new({segments=12}).rig.bones==15)
assert(loadfile('main.lua'))
print('Hand tests: 10 digits, 28 new bones, connected topology, grip and seam continuity')
