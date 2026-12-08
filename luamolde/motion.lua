-- Procedural motion clips, retargeted through explicit semantic bone channels.
local Animation=require('luamolde.animation')
local M={}
local pi=math.pi
local function num(x,d,lo,hi)
  if x==nil then x=d end
  assert(type(x)=='number' and x==x and x>=lo and x<=hi,'invalid motion parameter');return x
end
local roles={hipL=true,hipR=true,kneeL=true,kneeR=true,ankleL=true,ankleR=true,armL=true,armR=true,elbowL=true,elbowR=true,spine=true,head=true}
local presets={walk={duration=1,stride=28,knee=48,arm=22,bob=.025},run={duration=.65,stride=48,knee=85,arm=42,bob=.06},idle={duration=3},squat={duration=2},jump={duration=1}}
local function channels(rig,map)
  local out,seen={},{}
  for role,raw in pairs(map) do
    assert(roles[role],'unknown motion role')
    local c=type(raw)=='string' and {bone=raw} or raw
    assert(type(c)=='table' and rig.names[c.bone] and not seen[c.bone],'invalid or duplicate motion bone')
    local axis=num(c.axis,1,1,3);assert(axis%1==0,'invalid motion axis')
    local sign=num(c.sign,1,-1,1);assert(math.abs(sign)==1,'invalid motion sign')
    out[role]={bone=c.bone,axis=axis,sign=sign};seen[c.bone]=true
  end
  return out
end
function M.clip(rig,map,kind,options)
  options=options or {};local p=assert(presets[kind],'unknown motion')
  local c=channels(rig,map)
  local duration=num(options.duration,p.duration,.05,120)
  local samples=num(options.samples,32,8,240);assert(samples%1==0,'integer samples required')
  local amplitude=num(options.amplitude,1,0,2)
  local leg=0
  for _,role in ipairs({'hipL','kneeL','hipR','kneeR'}) do if c[role] then leg=leg+rig.bones[rig.names[c[role].bone]].length end end
  leg=leg/((c.hipL or c.kneeL) and (c.hipR or c.kneeR) and 2 or 1)
  local scale=num(options.scale,leg>0 and leg or rig.bones[1].length,1e-8,1e9)
  local height=num(options.height,.25*scale,0,1e9)
  if kind=='walk' or kind=='run' or kind=='squat' or kind=='jump' then
    assert(c.hipL and c.hipR and c.kneeL and c.kneeR,'motion requires both hips and knees')
  end
  local frames={}
  for i=0,samples do
    local t=i/samples;local phase=2*pi*(i==samples and 0 or t);local a={};local y=0
    local function set(role,v)
      local ch=c[role];if ch then local q={0,0,0};q[ch.axis]=v*amplitude*ch.sign;a[ch.bone]=q end
    end
    if kind=='walk' or kind=='run' then
      local s=math.sin(phase);local l=math.max(0,s);local r=math.max(0,-s)
      set('hipL',p.stride*s);set('hipR',-p.stride*s)
      set('kneeL',p.knee*l*l);set('kneeR',p.knee*r*r)
      set('ankleL',-15*l);set('ankleR',-15*r)
      set('armL',-p.arm*s);set('armR',p.arm*s)
      set('elbowL',kind=='run' and 65 or 12);set('elbowR',kind=='run' and 65 or 12)
      set('spine',kind=='run' and 8 or 2);set('head',-2*math.sin(2*phase))
      y=p.bob*scale*(1-math.cos(2*phase))/2
    elseif kind=='idle' then
      local s=math.sin(phase);set('spine',2*s);set('head',-.5*s)
    elseif kind=='squat' then
      local s=math.sin(pi*t)^2
      for _,side in ipairs({'L','R'}) do set('hip'..side,45*s);set('knee'..side,90*s);set('ankle'..side,-20*s);set('arm'..side,25*s) end
      set('spine',15*s);y=-.22*scale*s
    else
      local crouch=0;local flight=0
      if t<.2 then crouch=math.sin(pi*t/.2)^2
      elseif t<.8 then local u=(t-.2)/.6;flight=4*u*(1-u)
      else crouch=math.sin(pi*(t-.8)/.2)^2 end
      for _,side in ipairs({'L','R'}) do set('hip'..side,35*crouch+15*flight);set('knee'..side,70*crouch+30*flight);set('arm'..side,35*flight) end
      y=height*flight-.16*scale*crouch
    end
    frames[#frames+1]={time=t*duration,angles=a,translation={0,y*amplitude,0}}
  end
  return Animation.clip(rig,frames,{loop=kind=='walk' or kind=='run' or kind=='idle'})
end
return M
