local lm=require('luamolde')
local H=require('examples.humanoid')
local O=lm.FacialOrgans
local function near(a,b) assert(math.abs(a-b)<1e-7) end
local h=H.new({facialOrgans=true})
assert(h.face and h.organs and #h.rig.bones==16)
assert(h.topology.closed and h.topology.components==1 and h.topology.euler==2)
assert(#h.organs.rim==#h.organs.inner and #h.organs.rim>=4)
local function span(mesh,ids)
  local a,b=math.huge,-math.huge
  for _,i in ipairs(ids) do local y=mesh.vertices[i].y;a=math.min(a,y);b=math.max(b,y) end
  return b-a
end
H.update(h,0,0,0,false)
local closed=span(h.skin,h.organs.rim)
assert(closed>0)
local original=H.visualMesh(h)
assert(#original.vertices>#h.skin.vertices and #original.faces>#h.skin.faces)
local eyeCount=0
for i=#h.skin.vertices+1,#original.vertices do
  assert(original.vertices[i].color and original.vertices[i].organ)
  eyeCount=eyeCount+1
end
assert(eyeCount==2*(2+10*24))
H.look(h,1,.5)
H.expression(h,'A')
for i=1,24 do H.update(h,1/60,0,0,false) end
assert(h.os.x>.99 and h.os.y>.49)
assert(span(h.skin,h.organs.rim)>closed*2)
local changed=H.visualMesh(h)
assert(#changed.vertices==#original.vertices)
local i=#h.skin.vertices+1
assert(math.abs(changed.vertices[i].x-original.vertices[i].x)>.01)
local topo=lm.Topology.inspect(h.skin);assert(topo.closed and topo.components==1)
local seen={}
for _,v in ipairs(h.skin.vertices) do
  local p=seen[v.physical];if p then near(v.x,p.x);near(v.y,p.y);near(v.z,p.z) else seen[v.physical]=v end
end
H.faceControls(h,{blinkL=1,blinkR=1});lm.Face.update(h.fs)
local blink=H.visualMesh(h);assert(#blink.vertices==#h.skin.vertices)
assert(not pcall(H.look,h,2,0))
assert(not pcall(H.new,{facialOrgans=true,segments=16}))
assert(not H.new({detailedFace=true,segments=16}).organs)
local full=H.new({facialOrgans=true,detailedHands=true})
assert(full.topology.closed and #full.rig.bones==44)
H.update(full,1/60,0,-1,false)
assert(#H.visualMesh(full).faces>#full.skin.faces)
assert(loadfile('main.lua'))
print('Facial organs tests: closed oral cavity, gaze, blink, seams and hand integration')
