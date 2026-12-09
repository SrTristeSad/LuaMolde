-- Run from repository root with LÖVE 11.x. Library modules remain independent.
local lm=require('luamolde')
local V,L=require('luamolde.view'),require('luamolde.loveview')
local cube=require('examples.cube')
local H=require('examples.humanoid')
local humanoid
local drawingEditor,characterEditor
local drawing,drawingTexture,drawingPose,drawingSkin,drawingPlayer,drawingError
local presetIndex=1
local detailedHands=false
local detailedFace=false
local facialOrgans=false
local faceZoom=false
local expressionIndex=1
local expressions={'neutral','smile','sad','angry','surprised','A','O','M'}
local function buildBody(options)
  local config={};for k,v in pairs(options) do config[k]=v end
  config.detailedHands=detailedHands;config.detailedFace=detailedFace;config.facialOrgans=facialOrgans;config.oralDetails=facialOrgans
  return H.new(config)
end
local presets={{name='Standard',options={}},{name='Tall',options={proportions={scale=1.1,legs=1.15,arms=1.1,shoulders=.9,head=.9}}},{name='Broad',options={proportions={shoulders=1.15,hips=1.1,depth=1.15,limbWidth=1.15},anatomy={features={fat=1.15,chest=1.1}}}}}
local D=require('luamolde.depthview')
local depthRenderer,depthError
local perspective=true
local renderer,texture,binding,anatomy,player,tissue,muscle,ts,ms,pose,skin
local scene,fold,flat,wire,bones,volumes,boxes,surface,paused,textured=3,1,false,true,true,false,false,true,false,true
local yaw,pitch,zoom=.4,.15,1
function love.load()
  local ok=love.window.setMode(1000,700,{resizable=true,minwidth=640,minheight=480,depth=24})
  if not ok then love.window.setMode(1000,700,{resizable=true,minwidth=640,minheight=480}) end
  local _,_,flags=love.window.getMode()
  if ok and (flags.depth or 0)>0 then
    local success,result=pcall(D.new);if success then depthRenderer=result else depthError=tostring(result) end
  else depthError='Depth buffer unavailable' end
  love.window.setTitle('LuaMolde | Geometry Lab')
  renderer=L.new();local data=love.image.newImageData(128,128)
  for y=0,127 do for x=0,127 do local k=(math.floor(x/16)+math.floor(y/16))%2==0 and .95 or .62;data:setPixel(x,y,k,k,k,1) end end
  texture=love.graphics.newImage(data)
  local mesh=lm.Mesh.build(lm.Pattern.new{segments=24,step=.5,sections={{y=0,rx=2.3,rz=2},{y=5,rx=2.6,rz=2.2},{y=10,rx=1.8,rz=1.6},{y=14,rx=2,rz=1.7},{y=18,rx=1.25,rz=1.2}}})
  local marks={shoulder={0,0,0},elbow={0,10,0},wrist={0,18,0}}
  binding=lm.AutoRig.bind(marks,{{name='upper',from='shoulder',to='elbow'},{name='lower',parent='upper',from='elbow',to='wrist',min={0,0,0},max={0,0,140}}},mesh)
  anatomy=lm.Anatomy.new(binding,{upper='limb',lower='limb'})
  muscle=lm.Muscle.new(binding,{{name='flexor',bone='upper',from={bone='upper',point={0,4,0}},to={bone='lower',point={0,6,0}}}})
  tissue=lm.Tissue.new(anatomy);pose=lm.Rig.pose(binding.rig);ts=lm.Tissue.state(tissue,pose);ms=lm.Muscle.state(muscle)
  player=lm.Animation.player(lm.Animation.clip(binding.rig,{{time=0,easing='smooth'},{time=1.2,angles={lower={0,0,125}},easing='smooth'},{time=2.4}},{loop=true}))
  skin=lm.Rig.deform(binding,pose)
  humanoid=buildBody(presets[presetIndex].options)
  drawingEditor=require('examples.drawing_editor').new()
  drawing=require('examples.drawing').new()
  drawingPose=drawing.binding.rig.rest;drawingSkin=lm.Rig.deform(drawing.binding,drawingPose)
  drawingPlayer=lm.Animation.player(lm.Animation.clip(drawing.binding.rig,{{time=0,easing='smooth'},{time=1.2,angles={lower={75,0,0}},easing='smooth'},{time=2.4}},{loop=true}))
  if love.filesystem.getInfo('drawing-front.png') then
    local ok,result=pcall(love.graphics.newImage,'drawing-front.png')
    if ok and result:getWidth()==drawing.model.front.width and result:getHeight()==drawing.model.front.height then drawingTexture=result
    else drawingError='drawing-front.png must match the sample calibration (240 x 240)' end
  end
