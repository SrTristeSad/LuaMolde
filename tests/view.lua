local V,L=require('luamolde.view'),require('luamolde.loveview')
local function near(a,b) assert(math.abs(a-b)<1e-8) end
local c=V.camera{x=100,y=100,scale=2,center={1,2,3}}
local p=V.project(c,{2,4,6});near(p.x,102);near(p.y,96);near(p.depth,3)
local r=V.project(V.camera{yaw=math.pi/2},{1,0,0});near(r.x,0);near(r.depth,-1)
local mesh={vertices={{x=0,y=0,z=2,u=0,v=0},{x=1,y=0,z=2,u=1,v=0},{x=0,y=1,z=2,u=0,v=1},{x=0,y=0,z=-1},{x=1,y=0,z=-1},{x=0,y=1,z=-1}},faces={{1,2,3},{4,5,6},{1,1,1}}}
local points,faces=V.triangles(mesh,V.camera());assert(#points==6 and #faces==2 and faces[1].index==2 and faces[2].index==1);near(faces[1].light,1)
local created,drawn,lines,updates=0,0,0,0
local g={push=function() end,pop=function() end,setColor=function() end,setLineWidth=function() end,circle=function() end,line=function() lines=lines+1 end,draw=function() drawn=drawn+1 end}
function g.newMesh(data,mode,usage)
  assert(#data==6 and mode=='triangles' and usage=='dynamic');created=created+1
  near(data[4][3],0);near(data[5][3],1)
  return {setVertices=function(_,d) assert(#d==6);updates=updates+1 end,setTexture=function() end}
end
local viewer=L.new(g);assert(L.draw(viewer,mesh,V.camera(),{wire=true})==2)
L.draw(viewer,mesh,V.camera());assert(created==1 and updates==1 and drawn==2 and lines==2)
L.bones(viewer,{bones={{origin={0,0,0},tip={0,1,0}}}},V.camera());assert(lines==3)
L.volumes(viewer,{{kind='muscle',center={0,0,0},radii={1,2,1},matrix={{1,0,0},{0,1,0},{0,0,1}}}},V.camera(),true);assert(lines==18)
assert(not pcall(V.camera,{scale=0}));assert(loadfile('main.lua'))
print('View tests passed: camera, ordering, UV, mock mesh reuse and overlays; demo syntax OK')
