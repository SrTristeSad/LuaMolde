-- Units are chosen by the caller; all dimensions must use the same unit.
local P = {}
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
local function positive(n) return finite(n) and n>0 end
function P.new(spec)
  assert(type(spec)=="table","expected pattern table")
  local n=spec.segments or 32
  assert(finite(n) and n%1==0 and n>=3 and n<=256,"segments must be integer 3..256")
  local step=spec.step or 5
  assert(positive(step),"step must be positive")
  assert(type(spec.sections)=="table" and #spec.sections>=2,"at least two sections required")
  local sections={}
  for i,s in ipairs(spec.sections) do
    assert(finite(s.y) and positive(s.rx) and positive(s.rz),"invalid section")
    assert((i==1 and s.y==0) or (i>1 and s.y>sections[i-1].y),"section heights must increase from zero")
    sections[i]={y=s.y,rx=s.rx,rz=s.rz}
  end
  local length=sections[#sections].y
  assert(length/step+#sections<=4096,"too many rows")
  return {name=spec.name or "pattern",segments=n,step=step,sections=sections,length=length}
end
function P.section(p,y)
  assert(finite(y) and y>=0 and y<=p.length,"section outside pattern")
  for i=2,#p.sections do
    local a,b=p.sections[i-1],p.sections[i]
    if y<=b.y then
      local t=(y-a.y)/(b.y-a.y)
      return a.rx+(b.rx-a.rx)*t,a.rz+(b.rz-a.rz)*t
    end
  end
end
function P.rows(p)
  local rows={0}
  for i=2,#p.sections do
    local a,b=p.sections[i-1].y,p.sections[i].y
    local k=math.ceil((b-a)/p.step)
    for j=1,k do rows[#rows+1]=a+(b-a)*j/k end
  end
  return rows
end
-- Polyline length of the actual cross-section, matching mesh discretization.
function P.outline(p,y)
  local a,b=P.section(p,y)
  local x,z=0,-b
  local lengths={0}
  for j=1,p.segments do
    local t=2*math.pi*j/p.segments
    local nx,nz=a*math.sin(t),-b*math.cos(t)
    lengths[j+1]=lengths[j]+math.sqrt((nx-x)^2+(nz-z)^2)
    x,z=nx,nz
  end
  return lengths
end
return P