end
function love.update(dt)
  dt=math.min(dt,.05)
  if scene==6 then characterEditor:update(dt);return end
  if scene==5 then drawingEditor:update(dt);return end
  local speed=1.5*dt
  if love.keyboard.isDown('left') then yaw=yaw-speed end
  if love.keyboard.isDown('right') then yaw=yaw+speed end
  if love.keyboard.isDown('up') then pitch=math.min(1.5,pitch+speed) end
  if love.keyboard.isDown('down') then pitch=math.max(-1.5,pitch-speed) end
  if scene==1 then
    if love.keyboard.isDown('a') then fold=math.max(0,fold-dt) end
    if love.keyboard.isDown('d') then fold=math.min(1,fold+dt) end
  elseif scene==3 then
    if not paused then
      local k=love.keyboard.isDown
      if humanoid.organs and faceZoom then
        local mx,my=love.mouse.getPosition();local w,h=love.graphics.getDimensions()
        H.look(humanoid,math.max(-1,math.min(1,1-2*mx/w)),math.max(-1,math.min(1,1-2*my/h)))
      end
      H.update(humanoid,dt,(k('l') and 1 or 0)-(k('j') and 1 or 0),(k('k') and 1 or 0)-(k('i') and 1 or 0),k('lshift') or k('rshift'))
    end
  elseif scene==4 then
    if not paused then drawingPose=lm.Animation.update(drawingPlayer,dt);drawingSkin=lm.Rig.deform(drawing.binding,drawingPose) end
  elseif not flat and not paused then
    skin,pose=lm.Animation.deform(player,dt,binding,{muscle={model=muscle,state=ms},tissue={model=tissue,state=ts}})
  end
