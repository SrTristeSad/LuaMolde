-- Welded facial morphs and surface-attached illustrative feature strokes.
local F={}
local channels={'jaw','smile','frown','pucker','blinkL','blinkR','browL','browR','scowl'}
local known={};for _,k in ipairs(channels) do known[k]=true end
local presets={neutral={},smile={smile=1,browL=.15,browR=.15},sad={frown=.85,browL=.35,browR=.35},angry={scowl=1,frown=.4},surprised={jaw=.8,browL=1,browR=1,pucker=.3},
 A={jaw=.85},E={jaw=.35,smile=.55},I={jaw=.18,smile=.8},O={jaw=.55,pucker=.8},U={jaw=.2,pucker=1},M={pucker=.2}}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function clamp(x) return math.max(0,math.min(1,x)) end
local function smooth(x) x=clamp(x);return x*x*(3-2*x) end
local function bell(x,y,cx,cy,rx,ry) return math.exp(-((x-cx)/rx)^2-((y-cy)/ry)^2) end
local function localPoint(b,v)
  local x,y,z=v.x-b.origin[1],v.y-b.origin[2],v.z-b.origin[3]
  local m=b.matrix
  return {x*m[1][1]+y*m[2][1]+z*m[3][1],x*m[1][2]+y*m[2][2]+z*m[3][2],x*m[1][3]+y*m[2][3]+z*m[3][3]}
