-- Parametric dimensions for the example humanoid, independent of rendering.
local P={}
local bounds={scale={.75,1.25},legs={.8,1.2},arms={.8,1.2},torso={.8,1.2},head={.8,1.2},shoulders={.8,1.2},hips={.8,1.2},depth={.8,1.2},limbWidth={.8,1.2}}
function P.new(options)
  options=options or {};assert(type(options)=='table','proportions must be a table')
  for k in pairs(options) do assert(bounds[k],'unknown body proportion: '..tostring(k)) end
  local p={}
  for k,b in pairs(bounds) do
    local v=options[k];if v==nil then v=1 end
    assert(type(v)=='number' and v==v and v>=b[1] and v<=b[2],'invalid body proportion: '..k)
    p[k]=v
  end
  return p
end
function P.landmarks(p)
  local s=p.scale
  local base=10*p.legs
  local function bodyY(y) return base+(y-10)*p.torso end
  local function xyz(x,y,z) return {s*x,s*y,s*z} end
  local m={pelvis=xyz(0,base,0),waist=xyz(0,bodyY(12),0),neck=xyz(0,bodyY(20.5),0),
    crown=xyz(0,bodyY(20.5)+5.5*p.head,0)}
  for _,side in ipairs({'L','R'}) do
    local sign=side=='L' and -1 or 1
    local shoulder=3.1*p.shoulders
    local sy=bodyY(19.7)
    local function arm(x,y) return xyz(sign*(shoulder+(x-3.1)*p.arms),sy+(y-19.7)*p.arms,0) end
    m['shoulder'..side]=arm(3.1,19.7)
    m['elbow'..side]=arm(4.6,14.7)
    m['wrist'..side]=arm(5.8,10.7)
    m['finger'..side]=arm(6.25,9.2)
    local function leg(y,z) return xyz(sign*1.8*p.hips,y*p.legs,z*p.legs) end
    m['hip'..side]=leg(11,0)
    m['knee'..side]=leg(5.5,0)
    m['ankle'..side]=leg(1.3,0)
    m['toe'..side]=leg(.9,-2)
  end
  return m
end
local function mix(a,b,t) return a+(b-a)*t end
-- Profiles retain their longitudinal fractions; only the cross section changes.
function P.profile(p,name,profile)
  local out={}
  for i,row in ipairs(profile) do
    local f,x,z=row[1],row[2],row[3];local rx,rz
    if name=='pelvis' then
      if f<=.15 then rx=p.hips
      elseif f<=.8 then rx=mix(p.hips,p.shoulders,(f-.15)/.65)
      else rx=mix(p.shoulders,p.head,(f-.8)/.2) end
      rz=p.depth
      if f>.8 then rz=mix(p.depth,p.head,(f-.8)/.2) end
    elseif name=='head' then rx,rz=p.head,p.head
    else rx,rz=p.limbWidth,p.limbWidth end
    out[i]={f,x*rx*p.scale,z*rz*p.scale}
  end
  return out
end
return P