end
function love.draw()
  if scene==6 then characterEditor:draw();return end
  if scene==5 then drawingEditor:draw();return end
  local g=love.graphics;local w,h=g.getDimensions();g.clear(.075,.095,.13,1,true,true)
  local c=V.camera{yaw=yaw,pitch=pitch,x=w/2,y=h/2+12,scale=math.min(w,h)*(scene==1 and .19 or scene==3 and (.027*26/humanoid.height) or .038)*zoom,center=scene==1 and {.5,.5,0} or scene==3 and {humanoid.position[1],humanoid.height/2,humanoid.position[3]} or {0,9,0}}
  if scene==3 and faceZoom then
    local b=humanoid.pose.bones[humanoid.rig.names.head];local length=humanoid.rig.bones[humanoid.rig.names.head].length
    c.center={};for i=1,3 do c.center[i]=b.origin[i]+b.matrix[i][2]*length*.53 end
    c.scale=math.min(w,h)*.13*26/humanoid.height*zoom
  end
  local mesh=skin
  if scene==1 then mesh=lm.Origami.pose(cube.model,nil,fold)
  elseif scene==3 then mesh=H.visualMesh(humanoid)
  elseif scene==4 then mesh=drawingSkin
  elseif flat then mesh={vertices=lm.Mesh.position(binding.mesh,0),faces=binding.mesh.faces} end
  local options={wire=wire,surface=surface,texture=scene~=1 and textured and not (scene==3 and humanoid.organs) and texture or nil,color={.65,.8,1,1}}
  if scene==4 then options.texture=textured and drawingTexture or nil end
  local count;local pc;local gpu=perspective and depthRenderer and not (scene==2 and flat)
  local displayPose,displayVolumes
  if scene==3 then displayPose=humanoid.pose;if volumes then displayVolumes=H.volumes(humanoid) end
  elseif scene==4 then displayPose=drawingPose
  elseif scene==2 and not flat then displayPose=pose;if volumes then displayVolumes=lm.Tissue.volumes(tissue,ts,pose) end end
  if gpu then
    pc=D.camera(c,w,h,scene==1 and 6 or scene==3 and ((faceZoom and 13 or 55)*humanoid.height/26) or 40,.1,200)
    if scene==3 and not faceZoom then H.grid(humanoid,function(p) return D.project(pc,p) end,g) end
    count=D.draw(depthRenderer,mesh,pc,options)
    if wire then D.wire(depthRenderer,mesh,pc) end
    if bones and displayPose then D.bones(depthRenderer,displayPose,pc) end
    if displayVolumes then D.volumes(depthRenderer,displayVolumes,pc,boxes) end
  else
    if scene==3 and not faceZoom then H.grid(humanoid,function(p) return V.project(c,p) end,g) end
    count=L.draw(renderer,mesh,c,options)
    if bones and displayPose then L.bones(renderer,displayPose,c) end
    if displayVolumes then L.volumes(renderer,displayVolumes,c,boxes) end
  end
  if scene==3 and humanoid.face and surface then
    local function project(p) if pc then return D.project(pc,p) end;return V.project(c,p) end
    lm.Face.draw(humanoid.face,humanoid.pose,humanoid.skin,project,function(p) return V.project(c,p).depth end,g,humanoid.organs and {eye=true,pupil=true,mouth=true} or nil)
  end
  g.setColor(.88,.94,1,1);g.print('LUAMOLDE  /  GEOMETRY LAB',20,20);g.print(scene==1 and ('Origami cube | fold '..math.floor(fold*100)..'%') or (scene==3 and ('Humanoid | '..presets[presetIndex].name..' | '..humanoid.mode) or (scene==4 and '2D drawing | reconstructed arm' or (flat and 'Flat pattern' or 'Animated arm'))),20,45)
  g.print('Faces drawn: '..count..' | '..love.timer.getFPS()..' FPS | '..(gpu and 'Perspective / depth' or 'Orthographic'),20,70)
  g.setColor(.7,.78,.87,1);g.print('1 Cube   2 Arm   3 Humanoid   4 Drawing   5 Editor   6 Assembly',20,h-72)
  if scene==4 then g.print(drawingError or (drawingTexture and 'Custom front texture loaded' or 'Sample contours | optional drawing-front.png'),20,h-96) end
  if scene==3 then g.print('IJKL Move   Shift Run   G Jump   H Squat   N Body preset',20,h-96) end
  if scene==3 then g.print('M Detailed hands | U Left grip | O Right grip',20,h-120) end
  if scene==3 then g.print('Y Face | Z Zoom | E Expression | Q Blink | X Eyes / mouth | F2 Speech demo',20,h-144) end
  g.print('A/D Fold cube   F Flat arm   Space Pause   W Wire   S Surface',20,h-48)
  g.print('B Bones   V Anatomy   C Collision boxes   T Texture   P Projection',20,h-24)
