local S=require('luamolde.skin')
local function near(a,b) assert(math.abs(a-b)<1e-8) end
local rest={vertices={{x=0,y=0,z=0,physical=1,u=0},{x=1,y=0,z=0,physical=2,u=.5},{x=0,y=1,z=0,physical=3,u=.2},{x=0,y=0,z=0,physical=1,u=1}},faces={{1,2,3},{4,3,2}}}
local m=S.new(rest);assert(#m.ids==3 and #m.edges==3)
local src={vertices={{x=0,y=0,z=0,physical=1,u=0},{x=.3,y=0,z=0,physical=2,u=.5},{x=0,y=1,z=0,physical=3,u=.2},{x=0,y=0,z=0,physical=1,u=1}},faces=rest.faces}
local out,r=S.correct(m,src,{pins={[1]=true,[3]=true},maxOffset=.8,iterations=12})
assert(r.after.error<r.before.error and out.vertices[2].x>.3)
near(out.vertices[1].x,0);near(out.vertices[3].y,1);near(out.vertices[4].x,0);near(out.vertices[4].u,1);near(src.vertices[2].x,.3)
local unchanged,zero=S.correct(m,rest);near(zero.after.error,0);near(unchanged.vertices[2].x,1)
local limited=S.correct(m,src,{maxOffset=0});near(limited.vertices[2].x,.3)
local stretched={vertices={{x=0,y=0,z=0,physical=1,u=0},{x=3,y=0,z=0,physical=2,u=.5},{x=0,y=1,z=0,physical=3,u=.2},{x=0,y=0,z=0,physical=1,u=1}},faces=rest.faces}
local q,s=S.correct(m,stretched,{pins={[1]=true,[3]=true},maxOffset=.25})
assert(s.after.error<s.before.error and q.vertices[2].x<3)
local dx,dy,dz=q.vertices[2].x-3,q.vertices[2].y,q.vertices[2].z
assert(math.sqrt(dx*dx+dy*dy+dz*dz)<=.25*m.sizes[2]+1e-8)
assert(not pcall(S.correct,m,src,{iterations=1.5}))
print('Skin tests passed: compression, stretching, pinned vertices, offset bound and UV copies')
