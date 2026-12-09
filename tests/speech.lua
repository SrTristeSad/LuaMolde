local lm=require('luamolde')
local S,H=lm.Speech,require('examples.humanoid')
local function near(a,b) assert(math.abs(a-b)<1e-7,('expected %g got %g'):format(b,a)) end
local clip=S.clip({{time=.1,viseme='M'},{time=.3,viseme='A'},{time=.5,viseme='L'},{time=.7,viseme='O'}},1)
near(S.sample(clip,0).jaw,0);near(S.sample(clip,.3).jaw,.9)
near(S.sample(clip,.2).jaw,.45);near(S.sample(clip,.5).tongue,1)
near(S.sample(clip,10).jaw,0)
local p,q=S.player(clip),S.player(clip)
S.update(p,.3);near(p.time,.3);near(q.time,0)
p.paused=true;S.update(p,.1);near(p.time,.3)
near(S.seek(p,.7).pucker,.85)
assert(not pcall(S.clip,{{time=0,viseme='bad'}},1))
assert(not pcall(S.clip,{{time=.2,viseme='A'},{time=.2,viseme='M'}},1))
assert(not pcall(S.clip,{{time=1,viseme='A'}},1))
local h=H.new({oralDetails=true})
assert(h.organs.oralDetails and h.face and h.topology.closed)
H.expression(h,'angry');H.speak(h,clip)
H.speechTime(h,.5)
for i=1,20 do H.update(h,1/60,0,0,false) end
near(h.speech.time,.5);near(h.os.tongue,1)
assert(h.fs.values.jaw>.4 and h.fs.values.scowl>.95)
assert(h.fs.target.jaw==0 and h.fs.target.scowl==1)
local mesh=H.visualMesh(h);local counts={}
for _,v in ipairs(mesh.vertices) do
  if v.organ then counts[v.organ]=(counts[v.organ] or 0)+1 end
  assert(v.x==v.x and v.y==v.y and v.z==v.z)
end
assert(counts.upperTeeth==6*26 and counts.lowerTeeth==6*26 and counts.tongue==26)
for _,f in ipairs(mesh.faces) do for _,id in ipairs(f) do assert(mesh.vertices[id]) end end
H.speechTime(h,1);H.update(h,1/60,0,0,false)
assert(not h.speech and h.os.tongue==0 and h.fs.target.scowl==1)
H.speak(h,clip);H.update(h,.1,0,0,false);near(h.speech.time,.1)
H.stopSpeech(h);assert(not h.speech)
assert(not pcall(H.speak,H.new(),clip))
assert(lm.Topology.inspect(h.skin).closed)
assert(loadfile('main.lua'))
print('Speech tests: timestamp interpolation, independent players, external clock, emotion layering and oral geometry')
