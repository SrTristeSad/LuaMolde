-- Cut rectangular openings in the regular grid of a tubular mold.
local B={}
local function integer(x) return type(x)=='number' and x==x and x%1==0 end
local function copy(x) local y={};for k,v in pairs(x) do y[k]=v end;return y end
local function key(a,b,c) return a..':'..b..':'..c end
function B.cut(mesh,holes)
  assert(type(mesh.rings)=='table' and #mesh.rings>=3,'regular tube rings required')
  assert(type(holes)=='table' and #holes>0,'holes required')
  local rings=mesh.rings;local n=#rings[1]-1
  for _,r in ipairs(rings) do assert(#r==n+1,'irregular ring resolution') end
  local remove,ports,directions={},copy(mesh.ports or {}),copy(mesh.portDirections or {})
  local previous={}
  for _,h in ipairs(holes) do
    assert(type(h.name)=='string' and h.name~='' and not ports[h.name] and h.name~='start' and h.name~='finish','invalid branch name')
    local a,b,c,d=h.row1,h.row2,h.col1,h.col2
    assert(integer(a) and integer(b) and integer(c) and integer(d) and a>=2 and b<=#rings-1 and a<b and c>=2 and d<=n and c<d,'branch must avoid ends and UV seam')
    for _,p in ipairs(previous) do
      assert(b<p.row1 or a>p.row2 or d<p.col1 or c>p.col2,'branch openings must not touch or overlap')
    end
    previous[#previous+1]=h
    for i=a,b-1 do for k=c,d-1 do
      local l,u=rings[i],rings[i+1]
      remove[key(l[k],u[k],l[k+1])]=true
      remove[key(l[k+1],u[k],u[k+1])]=true
    end end
    -- Winding follows the remaining surface, not the removed patch.
    local loop={}
    for k=c,d-1 do loop[#loop+1]=rings[a][k] end
    for i=a,b-1 do loop[#loop+1]=rings[i][d] end
    for k=d,c+1,-1 do loop[#loop+1]=rings[b][k] end
    for i=b,a+1,-1 do loop[#loop+1]=rings[i][c] end
    loop[#loop+1]=loop[1];ports[h.name]=loop;directions[h.name]=1
  end
  local faces,referenced={},{}
  for _,f in ipairs(mesh.faces) do
    local k=key(f[1],f[2],f[3])
    if remove[k] then remove[k]=nil
    else
      faces[#faces+1]=f
      for _,id in ipairs(f) do referenced[id]=true end
    end
  end
  assert(next(remove)==nil,'tube faces do not match ring grid')
  -- Compact discarded interior points, retain UV duplicates and physical IDs.
  local out=copy(mesh);out.vertices={};out.faces={};out.ports={};out.portDirections=directions;out.seams={}
  local remap,physical={},{}
  for i,v in ipairs(mesh.vertices) do if referenced[i] then
    local p=copy(v);local id=#out.vertices+1;remap[i]=id;out.vertices[id]=p
    if physical[v.physical] then out.seams[#out.seams+1]={physical[v.physical],id}
    else physical[v.physical]=id end
  end end
  for _,f in ipairs(faces) do out.faces[#out.faces+1]={remap[f[1]],remap[f[2]],remap[f[3]]} end
  for name,r in pairs(ports) do
    local loop={};for i,id in ipairs(r) do loop[i]=assert(remap[id],'unused port point') end;out.ports[name]=loop
  end
  local count=0;for _ in pairs(physical) do count=count+1 end;out.physicalCount=count
  out.rings=nil;out.frames=nil;out.physical=nil;out.report=nil
  return out
end
return B
