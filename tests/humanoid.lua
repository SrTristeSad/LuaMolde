local H=require('examples.humanoid')
local function near(a,b,e) assert(math.abs(a-b)<(e or 1e-7),('expected %g got %g'):format(b,a)) end
local h=H.new({segments=12})
assert(#h.parts==10 and #h.rig.bones==15 and h.mesh.report.closed)
assert(h.mesh.report.boundaryEdges==0 and #h.anatomy.volumes>0)
assert(h.topology.components==1 and h.topology.euler==2 and h.topology.manifold and h.topology.closed)
local function verify()
  assert(h.skinReport and h.skinReport.after.error<=h.skinReport.before.error+1e-10)
  local points={}
  for i,v in ipairs(h.skin.vertices) do
    local o=h.mesh.vertices[i];near(v.u,o.u);near(v.v,o.v)
    local p=points[v.physical]
    if p then near(v.x,p.x);near(v.y,p.y);near(v.z,p.z) else points[v.physical]=v end
  end
  for i,b in ipairs(h.pose.bones) do
    local d=0;for j=1,3 do d=d+(b.tip[j]-b.origin[j])^2 end;near(math.sqrt(d),h.rig.bones[i].length)
    for j=1,3 do assert(b.angles[j]>=h.rig.bones[i].min[j] and b.angles[j]<=h.rig.bones[i].max[j]) end
  end
end
for i=1,20 do H.update(h,1/60,0,-1,false);verify() end
assert(h.mode=='walk');near(h.position[3],-3.5/3)
for i=1,20 do H.update(h,1/60,1,0,true);verify() end
assert(h.mode=='run');near(h.position[1],7/3)
H.action(h,'jump');local peak=0
for i=1,70 do H.update(h,1/60,0,0,false);verify();peak=math.max(peak,h.pose.bones[1].origin[2]-10) end
assert(peak>1 and h.mode=='idle' and not h.action)
H.action(h,'squat');local low=10
for i=1,130 do H.update(h,1/60,0,0,false);low=math.min(low,h.pose.bones[1].origin[2]);verify() end
assert(low<9 and h.mode=='idle')
assert(#H.volumes(h)==#h.anatomy.volumes)
h.correctSkin=false;H.update(h,1/60,0,0,false);assert(h.skinReport==nil)
assert(not pcall(H.update,h,-1,0,0,false));assert(loadfile('main.lua'))
print('Humanoid tests passed: 10 components, 15 bones, 240 integrated frames')
