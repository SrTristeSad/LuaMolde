-- Demonstration annotations, in two full-body calibrated drawings.
-- Every piece has its own front/side interval data and explicit connections.
local C={}
function C.document()
  local d={calibration={height=26,front={width=300,height=300,originX=150,top=20,bottom=280},side={width=300,height=300,originX=150,top=20,bottom=280}},parts={},links={}}
  local function label(x,y,z) return {front={150+x*10,280-y*10},side={150+z*10,280-y*10}} end
  local function add(name,profile,marks,bones,capStart,capFinish,holes)
    local p={name=name,segments=16,step=.5,rows={},labels={},bones=bones,capStart=capStart,capFinish=capFinish,holes=holes}
    for _,r in ipairs(profile) do
      local y,x,z,rx,rz=r[1],r[2],r[3],r[4],r[5]
      p.rows[#p.rows+1]={front={150+(x-rx)*10,150+(x+rx)*10,280-y*10},side={150+(z-rz)*10,150+(z+rz)*10,280-y*10}}
    end
    for n,m in pairs(marks) do p.labels[n]=label(m[1],m[2],m[3]) end
    d.parts[#d.parts+1]=p
  end
  local function link(a,ap,b,bp) d.links[#d.links+1]={a=a,ap=ap,b=b,bp=bp,rows=3} end
  local holes={}
  for _,side in ipairs({'L','R'}) do
    local c=side=='R' and 5 or 13
    holes[#holes+1]={name='shoulder'..side,row1=14,row2=18,col1=c-2,col2=c+2}
    holes[#holes+1]={name='hip'..side,row1=2,row2=6,col1=c-2,col2=c+2}
  end
  add('torso',{{10,0,0,2.6,1.5},{12,0,0,2.8,1.7},{16,0,0,2.4,1.5},{20,0,0,2.8,1.5}},
    {pelvis={0,10,0},waist={0,12,0},neck={0,20,0}},
    {{name='pelvis',from='pelvis',to='waist'},{name='torso',parent='pelvis',from='waist',to='neck',role='torso'}},true,false,holes)
  add('head',{{20.4,0,0,.8,.8},{21.5,0,0,1.65,1.4},{23.5,0,0,2,1.7},{25.5,0,0,.3,.3}},
    {headBase={0,20.4,0},crown={0,25.5,0}},{{name='head',parent='torso',from='headBase',to='crown',role='head'}},false,true)
  link('torso','finish','head','start')
  for _,s in ipairs({'L','R'}) do
    local sign=s=='L' and -1 or 1
    local x=4.2*sign;local legX=2.0*sign
    local arm,elbow,hand='arm'..s,'elbow'..s,'hand'..s
    local hip,knee,foot='hip'..s,'knee'..s,'foot'..s
    local shoulder,wrist='shoulder'..s,'wrist'..s
    local ankle='ankle'..s
    add(arm,{{11.2,x,0,.55,.55},{14.4,x,0,.8,.8},{18.5,x,0,1.05,.95}},
      {[shoulder]={x,18.5,0},[elbow]={x,14.4,0},[wrist]={x,11.2,0}},
      {{name=arm,parent='torso',from=shoulder,to=elbow,role='limb'},{name=elbow,parent=arm,from=elbow,to=wrist,role='limb',min={-130,0,0},max={0,0,0}}},false,false)
    link('torso','shoulder'..s,arm,'finish')
    add(hand,{{9.5,x,0,.3,.32},{10.3,x,0,.6,.45},{10.9,x,0,.48,.45}},
      {[hand..'base']={x,10.9,0},[hand..'tip']={x,9.5,0}},
      {{name=hand,parent=elbow,from=hand..'base',to=hand..'tip'}},true,false)
    link(arm,'start',hand,'finish')
    add(hip,{{2,legX,0,.65,.65},{6,legX,0,.95,.9},{10.2,legX,0,1.15,1.1}},
      {[hip..'base']={legX,10.2,0},[knee]={legX,6,0},[ankle]={legX,2,0}},
      {{name=hip,parent='pelvis',from=hip..'base',to=knee,role='limb'},{name=knee,parent=hip,from=knee,to=ankle,role='limb',min={0,0,0},max={135,0,0}}},false,false)
    link('torso','hip'..s,hip,'finish')
    add(foot,{{.5,legX,-.6,.65,.95},{1.2,legX,-.4,.7,.8},{1.7,legX,0,.6,.6}},
      {[foot..'base']={legX,1.7,0},[foot..'tip']={legX,.5,-.6}},
      {{name=foot,parent=knee,from=foot..'base',to=foot..'tip'}},true,false)
    link(hip,'start',foot,'finish')
  end
  return d
end
return C
