local lm=require("luamolde")
local P,M,A=lm.Pattern,lm.Mesh,lm.Assembly
local function near(a,b) assert(math.abs(a-b)<1e-7,("expected %g, got %g"):format(b,a)) end
local function pattern(length,first,last,n)
  return P.new{segments=n or 12,step=10,sections={{y=0,rx=first,rz=first},{y=length,rx=last,rz=last}}}
end
local p=pattern(30,12,8)
local a=M.build(p)
assert(#a.vertices==52 and #a.faces==72 and a.physicalCount==48)
for _,s in ipairs(a.seams) do
  local x,y=a.vertices[s[1]],a.vertices[s[2]]
  near(x.x,y.x);near(x.z,y.z);assert(x.physical==y.physical and x.u~=y.u)
end
local flat=M.position(a,0)
for _,v in ipairs(flat) do near(v.z,0) end
local closed=M.position(a,1)
for i,v in ipairs(closed) do near(v.x,a.vertices[i].x);near(v.z,a.vertices[i].z) end
local b=M.build(pattern(20,8,5))
local chain=A.chain{a,b}
assert(chain.physicalCount==a.physicalCount+b.physicalCount-p.segments)
near(chain.length,50)
for _,s in ipairs(chain.joints[1]) do
  local x,y=chain.vertices[s[1]],chain.vertices[s[2]]
  assert(x.physical==y.physical);near(x.x,y.x);near(x.y,y.y);near(x.z,y.z)
  y.x=y.x+1
end
A.weld(chain.vertices)
for _,s in ipairs(chain.joints[1]) do near(chain.vertices[s[1]].x,chain.vertices[s[2]].x) end
assert(not pcall(A.chain,{a,M.build(pattern(20,9,5))}))
assert(not pcall(A.chain,{a,M.build(pattern(20,8,5,8))}))
assert(not pcall(P.new,{sections={{y=0,rx=1,rz=1},{y=0,rx=1,rz=1}}}))
print("LuaMolde core tests passed")
