-- Optional perspective/depth adapter for LÖVE 11.x. Pure math is testable alone.
local V=require('luamolde.view')
local D={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
function D.camera(base,width,height,distance,near,far)
  near=near or .1;far=far or distance*10
  assert(finite(width) and width>0 and finite(height) and height>0 and finite(distance) and finite(near) and finite(far) and near>0 and distance>near and far>distance,'invalid perspective camera')
  return {base=base,width=width,height=height,distance=distance,near=near,far=far}
end
-- Raw orthographic coordinates become homogeneous clip coordinates. The GPU
-- clips against the near/far planes and interpolates UVs perspective-correctly.
function D.clip(c,p)
  local q=V.project(c.base,p);local w=c.distance-q.depth
  local x=2*(q.x-c.base.x)*c.distance/c.width+(2*c.base.x/c.width-1)*w
  local y=-2*(q.y-c.base.y)*c.distance/c.height+(1-2*c.base.y/c.height)*w
  local z=(c.far+c.near)/(c.far-c.near)*w-2*c.far*c.near/(c.far-c.near)
  return {x,y,z,w}
end
function D.project(c,p)
  local q=D.clip(c,p);local w=q[4]
  if w<c.near or w>c.far then return nil end
  return {x=(q[1]/w+1)*c.width/2,y=(1-q[2]/w)*c.height/2,depth=w}
end
function D.data(mesh,c,options)
  options=options or {};local color=options.color or {.83,.87,.96,1}
  local positions,raw,data={},{},{}
  for i,v in ipairs(mesh.vertices) do
    assert(finite(v.x) and finite(v.y) and finite(v.z),'invalid vertex')
    local p={v.x,v.y,v.z};positions[i]=D.clip(c,p);raw[i]=V.project(c.base,p)
  end
  for _,f in ipairs(mesh.faces) do
    assert(#f==3,'triangular faces required')
    local a,b,d=raw[f[1]],raw[f[2]],raw[f[3]];assert(a and b and d,'invalid face index')
    local s=c.base.scale
    local ux,uy,uz=(b.x-a.x)/s,(a.y-b.y)/s,b.depth-a.depth
    local vx,vy,vz=(d.x-a.x)/s,(a.y-d.y)/s,d.depth-a.depth
    local nx,ny,nz=uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx
    local length=math.sqrt(nx*nx+ny*ny+nz*nz)
    if length>1e-10 then
      local light=options.unlit and 1 or .35+.65*math.abs(nz)/length
      for _,id in ipairs(f) do local p,v=positions[id],mesh.vertices[id];local tint=v.color or color;data[#data+1]={p[1],p[2],p[3],p[4],v.u or 0,v.v or 0,tint[1]*light,tint[2]*light,tint[3]*light,tint[4] or 1} end
    end
  end
  return data
end
local shaderSource=[[
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  return vertex_position;
}
]]
function D.new(graphics)
  local g=graphics or assert(love and love.graphics,'LÖVE graphics required')
  return {graphics=g,shader=g.newShader(shaderSource)}
end
function D.draw(r,mesh,c,options)
  options=options or {};local g=r.graphics;local data=D.data(mesh,c,options)
  if #data==0 or options.surface==false then return #data/3 end
  if not r.mesh or r.count~=#data then
    r.mesh=g.newMesh({{'VertexPosition','float',4},{'VertexTexCoord','float',2},{'VertexColor','float',4}},data,'triangles','dynamic');r.count=#data
  else r.mesh:setVertices(data) end
  r.mesh:setTexture(options.texture)
  g.push('all');g.setColor(1,1,1,1);g.setShader(r.shader);g.setDepthMode('less',true);g.setMeshCullMode('none');g.draw(r.mesh);g.pop()
  return #data/3
end
-- Debug overlays intentionally ignore occlusion. Clip line endpoints on CPU.
function D.overlay(r,c,points,color)
  local g=r.graphics;g.push('all');g.setColor(color[1],color[2],color[3],color[4] or 1)
  for i=2,#points do local a,b=D.project(c,points[i-1]),D.project(c,points[i]);if a and b then g.line(a.x,a.y,b.x,b.y) end end
  g.pop()
end
function D.wire(r,mesh,c)
  local g=r.graphics;local points={}
  for i,v in ipairs(mesh.vertices) do points[i]=D.project(c,{v.x,v.y,v.z}) end
  g.push('all');g.setColor(.25,.4,.55,.55);g.setLineWidth(1)
  for _,f in ipairs(mesh.faces) do for i=1,3 do
    local a,b=points[f[i]],points[f[i%3+1]];if a and b then g.line(a.x,a.y,b.x,b.y) end
  end end
  g.pop()
end
function D.bones(r,pose,c)
  for _,b in ipairs(pose.bones) do D.overlay(r,c,{b.origin,b.tip},{1,.75,.3,1}) end
end
function D.volumes(r,volumes,c,boxes)
  local colors={rigid={.95,.8,.45},muscle={.95,.4,.48},soft={.9,.65,.8},fat={.93,.77,.42},cartilage={.3,.85,.8}}
  for _,v in ipairs(volumes) do
    local color=colors[v.kind] or {1,1,1}
    local function world(q)
      local p={};for i=1,3 do p[i]=v.center[i]+v.matrix[i][1]*q[1]*v.radii[1]+v.matrix[i][2]*q[2]*v.radii[2]+v.matrix[i][3]*q[3]*v.radii[3] end;return p
    end
    for axis=1,3 do
      local points={};for j=0,32 do local a=j*2*math.pi/32;local q={0,0,0};q[axis%3+1]=math.cos(a);q[(axis+1)%3+1]=math.sin(a);points[#points+1]=world(q) end
      D.overlay(r,c,points,color)
    end
    if boxes then for axis=1,3 do for _,a in ipairs({-1,1}) do for _,b in ipairs({-1,1}) do
      local q={0,0,0};q[axis%3+1]=a;q[(axis+1)%3+1]=b;q[axis]=-1;local p=world(q);q[axis]=1;D.overlay(r,c,{p,world(q)},color)
    end end end end
  end
end
return D
