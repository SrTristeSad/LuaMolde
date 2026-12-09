local lm=require('luamolde')
local C=lm.Character
local doc=require('examples.character').document()
local s=C.new(doc);local r=s.result
assert(#r.parts==10 and #r.junctions==9 and #r.rig.bones==15)
assert(r.topology.closed and r.topology.components==1 and r.topology.euler==2)
local edited=C.partDocument(s,'armL');assert(edited.bones[1].parent==nil and edited.bones[2].parent=='armL')
local before=s.result
edited.rows[2].front[1]=edited.rows[2].front[1]-.5
assert(C.replace(s,'armL',edited));assert(s.revision==1 and s.result~=before)
assert(s.doc.parts[s.result.names.armL].bones[1].parent=='torso')
assert(doc.parts[r.names.armL].rows[2].front[1]~=edited.rows[2].front[1])
local prev=s.result;edited.rows[2].front[2]=edited.rows[2].front[1]
assert(not C.replace(s,'armL',edited));assert(s.result==prev and s.revision==1)
local pose=lm.Rig.pose(s.result.rig,{elbowL={-60,0,0},kneeR={45,0,0}})
local mesh=lm.Rig.deform(s.result.binding,pose)
local seen={}
for _,v in ipairs(mesh.vertices) do
  local p=seen[v.physical]
  if p then assert(math.abs(p.x-v.x)+math.abs(p.y-v.y)+math.abs(p.z-v.z)<1e-8) else seen[v.physical]=v end
end
assert(lm.Topology.inspect(mesh).closed)
local compiler=loadstring or load
local again=C.new(assert(compiler(C.export(s)))());assert(again.result.topology.closed)
local bad=require('examples.character').document();table.remove(bad.links)
assert(not pcall(C.new,bad))
assert(loadfile('examples/character_editor.lua'));assert(loadfile('main.lua'))
print('Character tests: ten annotated pieces, nine bridges, 15 bones, transactional replacement and welded animation')
