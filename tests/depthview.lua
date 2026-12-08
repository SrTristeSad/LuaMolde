local V,D=require('luamolde.view'),require('luamolde.depthview')
local function near(a,b) assert(math.abs(a-b)<1e-8,('expected %g got %g'):format(b,a)) end
local c=D.camera(V.camera{x=400,y=300,scale=100},800,600,10,1,100)
local a=D.project(c,{1,1,0});near(a.x,500);near(a.y,200)
local b=D.project(c,{1,1,5});near(b.x,600);near(b.y,100)
local n=D.clip(c,{0,0,9});near(n[3]/n[4],-1)
local f=D.clip(c,{0,0,-90});near(f[3]/f[4],1)
assert(not D.project(c,{0,0,10}));assert(not D.project(c,{0,0,-91}))
local mesh={vertices={{x=0,y=0,z=0,u=.1,v=.2},{x=1,y=0,z=0,u=.3,v=.4},{x=0,y=1,z=9.5,u=.5,v=.6}},faces={{1,2,3}}}
local data=D.data(mesh,c);assert(#data==3 and #data[1]==10);near(data[1][5],.1);near(data[3][4],.5)
local created,drawn,updated=0,0,0
local g={newShader=function(s) assert(s:find('return vertex_position',1,true));return {} end,push=function() end,pop=function() end,setColor=function() end,setShader=function() end,setDepthMode=function(m,w) assert(m=='less' and w) end,setMeshCullMode=function() end,draw=function() drawn=drawn+1 end}
function g.newMesh(format,vertices,mode,usage)
 assert(format[1][3]==4 and #vertices==3 and mode=='triangles' and usage=='dynamic');created=created+1
 return {setTexture=function() end,setVertices=function(_,v) assert(#v==3);updated=updated+1 end}
end
local r=D.new(g);D.draw(r,mesh,c);D.draw(r,mesh,c);assert(created==1 and drawn==2 and updated==1)
assert(not pcall(D.camera,c.base,800,600,1,2,10));assert(loadfile('main.lua'))
print('DepthView tests passed: perspective, clip depth, near plane, UV and mock depth drawing')
