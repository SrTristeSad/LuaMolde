-- Bounded coordinate descent for a bone tip in world coordinates.
local R=require('luamolde.rig')
local I={}
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
local function num(x,d,lo,hi)
  if x==nil then x=d end
  assert(finite(x) and x>=lo and x<=hi,'invalid IK parameter');return x
end
local function vec(v)
  assert(type(v)=='table' and finite(v[1]) and finite(v[2]) and finite(v[3]),'invalid IK vector')
  return {v[1],v[2],v[3]}
end
local function sub(a,b) return {a[1]-b[1],a[2]-b[2],a[3]-b[3]} end
local function dot(a,b) return a[1]*b[1]+a[2]*b[2]+a[3]*b[3] end
local function cross(a,b) return {a[2]*b[3]-a[3]*b[2],a[3]*b[1]-a[1]*b[3],a[1]*b[2]-a[2]*b[1]} end
local function apply(m,v) return {dot(m[1],v),dot(m[2],v),dot(m[3],v)} end
local function atan2(y,x)
  if x>0 then return math.atan(y/x) elseif x<0 then return math.atan(y/x)+(y>=0 and math.pi or -math.pi) elseif y~=0 then return y>0 and math.pi/2 or -math.pi/2 end
  return 0
end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local function anglesOf(rig,pose)
  local a={};for i,b in ipairs(rig.bones) do a[b.name]=vec(pose.bones[i].angles) end;return a
end
-- World axes of the three Euler coordinates in Rig's Rz Ry Rx order.
local function axis(rig,pose,i,j)
  local b,p=rig.bones[i],pose.bones[i]
  if j==1 then return apply(p.matrix,{1,0,0}) end
  if j==2 then local x=math.rad(p.angles[1]);return apply(p.matrix,{0,math.cos(x),-math.sin(x)}) end
  local v=apply(b.rest,{0,0,1})
  return b.parent and apply(pose.bones[b.parent].matrix,v) or v
end
function I.solve(rig,tip,target,options)
  options=options or {};target=vec(target)
  local index=assert(rig.names[tip],'unknown IK tip')
  local root=options.root and assert(rig.names[options.root],'unknown IK root') or 1
  local chain={};local i=index
  while i do chain[#chain+1]=i;if i==root then break end;i=rig.bones[i].parent end
  assert(chain[#chain]==root,'IK root must be an ancestor of tip')
  local iterations=num(options.iterations,40,1,200);assert(iterations%1==0,'integer iterations required')
  local tolerance=num(options.tolerance,.001,1e-9,1e9)
  local restarts=num(options.restarts,2,0,4);assert(restarts%1==0,'integer restarts required')
  local translation=vec(options.translation or {0,0,0})
  local initial=R.pose(rig,options.angles,translation)
  local function error2(p) local d=sub(p.bones[index].tip,target);return dot(d,d) end
  local best,bestError=initial,error2(initial);local sweeps,attempts=0,0
  for attempt=0,restarts do
    if bestError<=tolerance^2 then break end
    attempts=attempts+1
    local a=anglesOf(rig,initial)
    if attempt>0 then
      -- Break straight-chain singularities with deterministic interior seeds.
      for k,id in ipairs(chain) do
        local b=rig.bones[id]
        for j=1,3 do
          local sign=(attempt+k+j)%2==0 and 1 or -1
          local fraction=attempt<=2 and (sign>0 and .75 or .25) or (sign>0 and .9 or .1)
          local seed=b.min[j]+fraction*(b.max[j]-b.min[j])
          a[b.name][j]=clamp(seed,b.min[j],b.max[j])
        end
      end
    end
    local p=R.pose(rig,a,translation)
    for _=1,iterations do
      local before=error2(p);sweeps=sweeps+1
      if before<bestError then best,bestError=p,before end
      if before<=tolerance^2 then break end
      for _,id in ipairs(chain) do
        local b=rig.bones[id]
        for j=3,1,-1 do
          local old=a[b.name][j];local low,high=b.min[j],b.max[j]
          if low<high then
            local n=axis(rig,p,id,j)
            local u=sub(p.bones[index].tip,p.bones[id].origin)
            local v=sub(target,p.bones[id].origin)
            local cosine=dot(u,v)-dot(u,n)*dot(v,n)
            local sine=dot(n,cross(u,v))
            if math.abs(cosine)+math.abs(sine)>1e-16 then
              local delta=math.deg(atan2(sine,cosine));local chosen,score=old,cosine
              for turn=-1,1 do
                local candidate=clamp(old+delta+turn*360,low,high)
                local r=math.rad(candidate-old);local s=cosine*math.cos(r)+sine*math.sin(r)
                if s>score+1e-14 then chosen,score=candidate,s end
              end
              if chosen~=old then a[b.name][j]=chosen;p=R.pose(rig,a,translation) end
            end
          end
        end
      end
      local after=error2(p)
      if after<bestError then best,bestError=p,after end
      if after<=tolerance^2 or before-after<=1e-14 then break end
    end
  end
  return best,{reached=bestError<=tolerance^2,error=math.sqrt(bestError),iterations=sweeps,attempts=attempts,angles=anglesOf(rig,best),translation=translation}
end
return I
