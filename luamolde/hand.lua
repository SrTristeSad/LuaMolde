-- Palm with a 32-edge wrist and five six-edge digit ports.
-- Local +Y follows the palm, +Z is its back; dimensions in mold units.
local H={}
local function unit(x,y,z)
  local n=math.sqrt(x*x+y*y+z*z);assert(n>1e-9,'degenerate hand direction');return {x/n,y/n,z/n}
end
local function world(origin,x,y,z,a,b,c)
  return {origin[1]+x[1]*a+y[1]*b+z[1]*c,origin[2]+x[2]*a+y[2]*b+z[2]*c,origin[3]+x[3]*a+y[3]*b+z[3]*c}
end
function H.append(marks,spec,p)
  local result={}
  for _,side in ipairs({'L','R'}) do
    local wrist,tip=marks['wrist'..side],marks['finger'..side]
    local y=unit(tip[1]-wrist[1],tip[2]-wrist[2],tip[3]-wrist[3])
    local z={0,0,1};local x={y[2],-y[1],0}
    local w=.68*p.scale*p.limbWidth;local d=.28*p.scale*p.limbWidth
    local a=p.scale*p.arms;local start,finish=.15*a,1.25*a
    local sign=side=='R' and 1 or -1
    local data={side=side,bone='hand'..side,width=w,depth=d,start=start,finish=finish,thumbSign=sign,digits={}}
    local function digit(name,localX,localY,dx,dy,length,count,radius,cell)
      local digit={name=name,bones={},radius=radius,cell=cell}
      local parent=data.bone
      local direction=unit(dx,dy,0)
      local fractions=count==2 and {0,.55,1} or {0,.43,.76,1}
      for j=1,count+1 do
        local mark=data.bone..'.'..name..'.p'..j
        local f=fractions[j]*length
        marks[mark]=world(wrist,x,y,z,localX+direction[1]*f,localY+direction[2]*f,0)
        if j<=count then
          local bone=data.bone..'.'..name..'.'..j
          spec[#spec+1]={name=bone,parent=parent,from=mark,to=data.bone..'.'..name..'.p'..(j+1),back=z,min={-95,0,0},max={0,0,0}}
          parent=bone;digit.bones[#digit.bones+1]=bone
        end
      end
      data.digits[#data.digits+1]=digit
    end
    local labels={'index','middle','ring','little'}
    local lengths={.92,1.05,.96,.74}
    for i,name in ipairs(labels) do
      local col=sign==1 and (11-3*(i-1)) or (2+3*(i-1))
      digit(name,-w+2*w*col/13,finish+.14*a,0,1,lengths[i]*a,3,.09,{col-1,col+1})
    end
    digit('thumb',sign*(w+.14*a),start+(finish-start)*.5,sign*.72,.69,.76*a,2,.105)
    result[side]=data
  end
  return result
end
-- Surface patches are generated with outward winding. The actual directed
-- boundary edges of the remaining faces determine the six port orientations.
function H.palm(rig,data)
  local b=rig.rest.bones[rig.names[data.bone]]
  local mat=b.matrix
  local x,y,z={mat[1][1],mat[2][1],mat[3][1]},{mat[1][2],mat[2][2],mat[3][2]},{mat[1][3],mat[2][3],mat[3][3]}
  local nx,ny,nz=13,6,3
  local m={vertices={},faces={},ports={},portDirections={},physicalCount=0}
  local ids={}
  local function id(i,j,k)
    local key=i..':'..j..':'..k
    if not ids[key] then
      local q=world(b.origin,x,y,z,-data.width+2*data.width*i/nx,data.start+(data.finish-data.start)*j/ny,-data.depth+2*data.depth*k/nz)
      local n=#m.vertices+1;ids[key]=n;m.vertices[n]={x=q[1],y=q[2],z=q[3],u=i/nx,v=j/ny,physical=n}
    end
    return ids[key]
  end
  local function quad(a,b,c,d)
    m.faces[#m.faces+1]={a,b,c};m.faces[#m.faces+1]={a,c,d}
  end
  -- Front/back, no holes.
  for i=0,nx-1 do for j=0,ny-1 do
    quad(id(i,j,0),id(i,j+1,0),id(i+1,j+1,0),id(i+1,j,0))
    quad(id(i,j,nz),id(i+1,j,nz),id(i+1,j+1,nz),id(i,j+1,nz))
  end end
  -- Sides; thumb opening on the designated side, two rows by one column.
  for j=0,ny-1 do for k=0,nz-1 do
    if not (data.thumbSign==-1 and j>=2 and j<4 and k==1) then
      quad(id(0,j,k),id(0,j,k+1),id(0,j+1,k+1),id(0,j+1,k))
    end
    if not (data.thumbSign==1 and j>=2 and j<4 and k==1) then
      quad(id(nx,j,k),id(nx,j+1,k),id(nx,j+1,k+1),id(nx,j,k+1))
    end
  end end
  -- Distal surface has four disjoint two-by-one cell openings.
  for i=0,nx-1 do for k=0,nz-1 do
    local hole=false
    for _,d in ipairs(data.digits) do if d.cell and i>=d.cell[1] and i<d.cell[2] and k==1 then hole=true end end
    if not hole then quad(id(i,ny,k),id(i,ny,k+1),id(i+1,ny,k+1),id(i+1,ny,k)) end
  end end
  -- No proximal cap: the wrist is a port.
  local edges={}
  for _,f in ipairs(m.faces) do for j=1,3 do
    local a,b=f[j],f[j%3+1];local key=math.min(a,b)..':'..math.max(a,b)
    local e=edges[key];if e then assert(e.a==b and e.b==a and e.count==1,'invalid palm winding');e.count=2
    else edges[key]={a=a,b=b,count=1} end
  end end
  local nextEdge={}
  for _,e in pairs(edges) do if e.count==1 then assert(not nextEdge[e.a],'branching palm boundary');nextEdge[e.a]=e.b end end
  local function port(name,first,count)
    local loop={first};local at=first
    for j=1,count do
      local n=assert(nextEdge[at],'open palm boundary');nextEdge[at]=nil;loop[#loop+1]=n;at=n
    end
    assert(at==first,'incorrect palm port length');m.ports[name]=loop;m.portDirections[name]=1
  end
  port('start',id(0,0,0),32)
  for _,d in ipairs(data.digits) do
    if d.cell then port(d.name,id(d.cell[1],ny,1),6)
    else port(d.name,id(data.thumbSign==1 and nx or 0,2,1),6) end
  end
  assert(next(nextEdge)==nil,'unassigned palm boundary')
  m.physicalCount=#m.vertices
  return m
end
function H.grip(data,value,angles)
  assert(type(value)=='number' and value==value and value>=0 and value<=1,'invalid grip')
  angles=angles or {}
  for _,digit in ipairs(data.digits) do
    local limits=digit.name=='thumb' and {45,65} or {65,85,55}
    for i,name in ipairs(digit.bones) do angles[name]={-limits[i]*value,0,0} end
  end
  return angles
end
return H
