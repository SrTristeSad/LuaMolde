-- Inspect connectivity and vertex links using welded physical IDs, not UV copies.
local T={}
local function key(a,b) return math.min(a,b)..':'..math.max(a,b) end
function T.inspect(mesh)
  local parent,edges,links,used={},{},{},{}
  local vertices=0
  for _,v in ipairs(mesh.vertices) do
    local id=v.physical
    assert(type(id)=='number' and id>0 and id%1==0,'invalid physical vertex ID')
    if not parent[id] then parent[id]=id;vertices=vertices+1;links[id]={} end
  end
  local function root(a)
    while parent[a]~=a do parent[a]=parent[parent[a]];a=parent[a] end
    return a
  end
  local function join(a,b) a,b=root(a),root(b);if a~=b then parent[b]=a end end
  local degenerate,edgeCount=0,0
  local function neighbor(v,a,b)
    local l=links[v];l[a]=l[a] or {};l[b]=l[b] or {}
    l[a][#l[a]+1]=b;l[b][#l[b]+1]=a
  end
  for _,f in ipairs(mesh.faces) do
    assert(#f==3,'triangular faces required')
    local a,b,c=assert(mesh.vertices[f[1]]).physical,assert(mesh.vertices[f[2]]).physical,assert(mesh.vertices[f[3]]).physical
    used[a],used[b],used[c]=true,true,true
    join(a,b);join(b,c)
    if a==b or b==c or c==a then degenerate=degenerate+1
    else
      neighbor(a,b,c);neighbor(b,c,a);neighbor(c,a,b)
      for _,p in ipairs({{a,b},{b,c},{c,a}}) do
        local k=key(p[1],p[2]);local e=edges[k]
        if not e then e={count=0,balance=0};edges[k]=e;edgeCount=edgeCount+1 end
        e.count=e.count+1;e.balance=e.balance+(p[1]<p[2] and 1 or -1)
      end
    end
  end
  local components,isolated,boundary,nonmanifold,orientation,badVertices=0,0,0,0,0,0
  for id in pairs(parent) do
    if root(id)==id then components=components+1 end
    if not used[id] then isolated=isolated+1 end
  end
  for _,e in pairs(edges) do
    if e.count==1 then boundary=boundary+1
    elseif e.count~=2 then nonmanifold=nonmanifold+1
    elseif e.balance~=0 then orientation=orientation+1 end
  end
  -- A manifold vertex link is a single cycle (interior) or path (boundary).
  for _,l in pairs(links) do
    local count,ends,valid,first=0,0,true,nil
    for id,adj in pairs(l) do
      count=count+1;first=id
      if #adj==1 then ends=ends+1 elseif #adj~=2 then valid=false end
    end
    if count==0 or (ends~=0 and ends~=2) then valid=false end
    if valid then
      local visited={[first]=true};local stack={first};local reached=0
      while #stack>0 do
        local id=table.remove(stack);reached=reached+1
        for _,nextId in ipairs(l[id]) do
          if not visited[nextId] then visited[nextId]=true;stack[#stack+1]=nextId end
        end
      end
      valid=reached==count
    end
    if not valid then badVertices=badVertices+1 end
  end
  local manifold=vertices>0 and #mesh.faces>0 and isolated==0 and degenerate==0 and nonmanifold==0 and badVertices==0
  return {vertices=vertices,edges=edgeCount,faces=#mesh.faces,euler=vertices-edgeCount+#mesh.faces,
    components=components,isolatedVertices=isolated,boundaryEdges=boundary,nonmanifoldEdges=nonmanifold,
    orientationErrors=orientation,degenerateFaces=degenerate,nonmanifoldVertices=badVertices,
    manifold=manifold,closed=manifold and boundary==0 and orientation==0}
end
return T
