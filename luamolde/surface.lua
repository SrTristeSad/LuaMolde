-- Swept tubular surfaces and explicitly matched ports. Pure Lua.
local C=require('luamolde.closure')
local S={}
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function vec(v)
  assert(type(v)=='table' and finite(v[1]) and finite(v[2]) and finite(v[3]),'invalid vector')
  return {v[1],v[2],v[3]}
end
local function add(a,b) return {a[1]+b[1],a[2]+b[2],a[3]+b[3]} end
local function mul(a,s) return {a[1]*s,a[2]*s,a[3]*s} end
local function dot(a,b) return a[1]*b[1]+a[2]*b[2]+a[3]*b[3] end
local function cross(a,b) return {a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]} end
local function unit(a)
  local n=math.sqrt(dot(a,a));assert(n>1e-10 and finite(n),'zero tangent or frame axis')
  return mul(a,1/n)
end
local function copy(a) local b={};for k,v in pairs(a) do b[k]=v end;return b end
-- Minimum rotation between consecutive tangents; no arbitrary frame twist.
local function transport(x,old,new)
  local k=cross(old,new);local c=math.max(-1,math.min(1,dot(old,new)))
  assert(c>-0.999999,'path reverses too sharply; add samples or smooth the path')
  return add(add(x,cross(k,x)),mul(cross(k,cross(k,x)),1/(1+c)))
end
function S.sweep(mesh,path,xHint)
  assert(type(path)=='function' and mesh.rings and #mesh.rings>=2,'expected tubular mesh and path function')
  local out=copy(mesh);out.vertices={};out.frames={}
  local previous,x
  for i,ring in ipairs(mesh.rings) do
    local y=mesh.vertices[ring[1]].y
    local center,tangent=path(y,mesh.length)
    center=vec(center);tangent=unit(vec(tangent))
    if previous then x=transport(x,previous,tangent)
    else x=vec(xHint or {1,0,0}) end
    x=unit(add(x,mul(tangent,-dot(x,tangent))))
    local z=unit(cross(x,tangent))
    out.frames[i]={center=center,x=x,y=tangent,z=z}
    for _,id in ipairs(ring) do
      local v=copy(mesh.vertices[id]);local p=add(center,add(mul(x,v.x),mul(z,v.z)))
      v.x,v.y,v.z=p[1],p[2],p[3];out.vertices[id]=v
    end
    previous=tangent
  end
  return out
end
-- Parts are already placed in a common coordinate space by sweep.
-- Each link names two compatible, unused ring ports and a cyclic shift.
function S.assemble(parts,links,tolerance)
  assert(type(parts)=='table' and #parts>0,'empty assembly')
  tolerance=tolerance or 1e-6
  local mesh={vertices={},faces={},seams={}}
  local ports,used,charts={},{},{}
  for i,p in ipairs(parts) do
    local offset=#mesh.vertices;local physical={};ports[i]={};used[i]={}
    charts[i]={first=offset+1,last=offset+#p.vertices}
    for j,v in ipairs(p.vertices) do
      local id=offset+j;local w=copy(v);w.part=i;mesh.vertices[id]=w
      assert(v.physical,'missing physical ID')
      if physical[v.physical] then mesh.seams[#mesh.seams+1]={physical[v.physical],id}
      else physical[v.physical]=id end
    end
    for _,f in ipairs(p.faces) do mesh.faces[#mesh.faces+1]={f[1]+offset,f[2]+offset,f[3]+offset} end
    for name,ring in pairs(p.ports or {}) do
      local ids={};for j,id in ipairs(ring) do ids[j]=offset+id end;ports[i][name]=ids
    end
  end
  for _,l in ipairs(links or {}) do
    local a,b=l.a,l.b
    assert(a~=b and ports[a] and ports[b],'invalid linked parts')
    local ap,bp=l.ap or 'finish',l.bp or 'start'
    local ar,br=ports[a][ap],ports[b][bp]
    assert(ar and br and #ar==#br and #ar>=4,'incompatible ports')
    assert(not used[a][ap] and not used[b][bp],'port already connected')
    local n=#ar-1;local shift=l.shift or 0
    assert(finite(shift) and shift%1==0,'invalid port shift')
    used[a][ap],used[b][bp]=true,true
    for j=1,n do
      local k=((l.reverse and -(j-1) or j-1)+shift)%n+1
      mesh.seams[#mesh.seams+1]={ar[j],br[k]}
    end
  end
  local out=C.build(mesh,nil,tolerance)
  assert(#out.report.gaps==0 and out.report.maxSnap<=tolerance,'ports or seams do not coincide')
  assert(out.report.nonmanifoldEdges==0 and out.report.orientationErrors==0 and out.report.degenerateFaces==0,'invalid assembled topology')
  out.ports,out.parts=ports,charts;out.connectedPorts=used
  return out
end
return S
