local lm=require('luamolde')
local H=require('examples.humanoid')
local F=lm.Face
local function near(a,b) assert(math.abs(a-b)<1e-7) end
local h=H.new({detailedFace=true,segments=16})
assert(h.face and #h.rig.bones==16 and #h.face.strokes==8)
assert(h.topology.closed and h.topology.components==1 and h.topology.euler==2)
local jaw=h.rig.names.jaw;local weighted=0
for _,p in pairs(h.binding.points) do for _,e in ipairs(p.entries) do if e.index==jaw then weighted=weighted+1 end end end
assert(weighted>10)
local raw=lm.Rig.deform(h.binding,h.rig.rest)
local neutral=F.deform(h.face,h.fs,h.rig.rest,raw)
for i,v in ipairs(neutral.vertices) do near(v.x,raw.vertices[i].x);near(v.y,raw.vertices[i].y);near(v.z,raw.vertices[i].z) end
H.expression(h,'surprised')
for i=1,24 do H.update(h,1/60,0,0,false) end
assert(h.fs.values.jaw>.75 and h.pose.bones[jaw].angles[1]<-18)
local source=lm.Rig.deform(h.binding,h.pose)
F.expression(h.fs,'smile');F.update(h.fs)
local changed=F.deform(h.face,h.fs,h.pose,source)
local count=0;local seen={}
for i,v in ipairs(changed.vertices) do
  local w=source.vertices[i]
  if math.abs(v.x-w.x)+math.abs(v.y-w.y)+math.abs(v.z-w.z)>1e-7 then count=count+1;assert(h.face.points[v.physical]) end
  near(v.u,w.u);near(v.v,w.v)
  local p=seen[v.physical];if p then near(v.x,p.x);near(v.y,p.y);near(v.z,p.z) else seen[v.physical]=v end
end
assert(count>5)
local strokes=F.strokes(h.face,changed);assert(#strokes==8 and #strokes[1].points==21)
for _,s in ipairs(strokes) do for _,p in ipairs(s.points) do for j=1,3 do assert(p[j]==p[j] and math.abs(p[j])<math.huge) end end end
F.set(h.fs,{blinkL=1,blinkR=0});F.update(h.fs);assert(h.fs.values.blinkL==1 and h.fs.values.blinkR==0)
assert(not pcall(F.set,h.fs,{jaw=2}))
assert(not pcall(F.expression,h.fs,'unknown'))
local full=H.new({detailedFace=true,detailedHands=true})
assert(#full.rig.bones==44 and full.topology.closed and full.topology.components==1)
H.grasp(full,'L',1);H.expression(full,'O');H.update(full,1/60,0,-1,false)
assert(full.fs.values.pucker>0 and full.grip.L>0)
assert(loadfile('main.lua'))
print('Face tests: jaw weighting, morphs, attached strokes, independent blink and detailed hands integration')
