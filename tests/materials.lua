local lm=require('luamolde')
local R,A,T,S=lm.Rig,lm.Anatomy,lm.Tissue,lm.Skin
local function near(a,b,e) assert(math.abs(a-b)<(e or 1e-8),('expected %g got %g'):format(b,a)) end
local rig=R.new{{name='body',length=10},{name='child',parent='body',length=2}}
local mesh=lm.Mesh.build(lm.Pattern.new{segments=12,step=1,sections={{y=0,rx=2,rz=2},{y=10,rx=2,rz=2}}})
local weights={};for _,v in ipairs(mesh.vertices) do weights[v.physical]={body=1} end
local binding=R.bind(rig,mesh,weights)
local detailed=A.new(binding,{body='torsoDetailed'},{padding=1.2})
local fat=detailed.volumes[8];assert(fat.kind=='fat' and fat.feature=='fat')
near(fat.radii[1],2*.88*1.2)
assert(A.new(binding,{body='torso'}).volumes[3].kind=='soft')
-- Identical geometry isolates the material response from different radii.
local anatomy={binding=binding,volumes={},byPoint={}}
for _,kind in ipairs({'rigid','muscle','soft','fat'}) do
  anatomy.volumes[#anatomy.volumes+1]={name=kind,kind=kind,bone=1,center={0,5,0},radii={2,2,2}}
end
local model=T.new(anatomy);local state=T.state(model,rig.rest)
local pose=R.pose(rig,nil,{.4,0,0})
T.update(model,state,pose,.05,{compression={fat=1}})
local v=T.volumes(model,state,pose)
near(v[1].center[1],.4)
assert(v[4].center[1]<v[3].center[1] and v[3].center[1]<v[2].center[1])
assert(model.items[4].maxTravel>model.items[3].maxTravel)
assert(v[4].compression>0 and v[4].compression<.3)
near(v[4].radii[1]*v[4].radii[2]*v[4].radii[3],8)
for i=1,240 do T.update(model,state,pose,1/120) end
v=T.volumes(model,state,pose);near(v[4].center[1],.4,1e-5);near(v[4].compression,0,1e-5)
local custom=T.new(anatomy,{materials={fat={travel=0}}})
near(custom.items[4].maxTravel,0)
assert(not pcall(T.update,model,state,pose,0,{muscleScale={fat=.8}}))
-- Regional mobility blends skin weights, including vertices shared by UV seams.
local tiny={vertices={{x=0,y=0,z=0,physical=1,u=0},{x=1,y=0,z=0,physical=2,u=.5},{x=0,y=1,z=0,physical=3,u=.3},{x=0,y=0,z=0,physical=1,u=1}},faces={{1,2,3},{4,3,2}}}
local bind=R.bind(rig,tiny,{[1]={body=1},[2]={body=.25,child=.75},[3]={child=1}})
local mobility=S.mobility(bind,{body=0,child=1})
near(mobility[1],0);near(mobility[2],.75);near(mobility[3],1)
local skin=S.new(tiny)
local src=R.deform(bind,rig.rest);src.vertices[2].x=.3
local q,qr=S.correct(skin,src,{iterations=1,pins={[1]=true,[3]=true}})
local w,wr=S.correct(skin,src,{iterations=1,pins={[1]=true,[3]=true},mobility={[2]=.25}})
assert(w.vertices[2].x>.3 and w.vertices[2].x<q.vertices[2].x)
assert(qr.after.error<=qr.before.error and wr.after.error<=wr.before.error)
local frozen=S.correct(skin,src,{mobility={[1]=0,[2]=0,[3]=0}})
near(frozen.vertices[2].x,.3);near(frozen.vertices[4].u,1)
assert(not pcall(S.mobility,bind,{unknown=1}))
assert(not pcall(S.correct,skin,src,{mobility={[2]=2}}))
local H=require('examples.humanoid')
local h=H.new({segments=12,skinMobility={head=.2},tissue={materials={fat={frequency=3}}}})
local count=0
for _,m in ipairs(h.tissue.items) do if m.volume.kind=='fat' then count=count+1;near(m.omega,6*math.pi) end end
assert(count==10 and #h.anatomy.volumes==55 and #h.contractile.items==18)
for i=1,20 do H.update(h,1/60,0,-1,false);assert(h.skinReport.after.error<=h.skinReport.before.error+1e-10) end
print('Materials tests: independent fat dynamics, compression volume, regional mobility and integration')
