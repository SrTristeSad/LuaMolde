-- Sample annotation data for a straight arm in front and side views.
local lm=require('luamolde')
local E={}
E.calibration={height=18,front={width=240,height=240,originX=120,top=30,bottom=210},side={width=240,height=240,originX=120,top=30,bottom=210}}
E.rows={
  {front={97,143,210},side={100,140,210}},
  {front={94,146,160},side={98,142,160}},
  {front={102,138,110},side={104,136,110}},
  {front={108,148,70},side={103,137,70}},
  {front={116,141,30},side={106,130,30}}
}
E.labels={shoulder={front={120,210},side={120,210}},elbow={front={120,110},side={120,110}},wrist={front={128.5,30},side={118,30}}}
E.bones={{name='upper',from='shoulder',to='elbow',role='limb'},{name='lower',parent='upper',from='elbow',to='wrist',role='limb',min={0,0,0},max={140,0,0}}}
function E.new()
  local model=lm.Drawing.new(E.calibration)
  local mesh,pattern=lm.Drawing.tube(model,E.rows,{segments=24,step=.5,closed=true})
  local textured=lm.Drawing.uv(model,mesh,'front')
  local binding=lm.Drawing.bind(model,textured,E.labels,E.bones)
  return {model=model,mesh=textured,pattern=pattern,binding=binding}
end
return E
