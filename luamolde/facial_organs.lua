-- A welded recessed oral surface and separate pose-driven spherical eyes.
local Branch=require('luamolde.branch')
local Face=require('luamolde.face')
local O={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function copy(t) local r={};for k,v in pairs(t) do r[k]=v end;return r end
local function localPoint(b,p)
  local q={p[1]-b.origin[1],p[2]-b.origin[2],p[3]-b.origin[3]};local m=b.matrix
  return {m[1][1]*q[1]+m[2][1]*q[2]+m[3][1]*q[3],m[1][2]*q[1]+m[2][2]*q[2]+m[3][2]*q[3],m[1][3]*q[1]+m[2][3]*q[2]+m[3][3]*q[3]}
end
local function world(b,p)
  local q={};for i=1,3 do local m=b.matrix[i];q[i]=b.origin[i]+m[1]*p[1]+m[2]*p[2]+m[3]*p[3] end;return q
end
local function set(v,p) v.x,v.y,v.z=p[1],p[2],p[3] end
local function pos(v) return {v.x,v.y,v.z} end
local function mean(points)
  local c={0,0,0}
  for _,p in ipairs(points) do for j=1,3 do c[j]=c[j]+p[j]/#points end end;return c
end
-- Rotate the seam to the back before cutting the front patch. The new
-- recessed wall shares the original boundary IDs, leaving no open edges.
function O.mouth(mesh,rig)
  local b=rig.rest.bones[rig.names.head];local length=rig.bones[rig.names.head].length
  local m=copy(mesh);m.vertices={}
  for i,v in ipairs(mesh.vertices) do
    local q=copy(v);local p=localPoint(b,pos(v));p[1],p[3]=-p[1],-p[3]
    set(q,world(b,p));m.vertices[i]=q
  end
  local n=#m.rings[1]-1;assert(n>=24 and n%2==0,'mouth requires an even resolution >=24')
  local function nearest(t)
    local best,index=math.huge,2
    for i=2,#m.rings-1 do
      local p=localPoint(b,pos(m.vertices[m.rings[i][1]]))
      local d=math.abs(p[2]/length-t);if d<best then best,index=d,i end
    end
    return index
  end
  local a,z=nearest(.30),nearest(.39)
  assert(a<z,'mouth requires finer longitudinal resolution')
  local mid=n/2+1;local half=n>=30 and 2 or 1
  local out=Branch.cut(m,{{name='oral',row1=a,row2=z,col1=mid-half,col2=mid+half}})
  local rim=out.ports.oral;local count=#rim-1
  local points={};local maxId=0
  for _,v in ipairs(out.vertices) do maxId=math.max(maxId,v.physical) end
  for i=1,count do
    local v=out.vertices[rim[i]];v.oral=i;v.oralRole='rim';points[i]=localPoint(b,pos(v))
  end
  local center=mean(points)
  local inner={}
  local function add(p,role,index)
    maxId=maxId+1;local q=world(b,p);local id=#out.vertices+1
    out.vertices[id]={x=q[1],y=q[2],z=q[3],u=.5,v=.5,physical=maxId,oral=index,oralRole=role,color={.23,.065,.09,1}}
    out.physicalCount=out.physicalCount+1;return id
  end
  for i,p in ipairs(points) do
    inner[i]=add({center[1]+(p[1]-center[1])*.72,center[2]+(p[2]-center[2])*.72,p[3]+length*.12},'inner',i)
  end
  local cap=add({center[1],center[2],center[3]+length*.19},'center',1)
  for i=1,count do
    local j=i%count+1
    -- Oppose the directed boundary of the remaining skin.
    out.faces[#out.faces+1]={rim[j],rim[i],inner[i]}
    out.faces[#out.faces+1]={rim[j],inner[i],inner[j]}
    out.faces[#out.faces+1]={inner[j],inner[i],cap}
  end
  out.ports.oral=nil;out.portDirections.oral=nil
  return out
end
function O.new(face,mesh)
  local m={face=face,rig=face.rig,mesh=mesh,rim={},inner={},interior={},eyes={}}
  for i,v in ipairs(mesh.vertices) do
    if v.oralRole=='rim' then m.rim[v.oral]=i
    elseif v.oralRole=='inner' then m.inner[v.oral]=i;m.interior[v.physical]=true
    elseif v.oralRole=='center' then m.center=i;m.interior[v.physical]=true end
  end
  assert(#m.rim>=4 and #m.rim==#m.inner and m.center,'missing oral cavity')
  for _,side in ipairs({'L','R'}) do
    m.eyes[#m.eyes+1]={side=side,anchor=Face.sample(face,side=='L' and -.35 or .35,.63)}
  end
  return m
end
function O.state(model) return {model=model,x=0,y=0,tx=0,ty=0} end
function O.look(s,x,y)
  assert(finite(x) and finite(y) and math.abs(x)<=1 and math.abs(y)<=1,'invalid gaze')
  s.tx,s.ty=x,y
end
function O.update(s,dt)
  assert(finite(dt) and dt>=0,'invalid gaze dt')
  local k=math.exp(-16*dt);s.x=s.tx+(s.x-s.tx)*k;s.y=s.ty+(s.y-s.ty)*k
end
-- The rim follows the deforming face; rebuild the recessed inner wall from
-- the deformed rim so it does not get pushed outward by tissue projection.
function O.deform(model,fs,pose,source)
  assert(fs.model==model.face and pose.rig==model.rig,'incompatible facial state')
  local b=pose.bones[model.face.head];local length=model.face.length
  local out=copy(source);out.vertices={};for i,v in ipairs(source.vertices) do out.vertices[i]=copy(v) end
  local points={}
  for i,id in ipairs(model.rim) do points[i]=localPoint(b,pos(source.vertices[id])) end
  local c=mean(points);local aperture=.12+.88*fs.values.jaw
  local scaled={}
  for i,p in ipairs(points) do
    local q={p[1],c[2]+(p[2]-c[2])*aperture,p[3]}
    scaled[i]=q;set(out.vertices[model.rim[i]],world(b,q))
    set(out.vertices[model.inner[i]],world(b,{c[1]+(q[1]-c[1])*.72,c[2]+(q[2]-c[2])*.72,q[3]+length*.12}))
  end
  set(out.vertices[model.center],world(b,{c[1],c[2],c[3]+length*.19}))
  out.report=nil;out.physical=nil;out.frames=nil
  return out
end
local function anchor(q,mesh)
  local p={0,0,0}
  for j,id in ipairs(q.ids) do local v=mesh.vertices[id];local w=q.weights[j];p[1]=p[1]+v.x*w;p[2]=p[2]+v.y*w;p[3]=p[3]+v.z*w end
  return p
end
local function unit(x,y,z)
  local n=math.sqrt(x*x+y*y+z*z);return {x/n,y/n,z/n}
end
local function cross(a,b) return {a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]} end
-- Sphere rings are oriented along the gaze. The front polar bands carry
-- pupil/iris colors and rotate with the globe; the skin provides occlusion
-- in the depth renderer. Blink is an approximation by vertical scaling.
local function eye(model,s,fs,pose,mesh,out,e)
  local blink=fs.values['blink'..e.side]
  if blink>=.98 then return end
  local b=pose.bones[model.face.head];local center=localPoint(b,anchor(e.anchor,mesh))
  local radius=model.face.width*.19;center[3]=center[3]+radius*.48
  local dir=unit(s.x*.42,s.y*.35,-1)
  local xx=cross(dir,{0,1,0});xx=unit(xx[1],xx[2],xx[3]);local yy=cross(xx,dir)
  local rings={};local n=24
  local bands={0,.13,.18,.35,.43,.52,.8,1.15,1.57,2,2.5,math.pi}
  local colors={{.045,.035,.04,1},{.045,.035,.04,1},{.24,.43,.57,1},{.24,.43,.57,1},{.12,.22,.29,1},{.94,.94,.9,1}}
  for k,theta in ipairs(bands) do
    local ring={};local count=(k==1 or k==#bands) and 1 or n
    for j=1,count do
      local phi=(j-1)*2*math.pi/n;local p={}
      for i=1,3 do
        local d=dir[i]*math.cos(theta)+(xx[i]*math.cos(phi)+yy[i]*math.sin(phi))*math.sin(theta)
        p[i]=center[i]+radius*d*(i==2 and (1-.94*blink) or 1)
      end
      local v=world(b,p);ring[j]=#out.vertices+1
      out.vertices[ring[j]]={x=v[1],y=v[2],z=v[3],u=0,v=0,color=colors[math.min(k,#colors)],organ='eye'..e.side}
    end
    rings[k]=ring
  end
  for k=1,#rings-1 do
    local a,b=rings[k],rings[k+1]
    for j=1,n do
      local t=j%n+1
      if #a==1 then out.faces[#out.faces+1]={a[1],b[j],b[t]}
      elseif #b==1 then out.faces[#out.faces+1]={a[j],b[1],a[t]}
      else out.faces[#out.faces+1]={a[j],b[j],a[t]};out.faces[#out.faces+1]={a[t],b[j],b[t]} end
    end
  end
end
-- Render-only combined mesh; the independent eyes do not enter skin topology.
function O.visual(model,s,fs,pose,mesh)
  assert(s.model==model and fs.model==model.face and pose.rig==model.rig,'incompatible eye state')
  local out={vertices={},faces={}}
  for i,v in ipairs(mesh.vertices) do out.vertices[i]=v end
  for i,f in ipairs(mesh.faces) do out.faces[i]=f end
  for _,e in ipairs(model.eyes) do eye(model,s,fs,pose,mesh,out,e) end
  return out
end
return O
