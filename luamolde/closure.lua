-- Weld only explicitly identified coincident vertices; keep UV copies intact.
local C={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function key(a,b) return math.min(a,b)..':'..math.max(a,b) end
local function distance(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
function C.build(mesh,stitches,tolerance)
  tolerance=tolerance or 1e-6
  assert(finite(tolerance) and tolerance>0,'invalid tolerance')
  assert(type(mesh.vertices)=='table' and type(mesh.faces)=='table' and #mesh.faces>0,'invalid mesh')
  local parent,vertices={},{}
  for i,v in ipairs(mesh.vertices) do
    assert(finite(v.x) and finite(v.y) and finite(v.z),'invalid vertex')
    parent[i]=i;local copy={};for k,x in pairs(v) do copy[k]=x end;vertices[i]=copy
  end
  local function root(i)
    assert(parent[i],'invalid vertex index')
    while parent[i]~=i do parent[i]=parent[parent[i]];i=parent[i] end
    return i
  end
  local function join(a,b)
    a,b=root(a),root(b);if a~=b then parent[math.max(a,b)]=math.min(a,b) end
  end
  local gaps,maxGap={},0
  local function weld(a,b)
    assert(vertices[a] and vertices[b] and a~=b,'invalid stitch')
    local d=distance(vertices[a],vertices[b]);maxGap=math.max(maxGap,d)
    if d<=tolerance then join(a,b) else gaps[#gaps+1]={a=a,b=b,distance=d} end
  end
  for _,s in ipairs(mesh.seams or {}) do weld(s[1],s[2]) end
  local function edges()
    local result,degenerate={},0
    for _,f in ipairs(mesh.faces) do
      assert(#f==3,'triangular faces required')
      local a,b,c=root(f[1]),root(f[2]),root(f[3])
      if a==b or b==c or a==c then degenerate=degenerate+1 end
      for _,p in ipairs({{a,b},{b,c},{c,a}}) do
        local k=key(p[1],p[2]);local e=result[k] or {count=0,balance=0}
        e.count=e.count+1;e.balance=e.balance+(p[1]<p[2] and 1 or -1);result[k]=e
      end
    end
    return result,degenerate
  end
  local boundary=edges();local used,initial={},{}
  for i=1,#vertices do initial[i]=root(i) end
  for _,s in ipairs(stitches or {}) do
    local a,b,c,d=s[1],s[2],s[3],s[4]
    local k,l=key(assert(initial[a]),assert(initial[b])),key(assert(initial[c]),assert(initial[d]))
    assert(k~=l and boundary[k] and boundary[k].count==1 and boundary[l] and boundary[l].count==1,'stitch must join two free edges')
    assert(not used[k] and not used[l],'edge already stitched');used[k]=true;used[l]=true
    local da,db=distance(vertices[a],vertices[c]),distance(vertices[b],vertices[d])
    maxGap=math.max(maxGap,da,db)
    if da<=tolerance and db<=tolerance then join(a,c);join(b,d)
    else gaps[#gaps+1]={a=a,b=c,distance=da};gaps[#gaps+1]={a=b,b=d,distance=db} end
  end
  local e,degenerate=edges();local open,nonmanifold,orientation=0,0,0
  for _,v in pairs(e) do
    if v.count==1 then open=open+1 elseif v.count~=2 then nonmanifold=nonmanifold+1 elseif v.balance~=0 then orientation=orientation+1 end
  end
  local ids,physical={},{}
  local drift=0
  for i,v in ipairs(vertices) do
    local r=root(i)
    if not ids[r] then ids[r]=#physical+1;physical[#physical+1]={x=vertices[r].x,y=vertices[r].y,z=vertices[r].z} end
    v.physical=ids[r];local p=physical[v.physical];drift=math.max(drift,distance(v,p));v.x,v.y,v.z=p.x,p.y,p.z
  end
  local report={closed=#gaps==0 and open==0 and nonmanifold==0 and orientation==0 and degenerate==0 and drift<=tolerance,
    gaps=gaps,maxGap=maxGap,maxSnap=drift,boundaryEdges=open,nonmanifoldEdges=nonmanifold,orientationErrors=orientation,degenerateFaces=degenerate,physicalCount=#physical}
  return {vertices=vertices,faces=mesh.faces,physical=physical,physicalCount=#physical,report=report}
end
return C
