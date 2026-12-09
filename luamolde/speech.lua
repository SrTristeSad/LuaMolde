-- Timestamped viseme curves; no audio or engine dependency.
local S={}
local channels={'jaw','pucker','smile','tongue'}
local shapes={
  REST={0,0,0,0}, M={0,.10,0,0}, A={.90,0,.05,0},
  E={.40,0,.55,0}, I={.20,0,.85,0}, O={.65,.85,0,0},
  U={.25,1,0,0}, F={.22,.10,.12,0}, L={.42,0,.15,1},
  S={.17,0,.35,.35}, CH={.30,.45,.10,.35}, K={.46,0,.05,.20}
}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
function S.clip(events,duration)
  assert(type(events)=='table' and #events>0,'viseme events required')
  assert(finite(duration) and duration>0,'positive duration required')
  local c={duration=duration,frames={}}
  local previous=-1
  for i,e in ipairs(events) do
    assert(finite(e.time) and e.time>=0 and e.time<duration and e.time>previous,'invalid viseme timestamp')
    local shape=assert(shapes[e.viseme],'unknown viseme')
    local values={};for j,k in ipairs(channels) do values[k]=shape[j] end
    c.frames[i]={time=e.time,viseme=e.viseme,values=values};previous=e.time
  end
  if c.frames[1].time>0 then table.insert(c.frames,1,{time=0,viseme='REST',values={jaw=0,pucker=0,smile=0,tongue=0}}) end
  c.frames[#c.frames+1]={time=duration,viseme='REST',values={jaw=0,pucker=0,smile=0,tongue=0}}
  return c
end
-- Piecewise linear interpolation allows repeatable random-access audio sync.
function S.sample(c,time)
  assert(finite(time),'invalid speech time')
  time=math.max(0,math.min(c.duration,time))
  local frames=c.frames;local lo,hi=1,#frames
  while hi-lo>1 do local mid=math.floor((lo+hi)/2);if frames[mid].time<=time then lo=mid else hi=mid end end
  local a,b=frames[lo],frames[hi];local t=(time-a.time)/(b.time-a.time)
  local out={}
  for _,k in ipairs(channels) do out[k]=a.values[k]+(b.values[k]-a.values[k])*t end
  return out
end
function S.player(clip)
  assert(type(clip)=='table' and finite(clip.duration) and clip.duration>0 and clip.frames,'speech clip required')
  return {clip=clip,time=0,paused=false,external=false}
end
function S.seek(p,time)
  assert(finite(time),'invalid speech time')
  p.time=math.max(0,math.min(p.clip.duration,time));return S.sample(p.clip,p.time)
end
function S.update(p,dt)
  assert(finite(dt) and dt>=0,'invalid speech dt')
  return S.seek(p,p.time+(p.paused and 0 or dt))
end
return S
