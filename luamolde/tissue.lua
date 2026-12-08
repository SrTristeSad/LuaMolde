-- Bounded, bone-attached ellipsoid dynamics. Coordinates use mold units.
local Anatomy=require('luamolde.anatomy')
local T={}
local defaults={rigid={density=1.8,frequency=16,damping=1,travel=0,compression=0},cartilage={density=1.1,frequency=12,damping=1,travel=.03,compression=.04},muscle={density=1.06,frequency=8,damping=.9,travel=.12,compression=.12},soft={density=.95,frequency=4,damping=.8,travel=.20,compression=.20},fat={density=.9,frequency=2.5,damping=.75,travel=.35,compression=.30}}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function num(x,default,lo,hi)
  if x==nil then x=default end
  assert(finite(x) and x>=lo and x<=hi,'invalid tissue parameter');return x
end
local function vec(v)
  assert(type(v)=='table' and finite(v[1]) and finite(v[2]) and finite(v[3]),'invalid tissue vector')
  return {v[1],v[2],v[3]}
end
local function copy(v) local r={};for k,x in pairs(v) do r[k]=x end;return r end
local function localOffset(b,p)
  local q={};for j=1,3 do q[j]=b.matrix[1][j]*p[1]+b.matrix[2][j]*p[2]+b.matrix[3][j]*p[3] end;return q
end
function T.new(anatomy,options)
  options=options or {};local materials=options.materials or {}
  local model={anatomy=anatomy,items={},names={},gravity=vec(options.gravity or {0,0,0})}
  for kind in pairs(materials) do assert(defaults[kind],'unknown tissue material') end
  for i,v in ipairs(anatomy.volumes) do
    local d=assert(defaults[v.kind],'unknown anatomy material');local o=materials[v.kind] or {}
    local density=num(o.density,d.density,1e-6,1e6)
    local frequency=num(o.frequency,d.frequency,.1,30)
    local mass=density*(4*math.pi/3)*v.radii[1]*v.radii[2]*v.radii[3]
    assert(finite(mass) and mass>0,'invalid tissue mass')
    local travel=num(o.travel,d.travel,0,.5)
    local compression=num(o.compression,d.compression,0,.5)
    if v.kind=='rigid' then travel,compression=0,0 end
    model.items[i]={volume=v,mass=mass,omega=2*math.pi*frequency,damping=num(o.damping,d.damping,.1,3),
      maxTravel=travel*math.min(v.radii[1],v.radii[2],v.radii[3]),maxCompression=compression}
    model.names[v.name]=i
  end
  return model
end
function T.state(model,pose)
  local volumes=Anatomy.volumes(model.anatomy,pose)
  local s={model=model,items={}}
  for i,v in ipairs(volumes) do s.items[i]={center=vec(v.center),target=vec(v.center),velocity={0,0,0},compression=0,muscleScale=1} end
  return s
end
-- Implicit spring integration; interpolate moving anchors within each update.
-- dt is seconds, forces are mass*mold-unit/s^2, compression input is 0..1.
function T.update(model,state,pose,dt,inputs)
  assert(state.model==model,'incompatible tissue state')
  dt=num(dt,nil,0,.25);inputs=inputs or {}
  local forces,loads=inputs.forces or {},inputs.compression or {}
  local scales=inputs.muscleScale or {}
  for name,f in pairs(forces) do assert(model.names[name],'unknown tissue force');vec(f) end
  for name,v in pairs(loads) do assert(model.names[name],'unknown tissue compression');num(v,nil,0,1) end
  for name,v in pairs(scales) do
    local i=assert(model.names[name],'unknown muscle volume')
    assert(model.items[i].volume.kind=='muscle','scale requires muscle volume');num(v,nil,.6,1.4)
  end
  local targets=Anatomy.volumes(model.anatomy,pose)
  local steps=math.max(1,math.ceil(dt*240));local h=dt/steps
  for i,m in ipairs(model.items) do
    local s=state.items[i];local target=targets[i].center
    local force=forces[m.volume.name] or {0,0,0}
    local k=m.omega^2;local c=2*m.damping*m.omega
    for step=1,steps do
      local anchor,offset={},{};local d2=0
      for j=1,3 do
        anchor[j]=s.target[j]+(target[j]-s.target[j])*step/steps
        if m.maxTravel==0 then s.center[j]=anchor[j];s.velocity[j]=0
        else
          local a=model.gravity[j]+force[j]/m.mass
          s.velocity[j]=(s.velocity[j]+h*(a+k*(anchor[j]-s.center[j])))/(1+h*c+h*h*k)
          s.center[j]=s.center[j]+h*s.velocity[j]
        end
        offset[j]=s.center[j]-anchor[j];d2=d2+offset[j]^2
      end
      local d=math.sqrt(d2)
      if d>m.maxTravel and d>0 then
        local radial=0;for j=1,3 do radial=radial+s.velocity[j]*offset[j]/d end
        for j=1,3 do
          s.center[j]=anchor[j]+offset[j]*m.maxTravel/d
          if radial>0 then s.velocity[j]=s.velocity[j]-radial*offset[j]/d end
        end
      end
    end
    s.target=vec(target)
    local load=(loads[m.volume.name] or 0)*m.maxCompression
    s.compression=load+(s.compression-load)*math.exp(-m.omega*dt)
    s.muscleScale=scales[m.volume.name] or 1
  end
  return state
end
-- Compress along local Y and expand X/Z to preserve ellipsoid volume.
local function radii(m,s)
  local a=(1-s.compression)*(s.muscleScale or 1);local b=1/math.sqrt(a);local r=m.volume.radii
  return {r[1]*b,r[2]*a,r[3]*b}
end
function T.volumes(model,state,pose)
  assert(state.model==model,'incompatible tissue state')
  local targets=Anatomy.volumes(model.anatomy,pose)
  for i,m in ipairs(model.items) do
    local s=state.items[i];local v=targets[i]
    v.center=vec(s.center);v.radii=radii(m,s);v.mass=m.mass;v.compression=s.compression;v.muscleScale=s.muscleScale
  end
  return targets
end
function T.deform(model,state,pose,source,iterations)
  assert(state.model==model,'incompatible tissue state')
  assert(pose.rig==model.anatomy.binding.rig,'incompatible pose')
  local proxy={binding=model.anatomy.binding,volumes={},byPoint={}};local map={}
  for i,m in ipairs(model.items) do
    local v=copy(m.volume);local s=state.items[i];local bone=pose.bones[v.bone]
    local q=localOffset(bone,{s.center[1]-bone.origin[1],s.center[2]-bone.origin[2],s.center[3]-bone.origin[3]})
    v.center=q;v.radii=radii(m,s);proxy.volumes[i]=v;map[m.volume]=v
  end
  for id,list in pairs(model.anatomy.byPoint) do
    local out={};for i,v in ipairs(list) do out[i]=map[v] end;proxy.byPoint[id]=out
  end
  return Anatomy.deform(proxy,pose,source,iterations)
end
return T
