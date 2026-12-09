-- Assemble separately annotated 2D parts into one welded, rigged surface.
local D=require('luamolde.drawing')
local B=require('luamolde.branch')
local J=require('luamolde.junction')
local R=require('luamolde.rig')
local A=require('luamolde.autorig')
local T=require('luamolde.topology')
local E=require('luamolde.drawing_editor')
local C={}
local function clone(v)
  if type(v)~='table' then return v end
  local r={};for k,x in pairs(v) do r[k]=clone(x) end;return r
end
local function find(doc,name)
  for i,p in ipairs(doc.parts) do if p.name==name then return p,i end end
  error('unknown character part: '..tostring(name))
end
function C.build(doc)
  assert(type(doc.parts)=='table' and #doc.parts>=1 and #doc.parts<=64,'1..64 parts required')
  local parts,patterns,groups,names,marks,bones={},{},{},{},{},{}
  for i,p in ipairs(doc.parts) do
    assert(type(p.name)=='string' and p.name~='' and not names[p.name],'duplicate or invalid part')
    names[p.name]=i
    local model=D.new(p.calibration or doc.calibration)
    local mesh,pattern=D.tube(model,p.rows,{segments=p.segments or 16,step=p.step,capStart=p.capStart,capFinish=p.capFinish})
    mesh=D.uv(model,mesh,'front')
    if p.holes and #p.holes>0 then mesh=B.cut(mesh,p.holes) end
    parts[i],patterns[i],groups[i]=mesh,pattern,{}
    for label,point in pairs(D.landmarks(model,p.labels)) do
      assert(not marks[label],'duplicate landmark: '..label);marks[label]=point
    end
    assert(type(p.bones)=='table' and #p.bones>0,'part requires bone specifications')
    for _,b in ipairs(p.bones) do
      bones[#bones+1]=clone(b);groups[i][#groups[i]+1]=b.name
    end
  end
  local links={}
  for _,l in ipairs(doc.links or {}) do
    local q=clone(l);q.a=assert(names[l.a],'unknown link part');q.b=assert(names[l.b],'unknown link part')
    links[#links+1]=q
  end
  local mesh,junctions=J.assemble(parts,links)
  local topology=T.inspect(mesh)
  assert(topology.closed and topology.manifold and topology.components==1 and topology.euler==2,'character must be one closed genus-zero surface')
  for _,j in ipairs(junctions) do
    local seen,list={},{}
    for _,id in ipairs({j.a,j.b}) do
      for _,name in ipairs(groups[id]) do if not seen[name] then seen[name]=true;list[#list+1]=name end end
    end
    groups[j.part]=list
  end
  local rig,roles=A.generate(marks,bones)
  local weights=A.weights(rig,mesh,{parts=groups,smooth=doc.smooth or .15})
  return {mesh=mesh,parts=parts,patterns=patterns,groups=groups,junctions=junctions,names=names,topology=topology,rig=rig,roles=roles,binding=R.bind(rig,mesh,weights)}
end
function C.new(doc)
  local data=clone(doc);return {doc=data,result=C.build(data),revision=0}
end
-- Extract one editable document, leaving cross-part parents intact in the
-- project. Local preview uses only the internal bone hierarchy.
function C.partDocument(s,name)
  local p=find(s.doc,name);local doc={calibration=clone(p.calibration or s.doc.calibration),rows=clone(p.rows),labels=clone(p.labels),bones=clone(p.bones),segments=p.segments or 16}
  local seen={}
  for _,b in ipairs(doc.bones) do
    if not seen[b.parent] then b.parent=nil end
    seen[b.name]=true
  end
  return doc
end
function C.replace(s,name,edited)
  local doc=clone(s.doc);local p=find(doc,name)
  local ok,result=pcall(function()
    p.calibration=clone(edited.calibration);p.rows=clone(edited.rows);p.labels=clone(edited.labels)
    -- Keep existing links, resolutions, cuts and cross-part bone hierarchy.
    return C.build(doc)
  end)
  if not ok then return false,tostring(result) end
  s.doc,s.result=doc,result;s.revision=s.revision+1;return true
end
function C.export(s) return E.export({doc=s.doc}) end
return C
