local R=require('luamolde.rig')
local C=require('luamolde.collision')
local function near(a,b,e) assert(math.abs(a-b)<(e or 1e-8),('expected %g got %g'):format(b,a)) end
local eye={{1,0,0},{0,1,0},{0,0,1}}
local function box(x,y,z,r,m) return {center={x,y,z},radii=r or {1,1,1},matrix=m or eye} end
assert(not C.overlap(box(0,0,0),box(2,0,0)))
local hit,depth,n=C.overlap(box(0,0,0),box(1.5,0,0));assert(hit);near(depth,.5);near(n[1],1)
local c=math.sqrt(.5);local rot={{c,-c,0},{c,c,0},{0,0,1}}
assert(C.overlap(box(0,0,0),box(2.1,0,0,{1,1,1},rot)))
assert(not C.overlap(box(0,0,0),box(2.5,0,0,{1,1,1},rot)))
-- Two sibling bones: swing the moving one through the stationary volume.
local rig=R.new{{name='root',length=1},{name='fixed',parent='root',offset={0,0,0},length=4},{name='moving',parent='root',offset={0,0,0},length=4,min={0,0,-180},max={0,0,180}}}
local anatomy={binding={rig=rig},volumes={
 {name='fixed.core',bone=2,kind='rigid',center={0,3,0},radii={.5,.5,.5}},
 {name='moving.core',bone=3,kind='rigid',center={0,3,0},radii={.5,.5,.5}},
 {name='moving.inner',bone=3,kind='muscle',center={0,3,0},radii={.2,.2,.2}}}}
local model=C.new(anatomy);assert(#model.pairs==2)
local start={angles={moving={0,0,-90}}};local finish={angles={moving={0,0,90}}}
assert(C.check(model,R.pose(rig,start.angles)).clear)
assert(C.check(model,R.pose(rig,finish.angles)).clear)
local pose,report=C.guard(model,start,finish,{steps=64})
assert(report.blocked and report.fraction>0 and report.fraction<.5 and #report.hits>0)
assert(C.check(model,pose).clear)
local _,initial=C.guard(model,{angles={}},finish);assert(initial.initialOverlap and initial.fraction==0)
local _,free=C.guard(model,start,{angles={moving={0,0,-120}}});assert(not free.blocked and free.fraction==1)
local ignored=C.new(anatomy,{ignore={{'fixed.core','moving.core'},{'fixed.core','moving.inner'}}});assert(#ignored.pairs==0)
assert(C.check(ignored,R.pose(rig)).clear)
assert(not pcall(C.new,anatomy,{ignore={{'unknown','fixed.core'}}}))
assert(not pcall(C.guard,model,start,finish,{steps=0}))
print('Collision tests passed: SAT, sibling filters, blocked path, initial overlap and free path')
