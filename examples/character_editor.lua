-- Edit parts using the existing annotation UI; apply explicitly to assembly.
local lm=require('luamolde')
local C=lm.Character
local Editor=require('examples.drawing_editor')
local L=require('luamolde.loveview')
local UI={};UI.__index=UI
function UI.new()
  local s=C.new(require('examples.character').document())
  return setmetatable({state=s,index=1,editors={},renderer=L.new(),editing=false,yaw=math.pi,pitch=.1,zoom=1,playing=false,clock=0,status='Tab selects a part. Enter edits it.'},UI)
end
function UI:part() return self.state.doc.parts[self.index] end
function UI:editor()
  local name=self:part().name
  if not self.editors[name] then self.editors[name]=Editor.new(C.partDocument(self.state,name)) end
  return self.editors[name]
end
function UI:update(dt)
  if self.editing then self:editor():update(dt)
  elseif self.playing then self.clock=self.clock+dt end
end
function UI:draw()
  local g=love.graphics;local w,h=g.getDimensions()
  if self.editing then
    self:editor():draw();g.setColor(.08,.12,.17,1);g.rectangle('fill',0,0,w,58)
    g.setColor(.95,.96,1,1);g.print('ASSEMBLY / '..self:part().name..' | Enter apply | Escape return',12,12)
    g.print('Drop a PNG on front or side. A scans alpha. Edit contours / joints.',12,34);return
  end
  g.clear(.075,.095,.13,1,true,true);g.setColor(.92,.96,1);g.print('LUAMOLDE / CHARACTER ASSEMBLY',16,16)
  local r=self.state.result;local a=35*math.sin(self.clock*3);local angles={}
  for _,s in ipairs({'L','R'}) do
    local sign=s=='L' and 1 or -1
    angles['arm'..s]={a*sign,0,0};angles['hip'..s]={-a*sign,0,0}
    angles['elbow'..s]={-math.max(0,a*sign),0,0};angles['knee'..s]={math.max(0,a*sign),0,0}
  end
  local pose=lm.Rig.pose(r.rig,angles);local mesh=lm.Rig.deform(r.binding,pose)
  local left=170;local c=lm.View.camera{x=left+(w-left)/2,y=h*.48,center={0,13,0},scale=math.min(w-left,h-125)*.87/26*self.zoom,yaw=self.yaw,pitch=self.pitch}
  g.setScissor(left,45,w-left,h-130);L.draw(self.renderer,mesh,c,{color={.75,.85,.98,1},wire=true});L.bones(self.renderer,pose,c);g.setScissor()
  for i,p in ipairs(self.state.doc.parts) do
    local y=58+(i-1)*25
    if i==self.index then g.setColor(.20,.40,.46);g.rectangle('fill',12,y,146,23,3,3) end
    g.setColor(.92,.96,1);g.print(p.name,22,y+4)
  end
  g.setColor(.7,.83,.88);g.print(#r.parts..' parts | '..#r.junctions..' welded bridges | '..#r.rig.bones..' bones',left,38)
  g.print('Tab select | Enter edit | Space animate | F5 export | Drag rotate',12,h-60)
  g.printf(self.status,12,h-36,w-24)
end
function UI:key(k)
  if self.editing then
    local editor=self:editor()
    if k=='return' or k=='kpenter' then
      editor:release(1);local ok,msg=C.replace(self.state,self:part().name,editor.state.doc)
      if ok then self.editing=false;self.status='Part applied. Assembly rebuilt.' else editor.status=msg end
    elseif k=='escape' then editor:release(1);self.editing=false;self.status='Draft retained; assembly unchanged.'
    else editor:key(k) end
    return
  end
  if k=='tab' then self.index=self.index%#self.state.doc.parts+1
  elseif k=='return' or k=='kpenter' then self.editing=true
  elseif k=='space' then self.playing=not self.playing
  elseif k=='f5' then local ok,msg=love.filesystem.write('character-annotations.lua',C.export(self.state));self.status=ok and ('Saved: '..love.filesystem.getSaveDirectory()..'/character-annotations.lua') or tostring(msg) end
end
function UI:press(x,y,b)
  if self.editing then self:editor():press(x,y,b);return end
  if b~=1 then return end
  if x<165 then local i=math.floor((y-58)/25)+1;if self.state.doc.parts[i] then self.index=i end
  else self.drag=true end
end
function UI:release(b) if self.editing then self:editor():release(b) end;if b==1 then self.drag=false end end
function UI:move(x,y,dx,dy)
  if self.editing then self:editor():move(x,y,dx,dy)
  elseif self.drag then self.yaw=self.yaw+dx*.015;self.pitch=math.max(-1.5,math.min(1.5,self.pitch+dy*.015)) end
end
function UI:wheel(y) if self.editing then self:editor():wheel(y) else self.zoom=math.max(.5,math.min(4,self.zoom*math.exp(y*.1))) end end
function UI:drop(file) if self.editing then self:editor():drop(file) else self.status='Select a part and press Enter before importing.' end end
return UI
