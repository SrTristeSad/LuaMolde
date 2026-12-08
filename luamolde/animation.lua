-- Keyframe clips and independent playback states, in seconds and degrees.
local R=require('luamolde.rig')
local A={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function vec(v)
  assert(type(v)=='table' and finite(v[1]) and finite(v[2]) and finite(v[3]),'invalid animation vector')
  return {v[1],v[2],v[3]}
end
local function lerp(a,b,t) return {a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t,a[3]+(b[3]-a[3])*t} end
local function blend(rig,a,b,t)
  local out={angles={},translation=lerp(a.translation,b.translation,t)}
  for _,bone in ipairs(rig.bones) do out.angles[bone.name]=lerp(a.angles[bone.name],b.angles[bone.name],t) end
  return out
end
function A.clip(rig,frames,options)
  options=options or {};assert(type(frames)=='table' and #frames>=2,'two keyframes required')
  local c={rig=rig,frames={},loop=options.loop==true}
  local previous=-1
  for i,f in ipairs(frames) do
    assert(finite(f.time) and f.time>=0 and f.time>previous and (i~=1 or f.time==0),'invalid keyframe time')
    local easing=f.easing or 'linear';assert(easing=='linear' or easing=='smooth' or easing=='step','unknown easing')
    local pose=R.pose(rig,f.angles);local angles={}
    for j,b in ipairs(rig.bones) do angles[b.name]=vec(pose.bones[j].angles) end
    c.frames[i]={time=f.time,angles=angles,translation=vec(f.translation or {0,0,0}),easing=easing}
    previous=f.time
  end
  c.duration=previous;return c
end
function A.sample(c,time)
  assert(finite(time),'invalid sample time')
  if c.loop then time=time%c.duration else time=math.max(0,math.min(c.duration,time)) end
  local f=c.frames;local lo,hi=1,#f
  while hi-lo>1 do local mid=math.floor((lo+hi)/2);if f[mid].time<=time then lo=mid else hi=mid end end
  local a,b=f[lo],f[hi];local t=(time-a.time)/(b.time-a.time)
  if a.easing=='step' and t<1 then t=0 elseif a.easing=='smooth' then t=t*t*(3-2*t) end
  return blend(c.rig,a,b,t)
end
function A.player(clip)
  return {rig=clip.rig,clip=clip,time=0,rate=1,paused=false,fade=nil}
end
function A.current(p)
  local sample=A.sample(p.clip,p.time)
  if p.fade then local t=math.min(1,p.fade.elapsed/p.fade.duration);sample=blend(p.rig,p.fade.from,sample,t*t*(3-2*t)) end
  return sample
end
function A.play(p,clip,fade)
  assert(clip.rig==p.rig,'incompatible clip rig');fade=fade or 0
  assert(finite(fade) and fade>=0,'invalid fade duration')
  local from=A.current(p)
  p.clip,p.time=clip,0;p.fade=fade>0 and {from=from,elapsed=0,duration=fade} or nil
end
function A.update(p,dt)
  assert(finite(dt) and dt>=0 and finite(p.rate) and p.rate>=0,'invalid playback step or rate')
  if not p.paused then
    local nextTime=p.time+dt*p.rate;assert(finite(nextTime),'playback time overflow')
    p.time=p.clip.loop and nextTime%p.clip.duration or math.min(p.clip.duration,nextTime)
    if p.fade then p.fade.elapsed=p.fade.elapsed+dt;if p.fade.elapsed>=p.fade.duration then p.fade=nil end end
  end
  local s=A.current(p);return R.pose(p.rig,s.angles,s.translation),s
end
-- Update the existing deformation pipeline in one call. States are supplied
-- by the caller, so separate characters can share a clip without sharing dynamics.
function A.deform(player,dt,binding,options)
  options=options or {};assert(binding.rig==player.rig,'incompatible animation binding')
  if options.tissue then assert(dt<=.25,'tissue step must not exceed .25 seconds') end
  local pose=A.update(player,dt);local mesh,report
  if options.muscle then
    local m=options.muscle;local M=require('luamolde.muscle');assert(m.model.binding==binding,'incompatible muscle binding')
    M.update(m.model,m.state,pose,dt,m.overrides);mesh=M.deform(m.model,m.state,pose)
  end
  if options.tissue then
    local t=options.tissue;local T=require('luamolde.tissue');assert(t.model.anatomy.binding==binding,'incompatible tissue binding')
    T.update(t.model,t.state,pose,dt,t.inputs);mesh,report=T.deform(t.model,t.state,pose,mesh)
  elseif options.anatomy then
    assert(options.anatomy.binding==binding,'incompatible anatomy binding')
    mesh,report=require('luamolde.anatomy').deform(options.anatomy,pose,mesh)
  end
  return mesh or R.deform(binding,pose),pose,report
end
return A
