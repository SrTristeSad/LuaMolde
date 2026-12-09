-- LÖVE front/side annotation editor; core remains pure Lua.
local lm=require('luamolde')
local E=lm.DrawingEditor
local L=require('luamolde.loveview')
local V=lm.View
local sample=require('examples.drawing')
local UI={};UI.__index=UI
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
function UI.new(doc)
  doc=doc or {calibration=sample.calibration,rows=sample.rows,labels=sample.labels,bones=sample.bones}
  return setmetatable({state=E.new(doc),active='front',images={},renderer=L.new(),yaw=math.pi,pitch=.12,zoom=1,angle=0,playing=false,clock=0,selectedRow=2,status='Select a view, then drop a PNG. Drag handles to edit.'},UI)
end
function UI:layout(w,h)
  local gap=12;local pw=(w-4*gap)/3;local ph=h-154
  local panels={}
  for i,name in ipairs({'front','side','preview'}) do
    local x=gap+(i-1)*(pw+gap);local p={x=x,y=64,w=pw,h=ph}
    if name~='preview' then
      local v=self.state.doc.calibration[name];local s=math.min((pw-16)/v.width,(ph-36)/v.height)
      p.s=s;p.ix=x+(pw-v.width*s)*.5;p.iy=p.y+26+(ph-30-v.height*s)*.5
      p.iw=v.width*s;p.ih=v.height*s
    end
    panels[name]=p
  end
  return panels
end
function UI:result(ok,msg)
  self.status=ok and 'Model rebuilt successfully.' or tostring(msg or 'No change')
