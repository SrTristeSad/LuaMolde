local lm=require('luamolde')
local S=lm.Surface
local function near(a,b) assert(math.abs(a-b)<1e-7,('expected %g got %g'):format(b,a)) end
local function distance(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
local function tube(length)
  return lm.Mesh.build(lm.Pattern.new{segments=24,step=2,sections={{y=0,rx=3,rz=2},{y=length,rx=3,rz=2}}})
end
local radius=20
local first=tube(10)
local bend=tube(radius*math.pi/2)
local curved=S.sweep(bend,function(y) local t=y/radius;return {radius*(1-math.cos(t)),10+radius*math.sin(t),0},{math.sin(t),math.cos(t),0} end)
local last=S.sweep(tube(10),function(y) return {radius+y,10+radius,0},{1,0,0} end,{0,-1,0})
for _,ring in ipairs(curved.rings) do
  for j=1,#ring-1 do
    local a,b=ring[j],ring[j+1]
    near(distance(curved.vertices[a],curved.vertices[b]),distance(bend.vertices[a],bend.vertices[b]))
    near(curved.vertices[a].u,bend.vertices[a].u)
  end
  near(distance(curved.vertices[ring[1]],curved.vertices[ring[#ring]]),0)
end
local links={{a=1,b=2},{a=2,b=3}}
local out=S.assemble({first,curved,last},links)
assert(out.physicalCount==first.physicalCount+bend.physicalCount+last.physicalCount-48)
assert(out.report.boundaryEdges==48 and not out.report.closed)
for _,l in ipairs(links) do
  local a,b=out.ports[l.a].finish,out.ports[l.b].start
  for j=1,#a do assert(out.vertices[a[j]].physical==out.vertices[b[j]].physical);near(distance(out.vertices[a[j]],out.vertices[b[j]]),0) end
end
assert(not pcall(S.assemble,{first,last},{{a=1,b=2}}))
assert(not pcall(S.assemble,{first,curved,last},{{a=1,b=2},{a=1,b=3}}))
assert(not pcall(S.sweep,bend,function() return {0,0,0},{0,0,0} end))
local twisted=S.sweep(bend,function(y) local t=y/radius;return {radius*math.sin(t),0,radius*(1-math.cos(t))},{math.cos(t),0,math.sin(t)} end,{0,1,0})
for _,ring in ipairs(twisted.rings) do near(distance(twisted.vertices[ring[1]],twisted.vertices[ring[7]]),distance(bend.vertices[ring[1]],bend.vertices[ring[7]])) end
print('Surface tests passed: curved sections, two joins, 3D path and invalid inputs')
