local lm=require('luamolde')
local P,H=lm.Proportions,require('examples.humanoid')
local function near(a,b,e) assert(math.abs(a-b)<(e or 1e-8),('expected %g got %g'):format(b,a)) end
local p=P.new();local m=P.landmarks(p)
near(m.crown[2],26);near(m.shoulderL[1],-3.1);near(m.fingerR[2],9.2);near(m.toeL[3],-2)
local q=P.new({scale=1.2,legs=1.1,arms=.9,torso=.9,head=1.1,shoulders=1.1,hips=.9})
local a=P.landmarks(q)
near(a.crown[2],1.2*(10*1.1+10.5*.9+5.5*1.1))
near(a.shoulderR[1],3.1*1.2*1.1)
near(a.hipL[1],-1.8*1.2*.9)
near(a.elbowR[2]-a.shoulderR[2],-5*1.2*.9)
near(a.kneeR[2]-a.hipR[2],-5.5*1.2*1.1)
local profile={{0,2,1},{.8,2,1},{1,2,1}}
local out=P.profile(q,'pelvis',profile)
near(out[1][2],2*1.2*.9);near(out[2][2],2*1.2*1.1);near(out[3][2],2*1.2*1.1)
near(profile[1][2],2)
assert(not pcall(P.new,{scale=0}))
assert(not pcall(P.new,{unknown=1}))
local standard=H.new({segments=12})
local scaled=H.new({segments=12,proportions={scale=1.2}})
near(scaled.height,standard.height*1.2)
for i,b in ipairs(scaled.rig.bones) do near(b.length,standard.rig.bones[i].length*1.2) end
assert(#scaled.mesh.vertices==#standard.mesh.vertices)
for i,v in ipairs(scaled.mesh.vertices) do local w=standard.mesh.vertices[i]
  near(v.x,w.x*1.2,1e-6);near(v.y,w.y*1.2,1e-6);near(v.z,w.z*1.2,1e-6)
end
local variants={
  {scale=1.1,legs=1.15,arms=1.1,shoulders=.9,head=.9},
  {shoulders=1.15,hips=1.1,depth=1.15,limbWidth=1.15},
  {scale=.75,torso=.8,legs=.8,arms=.8,head=.8}
}
for _,v in ipairs(variants) do
  local h=H.new({segments=12,proportions=v})
  assert(h.topology.closed and h.topology.components==1 and #h.rig.bones==15 and #h.anatomy.volumes==55 and #h.contractile.items==18)
  for i=1,12 do
    H.update(h,1/60,0,-1,false)
    local seen={}
    for _,p in ipairs(h.skin.vertices) do
      local w=seen[p.physical];if w then near(p.x,w.x);near(p.y,w.y);near(p.z,w.z) else seen[p.physical]=p end
    end
  end
  near(h.position[3],-3.5*.2*h.proportions.scale*h.proportions.legs)
end
assert(loadfile('main.lua'))
print('Proportions tests: landmarks, scale, topology, anatomy and 36 animation frames')
