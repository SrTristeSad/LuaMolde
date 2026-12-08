-- Orthographic projection and painter ordering, independent of LÖVE.
local V={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
function V.camera(options)
  options=options or {};local c={yaw=options.yaw or 0,pitch=options.pitch or 0,scale=options.scale or 1,x=options.x or 0,y=options.y or 0,center=options.center or {0,0,0}}
  assert(finite(c.yaw) and finite(c.pitch) and finite(c.scale) and c.scale>0 and finite(c.x) and finite(c.y),'invalid camera')
  for i=1,3 do assert(finite(c.center[i]),'invalid camera center') end
  return c
end
function V.project(c,p)
  local x,y,z=p[1]-c.center[1],p[2]-c.center[2],p[3]-c.center[3]
  local a,b=math.cos(c.yaw),math.sin(c.yaw);local d,e=math.cos(c.pitch),math.sin(c.pitch)
  local xx,zz=a*x+b*z,-b*x+a*z
  local yy,depth=d*y-e*zz,e*y+d*zz
  return {x=c.x+xx*c.scale,y=c.y-yy*c.scale,depth=depth}
end
function V.triangles(mesh,c)
  local points,faces={},{}
  for i,v in ipairs(mesh.vertices) do
    assert(finite(v.x) and finite(v.y) and finite(v.z),'invalid mesh vertex')
    points[i]=V.project(c,{v.x,v.y,v.z})
  end
  for i,f in ipairs(mesh.faces) do
    assert(#f==3,'triangular faces required')
    local a,b,d=points[f[1]],points[f[2]],points[f[3]]
    assert(a and b and d,'invalid face index')
    local ux,uy,uz=(b.x-a.x)/c.scale,(a.y-b.y)/c.scale,b.depth-a.depth
    local vx,vy,vz=(d.x-a.x)/c.scale,(a.y-d.y)/c.scale,d.depth-a.depth
    local nx,ny,nz=uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx
    local length=math.sqrt(nx*nx+ny*ny+nz*nz)
    if length>1e-10 and math.abs(nz)>1e-10 then
      faces[#faces+1]={index=i,ids=f,depth=(a.depth+b.depth+d.depth)/3,light=.35+.65*math.abs(nz)/length}
    end
  end
  table.sort(faces,function(a,b) if a.depth==b.depth then return a.index<b.index end;return a.depth<b.depth end)
  return points,faces
end
return V