end
function F.append(marks,spec)
  local neck,crown=marks.neck,marks.crown
  local length=crown[2]-neck[2];assert(length>0,'upright humanoid head required')
  marks.jawPivot={neck[1],neck[2]+length*.44,neck[3]+length*.08}
  marks.jawAxis={neck[1],neck[2]+length*.62,neck[3]+length*.08}
  spec[#spec+1]={name='jaw',parent='head',from='jawPivot',to='jawAxis',min={-25,0,0},max={0,0,0}}
end
-- Barycentric sampling of the front-most head triangle in head-local XY.
local function sample(model,x,y)
  local best
  for _,f in ipairs(model.triangles) do
    local a,b,c=model.coords[f[1]],model.coords[f[2]],model.coords[f[3]]
    local d=(b[2]-c[2])*(a[1]-c[1])+(c[1]-b[1])*(a[2]-c[2])
    if math.abs(d)>1e-10 then
      local u=((b[2]-c[2])*(x-c[1])+(c[1]-b[1])*(y-c[2]))/d
      local v=((c[2]-a[2])*(x-c[1])+(a[1]-c[1])*(y-c[2]))/d
      local w=1-u-v
      if u>=-1e-8 and v>=-1e-8 and w>=-1e-8 then
        local z=u*a[3]+v*b[3]+w*c[3]
        if not best or z<best.z then best={ids=f,weights={u,v,w},z=z} end
      end
    end
  end
  assert(best,'face feature outside head surface')
  return best
end
F.sample=sample
function F.new(rig,mesh,part)
  local head=assert(rig.names.head);assert(rig.names.jaw,'jaw bone required')
  local length=rig.bones[head].length;local width=.39*length
  local model={rig=rig,mesh=mesh,head=head,length=length,width=width,coords={},points={},triangles={},strokes={}}
  for i,v in ipairs(mesh.vertices) do
    if v.part==part then
      local p=localPoint(rig.rest.bones[head],v);local x,y,z=p[1]/width,p[2]/length,p[3]/width
      model.coords[i]={x,y,z}
      -- A smooth mask keeps the skull, back and neck anchored.
      local front=smooth((-z-.05)/.6);local lower=smooth((.52-y)/.30)*smooth(y/.13)
      model.points[v.physical]={x=x,y=y,front=front,jaw=front*lower*.88}
    end
  end
  for _,f in ipairs(mesh.faces) do
    if model.coords[f[1]] and model.coords[f[2]] and model.coords[f[3]] then model.triangles[#model.triangles+1]=f end
  end
  local function stroke(name,points)
    local s={name=name,samples={}}
    for _,p in ipairs(points) do s.samples[#s.samples+1]=sample(model,p[1],p[2]) end
    model.strokes[#model.strokes+1]=s
  end
  for _,s in ipairs({-1,1}) do
    local eye={}
    for i=0,20 do local t=i*math.pi/10;eye[#eye+1]={s*.35+.19*math.cos(t),.63+.045*math.sin(t)} end
    stroke('eye',eye)
    stroke('pupil',{{s*.35,.614},{s*.35,.646}})
    stroke('brow',{{s*.16,.73},{s*.28,.755},{s*.43,.75},{s*.54,.72}})
  end
  stroke('nose',{{-.075,.49},{0,.46},{.075,.49}})
  local mouth={}
  for i=0,24 do local t=i*math.pi/12;mouth[#mouth+1]={.28*math.cos(t),.34+.024*math.sin(t)} end
  stroke('mouth',mouth)
  return model
end
function F.weights(model,weights)
  for id,p in pairs(model.points) do
    local w=weights[id];local old=w and w.head or 0
    if old>0 and p.jaw>1e-8 then w.head=old*(1-p.jaw);w.jaw=old*p.jaw end
  end
  return weights
end
function F.state(model)
  local s={model=model,target={},values={}}
  for _,k in ipairs(channels) do s.target[k]=0;s.values[k]=0 end
  return s
end
function F.set(s,controls)
  for k,v in pairs(controls) do assert(known[k] and finite(v) and v>=0 and v<=1,'invalid face control') end
  for k,v in pairs(controls) do s.target[k]=v end
end
function F.expression(s,name)
  local p=assert(presets[name],'unknown face expression')
  for _,k in ipairs(channels) do s.target[k]=p[k] or 0 end
end
function F.update(s,dt,speech)
  assert(dt==nil or finite(dt) and dt>=0,'invalid facial dt')
  for _,k in ipairs(channels) do
    local t=s.target[k]
    if speech then
      if k=='jaw' or k=='pucker' then t=speech[k]
      elseif k=='smile' then t=math.max(t,speech.smile) end
    end
    s.values[k]=dt and t+(s.values[k]-t)*math.exp(-(k:sub(1,5)=='blink' and 35 or 14)*dt) or t
  end
  return s.values
end
function F.angles(s,angles)
  angles=angles or {};angles.jaw={-25*s.values.jaw,0,0};return angles
end
function F.deform(model,s,pose,source)
  assert(s.model==model and pose.rig==model.rig and #source.vertices==#model.mesh.vertices,'incompatible face')
  local v=s.values;local offsets={};local b=pose.bones[model.head];local m=b.matrix
  for id,p in pairs(model.points) do
    local x,y=p.x,p.y;local ax=math.abs(x);local side=x>=0 and 'R' or 'L'
    local corner=bell(ax,y,.26,.34,.23,.13);local mouth=bell(x,y,0,.34,.38,.10)
    local eye=bell(ax,y,.35,.63,.26,.095);local brow=bell(ax,y,.35,.74,.28,.085)
    local blink=v['blink'..side];local raise=v['brow'..side]
    local dx=(v.smile*.055*x*corner-v.pucker*.42*x*mouth)*model.width
    local dy=((v.smile*.055-v.frown*.05)*corner-(y-.63)*blink*eye*.96+raise*.055*brow-v.scowl*.045*brow*(1-clamp(ax/.6)))*model.length
    local dz=(-v.pucker*.13*mouth-v.smile*.04*bell(ax,y,.47,.46,.25,.18))*model.width
    local f=p.front
    offsets[id]={f*(m[1][1]*dx+m[1][2]*dy+m[1][3]*dz),f*(m[2][1]*dx+m[2][2]*dy+m[2][3]*dz),f*(m[3][1]*dx+m[3][2]*dy+m[3][3]*dz)}
  end
  local out={};for k,x in pairs(source) do out[k]=x end;out.vertices={}
  for i,p in ipairs(source.vertices) do
    assert(p.physical==model.mesh.vertices[i].physical,'incompatible vertex order')
    local q={};for k,x in pairs(p) do q[k]=x end
    local d=offsets[p.physical];if d then q.x,q.y,q.z=q.x+d[1],q.y+d[2],q.z+d[3] end
    out.vertices[i]=q
  end
  out.physical=nil;out.report=nil;out.frames=nil
  return out
end
function F.strokes(model,mesh)
  local out={}
  for _,s in ipairs(model.strokes) do
    local line={name=s.name,points={}}
    for _,q in ipairs(s.samples) do
      local p={0,0,0}
      for j,id in ipairs(q.ids) do local v=mesh.vertices[id];local w=q.weights[j];p[1]=p[1]+v.x*w;p[2]=p[2]+v.y*w;p[3]=p[3]+v.z*w end
      line.points[#line.points+1]=p
    end
    out[#out+1]=line
  end
  return out
end
-- Debug/preview strokes: hide from rear view. No per-pixel occlusion.
function F.draw(model,pose,mesh,project,depth,g,skip)
  local b=pose.bones[model.head];local a=b.origin
  local front={a[1]-b.matrix[1][3],a[2]-b.matrix[2][3],a[3]-b.matrix[3][3]}
  if depth(front)-depth(a)<.25 then return end
  g.push('all');g.setLineWidth(2)
  for _,s in ipairs(F.strokes(model,mesh)) do
    if not (skip and skip[s.name]) then
    if s.name=='mouth' then g.setColor(.38,.12,.19,1) else g.setColor(.10,.14,.20,1) end
    for i=2,#s.points do
      local p,q=project(s.points[i-1]),project(s.points[i])
      if p and q then g.line(p.x,p.y,q.x,q.y) end
    end
    end
  end
  g.pop()
end
return F