end
function love.keypressed(k)
  if scene==6 and not ({['1']=true,['2']=true,['3']=true,['4']=true,['5']=true,['6']=true})[k] then characterEditor:key(k);return end
  if scene==5 and k~='1' and k~='2' and k~='3' and k~='4' and k~='6' then drawingEditor:key(k);return end
  if k=='1' then scene=1;yaw,pitch,zoom=.4,.15,1
  elseif k=='2' then scene=2;yaw,pitch,zoom=.4,.15,1
  elseif k=='3' then scene=3;yaw,pitch,zoom=.4,.15,1
  elseif k=='4' then scene=4;yaw,pitch,zoom=math.pi,0,1
  elseif k=='5' then scene=5
  elseif k=='6' then if not characterEditor then characterEditor=require('examples.character_editor').new() end;scene=6
  elseif k=='x' and scene==3 then
    facialOrgans=not facialOrgans;if facialOrgans then detailedFace=true end
    humanoid=buildBody(presets[presetIndex].options);expressionIndex=1
    faceZoom=facialOrgans;if faceZoom then yaw,pitch,zoom=math.pi,0,1 end
  elseif k=='y' and scene==3 then
    facialOrgans=false
    detailedFace=not detailedFace;humanoid=buildBody(presets[presetIndex].options);expressionIndex=1
    faceZoom=detailedFace;if detailedFace then yaw,pitch,zoom=math.pi,0,1 end
  elseif k=='z' and scene==3 then
    faceZoom=not faceZoom;if faceZoom then yaw,pitch,zoom=math.pi,0,1 end
  elseif k=='f2' and scene==3 and humanoid.face then
    if humanoid.speech then H.stopSpeech(humanoid)
    else H.speak(humanoid,lm.Speech.clip({{time=0,viseme='M'},{time=.16,viseme='A'},{time=.38,viseme='L'},{time=.52,viseme='O'},{time=.76,viseme='F'},{time=.93,viseme='I'},{time=1.2,viseme='REST'}},1.35)) end
  elseif k=='e' and scene==3 and humanoid.face then
    expressionIndex=expressionIndex%#expressions+1;H.expression(humanoid,expressions[expressionIndex])
  elseif k=='q' and scene==3 and humanoid.face then
    local blink=humanoid.fs.target.blinkL>.5 and 0 or 1;H.faceControls(humanoid,{blinkL=blink,blinkR=blink})
  elseif k=='m' and scene==3 then
    detailedHands=not detailedHands;humanoid=buildBody(presets[presetIndex].options)
  elseif (k=='u' or k=='o') and scene==3 and humanoid.hands then
    local side=k=='u' and 'L' or 'R';H.grasp(humanoid,side,1-humanoid.gripTarget[side])
  elseif k=='n' and scene==3 then
    local nextIndex=presetIndex%#presets+1
    local replacement=buildBody(presets[nextIndex].options)
    humanoid=replacement;presetIndex=nextIndex
  elseif k=='g' and scene==3 and not paused then H.action(humanoid,'jump')
  elseif k=='h' and scene==3 and not paused then H.action(humanoid,'squat')
  elseif k=='r' then yaw,pitch,zoom=.4,.15,1
  elseif k=='f' then flat=not flat;if flat then yaw,pitch=0,0 end
  elseif k=='space' then paused=not paused
  elseif k=='w' then wire=not wire elseif k=='s' then surface=not surface
  elseif k=='b' then bones=not bones elseif k=='v' then volumes=not volumes
  elseif k=='c' then boxes=not boxes;if boxes then volumes=true end
  elseif k=='t' then textured=not textured elseif k=='p' then perspective=not perspective end
end
function love.mousepressed(x,y,button)
  if scene==6 then characterEditor:press(x,y,button) elseif scene==5 then drawingEditor:press(x,y,button) end
end
function love.mousereleased(x,y,button)
  if scene==6 then characterEditor:release(button) elseif scene==5 then drawingEditor:release(button) end
end
function love.filedropped(file)
  if scene==6 then characterEditor:drop(file) elseif scene==5 then drawingEditor:drop(file) end
end
function love.mousemoved(x,y,dx,dy)
  if scene==6 then characterEditor:move(x,y,dx,dy);return end
  if scene==5 then drawingEditor:move(x,y,dx,dy);return end
  if love.mouse.isDown(1) then yaw=yaw+dx*.01;pitch=math.max(-1.5,math.min(1.5,pitch+dy*.01)) end
end
function love.wheelmoved(_,y) if scene==6 then characterEditor:wheel(y);return end;if scene==5 then drawingEditor:wheel(y);return end;zoom=math.max(.25,math.min(4,zoom*math.exp(y*.1))) end
