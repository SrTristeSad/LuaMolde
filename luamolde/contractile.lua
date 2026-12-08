-- Pose-driven muscle volume length, independent of skinning and tissue dynamics.
local C={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function num(x,d,lo,hi)
  if x==nil then x=d end
  assert(finite(x) and x>=lo and x<=hi,'invalid contractile parameter');return x
end
local function vec(v)
  assert(type(v)=='table' and finite(v[1]) and finite(v[2]) and finite(v[3]),'invalid attachment point')
  return {v[1],v[2],v[3]}
end
local function clamp(x,lo,hi) return math.max(lo,math.min(hi,x)) end
local function anchor(rig,a)
  assert(type(a)=='table','attachment required')
  return {bone=assert(rig.names[a.bone],'unknown attachment bone'),point=vec(a.point)}
end
local function world(pose,a)
  local b=pose.bones[a.bone];local p={}
  for j=1,3 do local r=b.matrix[j];p[j]=b.origin[j]+r[1]*a.point[1]+r[2]*a.point[2]+r[3]*a.point[3] end
  return p
end
local function length(pose,a,b)
  local p,q=world(pose,a),world(pose,b)
  return math.sqrt((p[1]-q[1])^2+(p[2]-q[2])^2+(p[3]-q[3])^2)
end
function C.new(anatomy,spec)
  assert(type(spec)=='table','contractile specifications required')
  local rig=anatomy.binding.rig;local model={anatomy=anatomy,rig=rig,items={},names={}}
  local volumes={};for _,v in ipairs(anatomy.volumes) do volumes[v.name]=v end
  for i,s in ipairs(spec) do
    local v=assert(volumes[s.volume],'unknown contractile volume')
    assert(v.kind=='muscle' and not model.names[v.name],'duplicate or nonmuscle volume')
    local a,b=anchor(rig,s.from),anchor(rig,s.to)
    assert(a.bone~=b.bone,'attachments must span different bones')
    local rest=length(rig.rest,a,b);assert(finite(rest) and rest>1e-8,'coincident attachments')
    model.items[i]={name=v.name,from=a,to=b,rest=rest,
      minimum=num(s.minimum,.72,.6,1),maximum=num(s.maximum,1.22,1,1.4),
      response=num(s.response,14,0,1000),gain=num(s.gain,1,0,2)}
    model.names[v.name]=i
  end
  return model
end
function C.state(model)
  local s={model=model,scales={}}
  for i in ipairs(model.items) do s.scales[i]=1 end
  return s
end
-- Returns inputs for Tissue.update and a separate diagnostic report.
-- nil dt evaluates immediately; dt=0 preserves the previous scale.
function C.update(model,state,pose,dt)
  assert(state.model==model and pose.rig==model.rig,'incompatible contractile state or pose')
  if dt~=nil then num(dt,nil,0,1e9) end
  local scales,report={},{}
  for i,m in ipairs(model.items) do
    local len=length(pose,m.from,m.to);local ratio=len/m.rest
    local target=clamp(1+(ratio-1)*m.gain,m.minimum,m.maximum)
    local s=target
    if dt~=nil then s=target+(state.scales[i]-target)*math.exp(-m.response*dt) end
    state.scales[i]=s;scales[m.name]=s
    report[m.name]={length=len,restLength=m.rest,strain=ratio-1,target=target,axialScale=s,
      radialScale=1/math.sqrt(s),shortening=math.max(0,1-s),extension=math.max(0,s-1)}
  end
  return scales,report
end
-- Build an approximate attachment pair across a child joint. The offset is
-- in the parent's anatomical frame and transformed into the child's rest frame.
local function across(rig,parent,child,volume,side)
  local pi,ci=rig.names[parent],rig.names[child]
  assert(pi and ci and rig.bones[ci].parent==pi,'expected adjacent bones')
  local p,c=rig.rest.bones[pi],rig.rest.bones[ci]
  local radius=math.max(.05,volume.radii[3]*.8)
  local offset=side*radius;local childOffset={}
  for j=1,3 do
    childOffset[j]=offset*(c.matrix[1][j]*p.matrix[1][3]+c.matrix[2][j]*p.matrix[2][3]+c.matrix[3][j]*p.matrix[3][3])
  end
  childOffset[2]=childOffset[2]+rig.bones[ci].length*.35
  -- Use child origin in the parent frame rather than assuming a tip joint.
  local joint=rig.bones[ci].offset
  return {volume=volume.name,from={bone=parent,point={joint[1],joint[2]-rig.bones[pi].length*.45,joint[3]+offset}},
    to={bone=child,point=childOffset}}
end
-- Named convention of the example humanoid; absent profiles are skipped.
-- Local +Z is the back hint used by AutoRig. Not a medical attachment atlas.
function C.humanoid(anatomy)
  local rig=anatomy.binding.rig;local byName={}
  for _,v in ipairs(anatomy.volumes) do byName[v.name]=v end
  local out={}
  local function add(parent,child,suffix,side)
    local v=byName[parent..'.'..suffix]
    if v and rig.names[parent] and rig.names[child] then
      out[#out+1]=across(rig,parent,child,v,side)
    end
  end
  for _,s in ipairs({'L','R'}) do
    add('arm'..s,'elbow'..s,'biceps',-1)
    add('arm'..s,'elbow'..s,'triceps',1)
    add('elbow'..s,'hand'..s,'flexors',-1)
    add('elbow'..s,'hand'..s,'extensors',1)
    add('hip'..s,'knee'..s,'quadriceps',-1)
    add('hip'..s,'knee'..s,'hamstrings',1)
    add('knee'..s,'foot'..s,'gastrocnemiusL',1)
    add('knee'..s,'foot'..s,'gastrocnemiusR',1)
    add('knee'..s,'foot'..s,'soleus',1)
  end
  return out
end
return C
