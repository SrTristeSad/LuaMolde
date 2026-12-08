-- Optional LÖVE 11.x adapter. No graphics calls at require time.
local V=require('luamolde.view')
local L={}
function L.new(graphics)
  return {graphics=graphics or assert(love and love.graphics,'LÖVE graphics required')}
end
function L.draw(renderer,mesh,camera,options)
  options=options or {};local g=renderer.graphics
  local points,faces=V.triangles(mesh,camera);local data={}
  local color=options.color or {.83,.87,.96,1}
  for _,f in ipairs(faces) do for _,id in ipairs(f.ids) do
    local p,v=points[id],mesh.vertices[id];local light=options.unlit and 1 or f.light
    local tint=v.color or color
    data[#data+1]={p.x,p.y,v.u or 0,v.v or 0,tint[1]*light,tint[2]*light,tint[3]*light,tint[4] or 1}
  end end
  g.push('all');g.setColor(1,1,1,1)
  if #data>0 and options.surface~=false then
    if not renderer.mesh or renderer.count~=#data then renderer.mesh=g.newMesh(data,'triangles','dynamic');renderer.count=#data
    else renderer.mesh:setVertices(data) end
    renderer.mesh:setTexture(options.texture);g.draw(renderer.mesh)
  end
  if options.wire then
    g.setColor(.25,.4,.55,.7);g.setLineWidth(1)
    for _,f in ipairs(faces) do local a,b,c=points[f.ids[1]],points[f.ids[2]],points[f.ids[3]];g.line(a.x,a.y,b.x,b.y,c.x,c.y,a.x,a.y) end
  end
  g.pop();return #faces
end
function L.bones(renderer,pose,camera)
  local g=renderer.graphics;g.push('all');g.setLineWidth(3);g.setColor(1,.75,.3,1)
  for _,b in ipairs(pose.bones) do
    local a,z=V.project(camera,b.origin),V.project(camera,b.tip)
    g.line(a.x,a.y,z.x,z.y);g.circle('fill',a.x,a.y,4);g.circle('fill',z.x,z.y,3)
  end
  g.pop()
end
-- Three principal ellipsoid rings; optional collision box edges.
function L.volumes(renderer,volumes,camera,boxes)
  local g=renderer.graphics;g.push('all');g.setLineWidth(1.5)
  local colors={rigid={.95,.8,.45},muscle={.95,.4,.48},soft={.9,.65,.8},fat={.93,.77,.42},cartilage={.3,.85,.8}}
  for _,v in ipairs(volumes) do
    local color=colors[v.kind] or {1,1,1};g.setColor(color[1],color[2],color[3],.85)
    local function project(q)
      local p={};for i=1,3 do p[i]=v.center[i]+v.matrix[i][1]*q[1]*v.radii[1]+v.matrix[i][2]*q[2]*v.radii[2]+v.matrix[i][3]*q[3]*v.radii[3] end
      return V.project(camera,p)
    end
    for axis=1,3 do
      local line={};for j=0,32 do local a=j*2*math.pi/32;local q={0,0,0};q[axis%3+1]=math.cos(a);q[(axis+1)%3+1]=math.sin(a);local p=project(q);line[#line+1]=p.x;line[#line+1]=p.y end
      g.line(line)
    end
    if boxes then for axis=1,3 do for _,a in ipairs({-1,1}) do for _,b in ipairs({-1,1}) do
      local q={0,0,0};q[axis%3+1]=a;q[(axis+1)%3+1]=b;q[axis]=-1;local p=project(q);q[axis]=1;local z=project(q);g.line(p.x,p.y,z.x,z.y)
    end end end end
  end
  g.pop()
end
return L
