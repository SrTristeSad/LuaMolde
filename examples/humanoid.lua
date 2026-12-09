-- Test mannequin with a single connected closed surface.
local lm=require('luamolde')
local H={}
local function atan2(y,x)
  if x>0 then return math.atan(y/x) elseif x<0 then return math.atan(y/x)+(y>=0 and math.pi or -math.pi) elseif y~=0 then return y>0 and math.pi/2 or -math.pi/2 end
  return 0
end
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function cap(m,ring,start)
  local x,y,z=0,0,0;local n=#ring-1
  for j=1,n do local v=m.vertices[ring[j]];x=x+v.x;y=y+v.y;z=z+v.z end
  m.physicalCount=m.physicalCount+1
  local id=#m.vertices+1
  m.vertices[id]={x=x/n,y=y/n,z=z/n,u=.5,v=start and 0 or 1,physical=m.physicalCount}
  for j=1,n do m.faces[#m.faces+1]=start and {id,ring[j],ring[j+1]} or {id,ring[j+1],ring[j]} end
end
local function tube(rig,name,length,profile,segments,openStart,openFinish,startOffset,step)
  startOffset=startOffset or 0
  local sections={}
  for i,p in ipairs(profile) do sections[i]={y=p[1]*length,rx=p[2],rz=p[3]} end
  local m=lm.Mesh.build(lm.Pattern.new{segments=segments,step=step or .65,sections=sections})
  local b=rig.rest.bones[rig.names[name]];local mat=b.matrix
  m=lm.Surface.sweep(m,function(y)
    y=y+startOffset
    return {b.origin[1]+mat[1][2]*y,b.origin[2]+mat[2][2]*y,b.origin[3]+mat[3][2]*y},{mat[1][2],mat[2][2],mat[3][2]}
  end,{mat[1][1],mat[2][1],mat[3][1]})
  if not openStart then cap(m,m.rings[1],true);m.ports.start=nil end
  if not openFinish then cap(m,m.rings[#m.rings],false);m.ports.finish=nil end
  return m
end
function H.new(options)
  options=options or {};if options.facialOrgans or options.oralDetails then
    local config={};for k,v in pairs(options) do config[k]=v end;config.detailedFace=true;config.facialOrgans=true;options=config
  end
  local segments=options.segments or (options.detailedHands and 32 or options.detailedFace and 24 or 16)
  assert(not options.detailedHands or segments==32,'detailed hands require 32 body segments')
  assert(type(segments)=='number' and segments%2==0 and segments>=8 and segments<=32,'humanoid segments must be even, 8..32')
  assert(not options.facialOrgans or segments>=24,'facial organs require at least 24 segments')
  local proportions=lm.Proportions.new(options.proportions)
  local marks=lm.Proportions.landmarks(proportions)
  local scale=proportions.scale
  local spec={{name='pelvis',from='pelvis',to='waist'},{name='torso',parent='pelvis',from='waist',to='neck',role='torso'},{name='head',parent='torso',from='neck',to='crown',role='head'}}
  local map={spine='torso',head='head'}
  for _,side in ipairs({'L','R'}) do
    local function bone(n,parent,a,b,role,lo,hi)
      spec[#spec+1]={name=n..side,parent=parent,from=a..side,to=b..side,role=role,min=lo,max=hi}
    end
    bone('arm','torso','shoulder','elbow','limb',{-100,-45,-65},{100,45,65})
    bone('elbow','arm'..side,'elbow','wrist','limb',{-145,0,0},{0,0,0})
    bone('hand','elbow'..side,'wrist','finger',nil,{-45,-20,-20},{45,20,20})
    bone('hip','pelvis','hip','knee','limb',{-110,-25,-35},{80,25,35})
    bone('knee','hip'..side,'knee','ankle','limb',{0,0,0},{140,0,0})
    bone('foot','knee'..side,'ankle','toe',nil,{-35,0,0},{35,0,0})
    map['arm'..side]={bone='arm'..side,sign=-1}
    map['elbow'..side]={bone='elbow'..side,sign=-1}
    map['hip'..side]={bone='hip'..side,sign=-1}
    map['knee'..side]='knee'..side;map['ankle'..side]='foot'..side
  end
  local hands=options.detailedHands and lm.Hand.append(marks,spec,proportions) or nil
  if options.detailedFace then lm.Face.append(marks,spec) end
  local rig,roles=lm.AutoRig.generate(marks,spec)
  local parts,groups={},{}
  local function add(name,length,profile,allowed,openStart,openFinish,startOffset,step,partSegments)
    parts[#parts+1]=tube(rig,name,length,lm.Proportions.profile(proportions,name,profile),partSegments or segments,openStart,openFinish,startOffset,step or .65*scale);groups[#parts]=allowed
    return #parts
  end
  local function len(name) return rig.bones[rig.names[name]].length end
  add('pelvis',len('pelvis')+len('torso')-.4*scale*proportions.torso,{{0,2.6,1.6},{.15,3,1.8},{.48,2.4,1.5},{.8,3.1,1.9},{1,1.05,1}}, {'pelvis','torso'},false,true,0,.35*scale*proportions.torso)
  add('head',len('head'),{{0,.8,.8},{.2,1.65,1.4},{.55,2.15,1.8},{.8,1.8,1.55},{1,.2,.2}}, {'head'},true,false,0,options.detailedFace and .2*scale*proportions.head or nil)
  if options.facialOrgans then parts[2]=lm.FacialOrgans.mouth(parts[2],rig) end
  local muscleSpec={}
  local links={{a=1,b=2,rows=4}}
  local holes={}
  local width=math.floor(segments/4);local height=segments/2-width
  local top=#parts[1].rings-1
  for _,side in ipairs({'L','R'}) do
    local center=(side=='R' and segments/4 or segments*3/4)+1
    local col=math.floor(center-width/2)
    holes[#holes+1]={name='shoulder'..side,row1=top-height,row2=top,col1=col,col2=col+width}
    holes[#holes+1]={name='hip'..side,row1=2,row2=2+height,col1=col,col2=col+width}
  end
  parts[1]=lm.Branch.cut(parts[1],holes)
  for _,side in ipairs({'L','R'}) do
    local arm,elbow,hand='arm'..side,'elbow'..side,'hand'..side
    local hip,knee,foot='hip'..side,'knee'..side,'foot'..side
    local armPart=add(arm,len(arm)+len(elbow)-.35*scale*proportions.arms,{{0,1.25,1.2},{.24,1.3,1.2},{.55,.85,.85},{.73,.95,.9},{1,.55,.6}},{arm,elbow},true,true)
    links[#links+1]={a=1,ap='shoulder'..side,b=armPart,rows=4}
    local handPart
    if hands then
      local data=hands[side]
      handPart=#parts+1;parts[handPart]=lm.Hand.palm(rig,data);groups[handPart]={hand}
      for _,digit in ipairs(data.digits) do
        local length=0
        for _,name in ipairs(digit.bones) do length=length+len(name) end
        local r=digit.radius
        -- Radius is expressed in base mold units; add applies global and limb scales.
        local part=add(digit.bones[1],length,{{0,r,r},{.35,r*.94,r*.94},{.72,r*.78,r*.78},{1,r*.52,r*.52}},digit.bones,true,false,0,.15*scale*proportions.arms,6)
        links[#links+1]={a=handPart,ap=digit.name,b=part,rows=2}
      end
    else
      handPart=add(hand,len(hand)-.15*scale*proportions.arms,{{0,.55,.6},{.45,.68,.55},{1,.28,.28}},{hand},true,false,.15*scale*proportions.arms)
    end
    links[#links+1]={a=armPart,b=handPart,rows=3}
    local legPart=add(hip,len(hip)+len(knee)-1.25*scale*proportions.legs,{{0,1.25,1.2},{.22,1.55,1.4},{.57,.95,.9},{.77,1.1,1},{1,.65,.65}},{hip,knee},true,true,.9*scale*proportions.legs)
    links[#links+1]={a=1,ap='hip'..side,b=legPart,rows=4}
    local footPart=add(foot,len(foot)-.18*scale*proportions.legs,{{0,.65,.65},{.5,.85,.55},{1,.55,.38}},{foot},true,false,.18*scale*proportions.legs)
    links[#links+1]={a=legPart,b=footPart,rows=3}
    for _,pair in ipairs({{arm,elbow},{hip,knee}}) do
      muscleSpec[#muscleSpec+1]={name=pair[1]..'.flexor',bone=pair[1],from={bone=pair[1],point={0,len(pair[1])*.4,0}},to={bone=pair[2],point={0,len(pair[2])*.65,0}},gain=.65}
    end
  end
  local mesh,junctions=lm.Junction.assemble(parts,links)
  for _,link in ipairs(junctions) do
    local target,seen={},{}
    for _,id in ipairs({link.a,link.b}) do
      for _,name in ipairs(groups[id]) do
        if not seen[name] then target[#target+1]=name;seen[name]=true end
      end
    end
    groups[link.part]=target
  end
  assert(mesh.report.closed,'mannequin has open component edges')
  local topology=lm.Topology.inspect(mesh)
  assert(topology.components==1 and topology.closed and topology.manifold and topology.euler==2,'expected one closed genus-zero surface')
  local weights=lm.AutoRig.weights(rig,mesh,{parts=groups,smooth=.15*scale})
  local face=options.detailedFace and lm.Face.new(rig,mesh,2) or nil
  if face then lm.Face.weights(face,weights) end
  local organs=options.facialOrgans and lm.FacialOrgans.new(face,mesh,options.oralDetails) or nil
  local binding=lm.Rig.bind(rig,mesh,weights)
  local skinModel=lm.Skin.new(mesh)
  local skinMobility=lm.Skin.mobility(binding,options.skinMobility or {head=.3,handL=.55,handR=.55,footL=.45,footR=.45,torso=.9,pelvis=.9})
  if options.detailedAnatomy~=false then
    roles.pelvis='pelvisDetailed';roles.torso='torsoDetailed';roles.head='headDetailed'
    for _,side in ipairs({'L','R'}) do
      roles['arm'..side]='upperArm';roles['elbow'..side]='forearm'
      roles['hip'..side]='thigh';roles['knee'..side]='calf'
    end
  end
  local anatomy=lm.Anatomy.new(binding,roles,options.anatomy)
  if organs then for id in pairs(organs.interior) do anatomy.byPoint[id]=nil end end
  local contractile=lm.Contractile.new(anatomy,lm.Contractile.humanoid(anatomy))
  -- Avoid double bulging the same limb in the detailed-volume path.
  local muscle=lm.Muscle.new(binding,#contractile.items>0 and {} or muscleSpec)
  local tissue=lm.Tissue.new(anatomy,options.tissue)
  local clips={}
  for _,kind in ipairs({'idle','walk','run','jump','squat'}) do clips[kind]=lm.Motion.clip(rig,map,kind) end
  local pose=lm.Rig.pose(rig)
  return {rig=rig,mesh=mesh,binding=binding,face=face,fs=face and lm.Face.state(face) or nil,organs=organs,os=organs and lm.FacialOrgans.state(organs) or nil,hands=hands,grip={L=0,R=0},gripTarget={L=0,R=0},proportions=proportions,landmarks=marks,height=marks.crown[2],skinModel=skinModel,skinMobility=skinMobility,anatomy=anatomy,muscle=muscle,contractile=contractile,cs=lm.Contractile.state(contractile),tissue=tissue,ms=lm.Muscle.state(muscle),ts=lm.Tissue.state(tissue,pose),clips=clips,player=lm.Animation.player(clips.idle),mode='idle',position={0,0,0},heading=0,pose=pose,skin=lm.Rig.deform(binding,pose),parts=parts,groups=groups,junctions=junctions,topology=topology}
end
local function play(h,kind)
  if kind~=h.mode then lm.Animation.play(h.player,h.clips[kind],.12);h.mode=kind end
end
function H.action(h,kind)
  assert(kind=='jump' or kind=='squat','unknown mannequin action')
  if not h.action then h.action=kind;play(h,kind) end
end
function H.grasp(h,side,value)
  assert(h.hands,'detailed hands required')
  assert((side=='L' or side=='R') and finite(value) and value>=0 and value<=1,'invalid grip')
  h.gripTarget[side]=value
end
function H.expression(h,name)
  assert(h.face,'detailed face required');lm.Face.expression(h.fs,name)
end
function H.faceControls(h,controls)
  assert(h.face,'detailed face required');lm.Face.set(h.fs,controls)
end
function H.speak(h,clip)
  assert(h.face,'detailed face required');h.speech=lm.Speech.player(clip)
end
function H.speechTime(h,time)
  assert(h.speech,'no speech clip');lm.Speech.seek(h.speech,time);h.speech.external=true
end
function H.stopSpeech(h) h.speech=nil;if h.os then h.os.tongue=0 end end
function H.look(h,x,y)
  assert(h.organs,'facial organs required');lm.FacialOrgans.look(h.os,x,y)
end
function H.visualMesh(h)
  if not h.organs then return h.skin end
  return lm.FacialOrgans.visual(h.organs,h.os,h.fs,h.pose,h.skin)
end
function H.update(h,dt,dx,dz,run)
  assert(finite(dt) and dt>=0 and dt<=.25 and finite(dx) and finite(dz),'invalid mannequin step')
  local n=math.sqrt(dx*dx+dz*dz)
  if n>1 then dx,dz=dx/n,dz/n end
  if h.action and h.player.time>=h.clips[h.action].duration then h.action=nil end
  if not h.action then play(h,n>0 and (run and 'run' or 'walk') or 'idle') end
  if n>0 and h.action~='squat' then
    local speed=(run and 7 or 3.5)*h.proportions.scale*h.proportions.legs
    h.position[1]=h.position[1]+dx*speed*dt;h.position[3]=h.position[3]+dz*speed*dt
    local target=math.deg(atan2(-dx,-dz))
    local turn=(target-h.heading+180)%360-180
    h.heading=(h.heading+turn*math.min(1,dt*12)+180)%360-180
  end
  local _,s=lm.Animation.update(h.player,dt)
  if h.hands then
    for _,side in ipairs({'L','R'}) do
      h.grip[side]=h.gripTarget[side]+(h.grip[side]-h.gripTarget[side])*math.exp(-14*dt)
      lm.Hand.grip(h.hands[side],h.grip[side],s.angles)
    end
  end
  if h.face then
    local speech
    if h.speech then
      if not h.speech.external then lm.Speech.update(h.speech,dt) end
      speech=lm.Speech.sample(h.speech.clip,h.speech.time)
      if h.speech.time>=h.speech.clip.duration then H.stopSpeech(h);speech=nil end
    end
    lm.Face.update(h.fs,dt,speech);lm.Face.angles(h.fs,s.angles)
    if h.os then h.os.tongue=speech and speech.tongue or 0 end
  end
  s.angles.pelvis[2]=h.heading
  for j=1,3 do s.translation[j]=s.translation[j]+h.position[j] end
  h.pose=lm.Rig.pose(h.rig,s.angles,s.translation)
  lm.Muscle.update(h.muscle,h.ms,h.pose,dt)
  local skin=lm.Muscle.deform(h.muscle,h.ms,h.pose)
  if h.correctSkin~=false then
    skin,h.skinReport=lm.Skin.correct(h.skinModel,skin,{iterations=4,maxOffset=.35,mobility=h.skinMobility})
  else h.skinReport=nil end
  local scales,report=lm.Contractile.update(h.contractile,h.cs,h.pose,dt)
  h.muscleReport=report
  lm.Tissue.update(h.tissue,h.ts,h.pose,dt,{muscleScale=scales})
  h.skin,h.report=lm.Tissue.deform(h.tissue,h.ts,h.pose,skin)
  if h.face then h.skin=lm.Face.deform(h.face,h.fs,h.pose,h.skin) end
  if h.organs then
    lm.FacialOrgans.update(h.os,dt)
    h.skin=lm.FacialOrgans.deform(h.organs,h.fs,h.pose,h.skin)
  end
  return h.skin,h.pose,h.report
end
function H.volumes(h) return lm.Tissue.volumes(h.tissue,h.ts,h.pose) end
-- Draw before the surface; this grid is not a collision plane.
function H.grid(h,project,g)
  local x,z=math.floor(h.position[1]/4)*4,math.floor(h.position[3]/4)*4
  g.push('all');g.setColor(.25,.34,.45,.45);g.setLineWidth(1)
  for i=-5,5 do
    local a,b=project({x+i*4,0,z-20}),project({x+i*4,0,z+20})
    if a and b then g.line(a.x,a.y,b.x,b.y) end
    a,b=project({x-20,0,z+i*4}),project({x+20,0,z+i*4})
    if a and b then g.line(a.x,a.y,b.x,b.y) end
  end
  g.pop()
end
return H
