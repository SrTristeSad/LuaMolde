local A={}
-- Join coaxial tubular molds at compatible ports. Local positions are
-- translated along Y. UV charts remain independent (part identifies chart).
function A.chain(meshes,epsilon)
  epsilon=epsilon or 1e-6
  assert(type(epsilon)=="number" and epsilon>0,"invalid epsilon")
  assert(type(meshes)=="table" and #meshes>0,"empty chain")
  local out={vertices={},faces={},seams={},joints={},physicalCount=0,length=0,parts={}}
  local previous
  for part,m in ipairs(meshes) do
    local offset=#out.vertices
    local ids={}
    if previous then
      assert(#previous==#m.ports.start,"incompatible port segment counts")
      for j,localId in ipairs(m.ports.start) do
        local old=out.vertices[previous[j]]
        local new=m.vertices[localId]
        assert(math.abs(old.x-new.x)<=epsilon and math.abs(old.y-(new.y+out.length))<=epsilon and math.abs(old.z-new.z)<=epsilon,"incompatible port geometry")
        ids[new.physical]=old.physical
      end
    end
    for _,v in ipairs(m.vertices) do
      if not ids[v.physical] then out.physicalCount=out.physicalCount+1;ids[v.physical]=out.physicalCount end
      out.vertices[#out.vertices+1]={x=v.x,y=v.y+out.length,z=v.z,u=v.u,v=v.v,part=part,physical=ids[v.physical]}
    end
    for _,f in ipairs(m.faces) do out.faces[#out.faces+1]={f[1]+offset,f[2]+offset,f[3]+offset} end
    for _,s in ipairs(m.seams) do out.seams[#out.seams+1]={s[1]+offset,s[2]+offset} end
    if previous then
      local joint={}
      for j,id in ipairs(m.ports.start) do joint[j]={previous[j],id+offset} end
      out.joints[#out.joints+1]=joint
    end
    previous={}
    for j,id in ipairs(m.ports.finish) do previous[j]=id+offset end
    out.parts[part]={first=offset+1,last=#out.vertices,y=out.length,length=m.length}
    out.length=out.length+m.length
  end
  return out
end
-- Force all UV duplicates to share one physical position after deformation.
function A.weld(vertices)
  local points={}
  for _,v in ipairs(vertices) do
    local p=points[v.physical]
    if not p then points[v.physical]={x=v.x,y=v.y,z=v.z}
    else v.x,v.y,v.z=p.x,p.y,p.z end
  end
  return vertices
end
return A
