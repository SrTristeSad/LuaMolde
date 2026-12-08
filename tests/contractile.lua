local lm=require('luamolde')
local C,T,R=lm.Contractile,lm.Tissue,lm.Rig
local function near(a,b,e) assert(math.abs(a-b)<(e or 1e-8),('expected %g got %g'):format(b,a)) end
local rig=R.new{{name='upper',length=5},{name='lower',parent='upper',length=4,min={-140,0,0},max={0,0,0}}}
local mesh=lm.Mesh.build(lm.Pattern.new{segments=12,step=.5,sections={{y=0,rx=1,rz=1},{y=5,rx=1,rz=1}}})
local weights={};for _,v in ipairs(mesh.vertices) do weights[v.physical]={upper=1} end
local binding=R.bind(rig,mesh,weights)
local anatomy=lm.Anatomy.new(binding,{upper='upperArm'})
local specs={}
for _,s in ipairs({{'biceps',-1},{'triceps',1}}) do
  specs[#specs+1]={volume='upper.'..s[1],from={bone='upper',point={0,3,s[2]}},to={bone='lower',point={0,2,s[2]}}}
end
local m=C.new(anatomy,specs);local state=C.state(m)
local rest=R.pose(rig);local scales=C.update(m,state,rest);near(scales['upper.biceps'],1)
local pose=R.pose(rig,{lower={-35,0,0}})
local _,report=C.update(m,state,pose)
assert(report['upper.biceps'].strain<0 and report['upper.triceps'].strain>0)
assert(report['upper.biceps'].radialScale>1 and report['upper.triceps'].radialScale<1)
local shifted=R.pose(rig,{upper={20,30,40},lower={-35,0,0}},{2,3,4})
local q=C.update(m,state,shifted);near(q['upper.biceps'],report['upper.biceps'].axialScale)
local fresh=C.state(m)
local smooth=C.update(m,fresh,pose,1/60)
assert(smooth['upper.biceps']<1 and smooth['upper.biceps']>q['upper.biceps'])
local still=C.update(m,fresh,rest,0);near(still['upper.biceps'],smooth['upper.biceps'])
local tm=T.new(anatomy);local ts=T.state(tm,rest)
local old=T.volumes(tm,ts,rest)
T.update(tm,ts,pose,1/60,{muscleScale=q})
local new=T.volumes(tm,ts,pose)
for i,v in ipairs(new) do
  local a=old[i].radii;local b=v.radii
  near(a[1]*a[2]*a[3],b[1]*b[2]*b[3])
  near(b[2]/a[2],q[v.name] or 1)
end
T.update(tm,ts,rest,1/60);new=T.volumes(tm,ts,rest)
for _,v in ipairs(new) do near(v.muscleScale,1) end
assert(not pcall(T.update,tm,ts,rest,0,{muscleScale={['upper.core']=.8}}))
assert(not pcall(C.new,anatomy,{specs[1],specs[1]}))
local H=require('examples.humanoid');local h=H.new({segments=12})
assert(#h.contractile.items==18 and #h.muscle.muscles==0)
for i=1,30 do
  H.update(h,1/60,0,-1,false)
  for _,v in pairs(h.muscleReport) do
    assert(v.axialScale>=.72-1e-8 and v.axialScale<=1.22+1e-8)
    near(v.radialScale^2*v.axialScale,1)
  end
end
local legacy=H.new({segments=12,detailedAnatomy=false})
assert(#legacy.contractile.items==0 and #legacy.muscle.muscles==4)
print('Contractile tests: opposing muscles, rigid covariance, smoothing, volume and 30 integrated frames')
