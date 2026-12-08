-- Rigid panel folding on a rooted hinge tree. Angles are in degrees.
local O={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function sub(a,b) return {a[1]-b[1],a[2]-b[2],a[3]-b[3]} end
local function dot(a,b) return a[1]*b[1]+a[2]*b[2]+a[3]*b[3] end
local function cross(a,b) return {a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]} end
local function edge(panel,a,b)
  for i,v in ipairs(panel.vertices) do
    local w=panel.vertices[i%#panel.vertices+1]
    if (v==a and w==b) or (v==b and w==a) then return true end
  end
  return false
end
function O.new(spec)
  assert(type(spec)=='table' and type(spec.points)=='table' and type(spec.panels)=='table' and #spec.panels>0,'invalid origami pattern')
  local model={points={},panels={},hinges={}}
  for i,p in ipairs(spec.points) do
    assert(finite(p[1]) and finite(p[2]),'invalid 2D point')
    model.points[i]={p[1],p[2],0}
  end
  for i,p in ipairs(spec.panels) do
    assert(type(p.vertices)=='table' and #p.vertices>=3,'invalid panel')
    local panel={vertices={}}
    local seen={}
    for j,id in ipairs(p.vertices) do
      assert(model.points[id] and not seen[id],'invalid or duplicate vertex')
      panel.vertices[j]=id;seen[id]=true
    end
    -- Fan triangulation is supported for strictly convex CCW or CW panels.
    local sign
    for j=1,#panel.vertices do
      local a=model.points[panel.vertices[j]]
      local b=model.points[panel.vertices[j%#panel.vertices+1]]
      local c=model.points[panel.vertices[(j+1)%#panel.vertices+1]]
      local z=cross(sub(b,a),sub(c,b))[3]
      assert(math.abs(z)>1e-10,'degenerate panel corner')
      local s=z>0 and 1 or -1
      assert(not sign or sign==s,'panel must be convex');sign=s
      for _,id in ipairs(panel.vertices) do
        local q=model.points[id]
        assert(sign*cross(sub(b,a),sub(q,a))[3]>=-1e-10,'panel must be convex and simple')
      end
    end
    if i>1 then
      local h=p.hinge
      assert(type(h)=='table' and model.panels[h.parent],'parent must precede child')
      assert(h.a~=h.b and edge(panel,h.a,h.b) and edge(model.panels[h.parent],h.a,h.b),'hinge must share an edge')
      local d=sub(model.points[h.b],model.points[h.a]);assert(dot(d,d)>1e-12,'zero length hinge')
      local min,max=h.min or -180,h.max or 180
      local angle=h.angle or 0
      assert(finite(min) and finite(max) and min<=0 and max>=0 and min>=-180 and max<=180 and finite(angle),'invalid hinge angles')
      panel.hinge={parent=h.parent,a=h.a,b=h.b,min=min,max=max,angle=angle}
      model.hinges[i]=panel.hinge
    else assert(not p.hinge,'root cannot have a hinge') end
    model.panels[i]=panel
  end
  return model
end
local function identity(p) return {p[1],p[2],p[3]} end
local function transform(parent,a,b,angle)
  local origin=parent(a);local axis=sub(parent(b),origin)
  local n=math.sqrt(dot(axis,axis));axis={axis[1]/n,axis[2]/n,axis[3]/n}
  local c,s=math.cos(angle),math.sin(angle)
  return function(p)
    local v=sub(parent(p),origin);local k=cross(axis,v);local d=dot(axis,v)*(1-c)
    return {origin[1]+v[1]*c+k[1]*s+axis[1]*d,origin[2]+v[2]*c+k[2]*s+axis[2]*d,origin[3]+v[3]*c+k[3]*s+axis[3]*d}
  end
end
function O.pose(model,angles,progress)
  angles=angles or {};progress=progress or 1
  assert(finite(progress) and progress>=0 and progress<=1,'progress must be 0..1')
  local out={vertices={},faces={},seams={},panels={},angles={}}
  local transforms={}
  for i,panel in ipairs(model.panels) do
    local h=panel.hinge;local t=identity
    if h then
      local angle=angles[i];if angle==nil then angle=h.angle end
      assert(finite(angle),'invalid pose angle')
      angle=math.max(h.min,math.min(h.max,angle*progress));out.angles[i]=angle
      t=transform(transforms[h.parent],model.points[h.a],model.points[h.b],math.rad(angle))
    end
    transforms[i]=t
    local ids={};out.panels[i]=ids
    for _,id in ipairs(panel.vertices) do
      local p=t(model.points[id]);local k=#out.vertices+1;ids[id]=k
      out.vertices[k]={x=p[1],y=p[2],z=p[3],flatX=model.points[id][1],flatY=model.points[id][2],panel=i}
    end
    for j=2,#panel.vertices-1 do out.faces[#out.faces+1]={ids[panel.vertices[1]],ids[panel.vertices[j]],ids[panel.vertices[j+1]]} end
    if h then
      for _,id in ipairs({h.a,h.b}) do out.seams[#out.seams+1]={out.panels[h.parent][id],ids[id]} end
    end
  end
  return out
end
return O