end
local function coords(p,x,y) return p.ix+x*p.s,p.iy+y*p.s end
local function inside(p,x,y) return x>=p.x and x<=p.x+p.w and y>=p.y and y<=p.y+p.h end
local function imageInside(p,x,y) return x>=p.ix and x<=p.ix+p.iw and y>=p.iy and y<=p.iy+p.ih end
function UI:draw()
  local g=love.graphics;local w,h=g.getDimensions();local panels=self:layout(w,h)
  g.clear(.075,.095,.13,1,true,true)
  g.setColor(.95,.96,1);g.print('LUAMOLDE / 2D MOLD EDITOR',12,12)
  g.setColor(.7,.78,.87);g.print('5 Editor | 1-4 Other scenes | Drop PNG into selected view',12,34)
  local doc=self.state.doc
  for _,name in ipairs({'front','side','preview'}) do
    local p=panels[name];g.setColor(.11,.14,.19);g.rectangle('fill',p.x,p.y,p.w,p.h,5,5)
    g.setColor(name==self.active and .43 or .24,name==self.active and .8 or .3,.75);g.rectangle('line',p.x,p.y,p.w,p.h,5,5)
    g.setColor(.9,.94,1);g.print(name=='front' and 'FRONT' or name=='side' and 'SIDE / DEPTH' or '3D PREVIEW',p.x+8,p.y+7)
    if name~='preview' then
      g.setScissor(p.x+2,p.y+24,p.w-4,p.h-26)
      g.setColor(.16,.19,.24);g.rectangle('fill',p.ix,p.iy,p.iw,p.ih)
      local img=self.images[name];local v=doc.calibration[name]
      if img then g.setColor(1,1,1,.85);g.draw(img.texture,p.ix,p.iy,0,p.iw/img.texture:getWidth(),p.ih/img.texture:getHeight()) end
      local ox,top=coords(p,v.originX,v.top);local _,bottom=coords(p,0,v.bottom)
      g.setColor(.37,.43,.52);g.line(ox,top,ox,bottom)
      for i,r in ipairs(doc.rows) do
        local q=r[name];local a,y=coords(p,q[1],q[3]);local b=coords(p,q[2],q[3])
        g.setColor(.35,.8,.7,i==self.selectedRow and 1 or .65);g.line(a,y,b,y)
        g.circle('fill',a,y,4);g.circle('fill',b,y,4)
        if i>1 then
          local prev=doc.rows[i-1][name];local pa,py=coords(p,prev[1],prev[3]);local pb=coords(p,prev[2],prev[3])
          g.line(pa,py,a,y);g.line(pb,py,b,y)
        end
      end
      g.setColor(1,.78,.36);g.setLineWidth(2)
      for _,b in ipairs(doc.bones) do
        local a,z=doc.labels[b.from][name],doc.labels[b.to][name]
        local x,y=coords(p,a[1],a[2]);local xx,yy=coords(p,z[1],z[2]);g.line(x,y,xx,yy)
      end
      for label,mark in pairs(doc.labels) do
        local q=mark[name];local x,y=coords(p,q[1],q[2]);g.circle('fill',x,y,5);g.print(label,x+7,y-8)
      end
      g.setLineWidth(1);g.setScissor()
    else
      local r=self.state.result;local bone=r.binding.rig.bones[#r.binding.rig.bones];local pose=lm.Rig.pose(r.binding.rig,{[bone.name]={self.angle,0,0}})
      local mesh=lm.Rig.deform(r.binding,pose)
      local first,last=r.pattern.sections[1],r.pattern.sections[#r.pattern.sections];local lo,hi={math.huge,math.huge,math.huge},{-math.huge,-math.huge,-math.huge}
      for _,v in ipairs(r.mesh.vertices) do for j,q in ipairs({v.x,v.y,v.z}) do lo[j]=math.min(lo[j],q);hi[j]=math.max(hi[j],q) end end
      local c=V.camera{x=p.x+p.w/2,y=p.y+p.h/2+10,center={(lo[1]+hi[1])/2,(lo[2]+hi[2])/2,(lo[3]+hi[3])/2},scale=math.min(p.w,p.h)*.8/math.max(hi[1]-lo[1],hi[2]-lo[2],hi[3]-lo[3])*self.zoom,yaw=self.yaw,pitch=self.pitch}
      g.setScissor(p.x+2,p.y+24,p.w-4,p.h-26)
      local img=self.images.front;L.draw(self.renderer,mesh,c,{texture=img and img.texture or nil,wire=true,color={.77,.86,.98,1}})
      L.bones(self.renderer,pose,c);g.setScissor()
    end
  end
  g.setColor(.75,.83,.92);g.print('A Scan alpha | +/- Depth | Insert/Delete Row | Ctrl+Z/Y Undo/Redo',12,h-78)
  g.print('Space Animate | Drag preview Rotate | Wheel Zoom | F5 Export',12,h-56)
  g.printf(self.status,12,h-32,w-24)
end
function UI:update(dt)
  if self.playing then self.clock=self.clock+dt;self.angle=37.5*(1-math.cos(self.clock*3)) end
end
function UI:press(x,y,button)
  if button~=1 then return end
  local p=self:layout(love.graphics.getDimensions())
  if inside(p.preview,x,y) then self.drag={preview=true};return end
  for _,name in ipairs({'front','side'}) do
    local a=p[name]
    if inside(a,x,y) then
      self.active=name;if not imageInside(a,x,y) then return end
      local best,dist=nil,12^2
      local function candidate(cx,cy,handle)
        local d=(x-cx)^2+(y-cy)^2;if d<dist then best,dist=handle,d end
      end
      for i,r in ipairs(self.state.doc.rows) do
        local q=r[name];for edge=1,2 do local xx,yy=coords(a,q[edge],q[3]);candidate(xx,yy,{row=i,edge=edge,view=name}) end
      end
      for label,mark in pairs(self.state.doc.labels) do
        local q=mark[name];local xx,yy=coords(a,q[1],q[2]);candidate(xx,yy,{label=label,view=name})
      end
      if best then self.drag=best;if best.row then self.selectedRow=best.row end;E.begin(self.state) end
      return
    end
  end
end
function UI:move(x,y,dx,dy)
  local d=self.drag;if not d then return end
  if d.preview then self.yaw=self.yaw+dx*.015;self.pitch=clamp(self.pitch+dy*.015,-1.5,1.5);return end
  local p=self:layout(love.graphics.getDimensions())[d.view]
  local a,b=(x-p.ix)/p.s,(y-p.iy)/p.s
  if d.row then self:result(E.edge(self.state,d.view,d.row,d.edge,a))
  else self:result(E.landmark(self.state,d.view,d.label,a,b)) end
end
function UI:release(button) if button==1 then E.finish(self.state);self.drag=nil end end
function UI:wheel(y) self.zoom=clamp(self.zoom*math.exp(y*.1),.5,4) end
function UI:drop(file)
  local ok,data=pcall(function()
    assert(file:open('r'));local bytes=file:read();file:close()
    return love.image.newImageData(love.filesystem.newFileData(bytes,'drawing.png'))
  end)
  if not ok then self:result(false,data);return end
  local w,h=data:getDimensions();local valid,texture=pcall(love.graphics.newImage,data)
  if not valid then self:result(false,texture);return end
  local good,msg=E.resize(self.state,self.active,w,h);self:result(good,msg)
  if good then
    self.images[self.active]={data=data,texture=texture}
    -- Images are external assets, not part of annotation history. Start a
    -- new history boundary so old image calibrations cannot be restored.
    self.state.undo={};self.state.redo={}
    self.status='Image loaded. A scans alpha on existing rows.'
  end
end
function UI:key(k)
  if self.drag then self:release(1) end
  local ctrl=love.keyboard.isDown('lctrl','rctrl')
  if k=='z' and ctrl then self:result(E.undo(self.state))
  elseif k=='y' and ctrl then self:result(E.redo(self.state))
  elseif k=='a' then local img=self.images[self.active];if img then self:result(E.scan(self.state,self.active,img.data)) else self:result(false,'Drop an image into selected view first.') end
  elseif k=='=' or k=='kp+' then self:result(E.depth(self.state,1.1))
  elseif k=='-' or k=='kp-' then self:result(E.depth(self.state,1/1.1))
  elseif k=='insert' then self:result(E.addRow(self.state,math.min(self.selectedRow,#self.state.doc.rows-1)))
  elseif k=='delete' then self:result(E.removeRow(self.state,self.selectedRow));self.selectedRow=math.min(self.selectedRow,#self.state.doc.rows)
  elseif k=='space' then self.playing=not self.playing
  elseif k=='f5' then
    local ok,msg=love.filesystem.write('drawing-annotations.lua',E.export(self.state))
    self.status=ok and ('Saved: '..love.filesystem.getSaveDirectory()..'/drawing-annotations.lua') or tostring(msg)
  end
end
return UI
