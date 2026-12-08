local O=require('luamolde.origami')
local C=require('luamolde.closure')
local model=O.new{points={{0,0},{1,0},{1,1},{0,1},{2,0},{2,1},{3,0},{3,1},{-1,0},{-1,1},{0,2},{1,2},{0,-1},{1,-1}},panels={
 {vertices={1,2,3,4}},
 {vertices={2,5,6,3},hinge={parent=1,a=3,b=2,angle=90}},
 {vertices={5,7,8,6},hinge={parent=2,a=6,b=5,angle=90}},
 {vertices={9,1,4,10},hinge={parent=1,a=1,b=4,angle=90}},
 {vertices={4,3,12,11},hinge={parent=1,a=4,b=3,angle=90}},
 {vertices={13,14,2,1},hinge={parent=1,a=2,b=1,angle=90}}
}}
local function build(progress)
  local pose=O.pose(model,nil,progress)
  local p=pose.panels
  return C.build(pose,{
    {p[2][3],p[2][6],p[5][3],p[5][12]},
    {p[2][2],p[2][5],p[6][2],p[6][14]},
    {p[4][4],p[4][10],p[5][4],p[5][11]},
    {p[4][1],p[4][9],p[6][1],p[6][13]},
    {p[3][7],p[3][8],p[4][9],p[4][10]},
    {p[3][6],p[3][8],p[5][12],p[5][11]},
    {p[3][5],p[3][7],p[6][14],p[6][13]}
  })
end
return {model=model,build=build}
