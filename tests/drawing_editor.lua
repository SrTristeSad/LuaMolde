local lm=require('luamolde')
local E=lm.DrawingEditor
local sample=require('examples.drawing')
local function near(a,b) assert(math.abs(a-b)<1e-7) end
local s=E.new{calibration=sample.calibration,rows=sample.rows,labels=sample.labels,bones=sample.bones}
assert(s.result.topology.closed and s.revision==0)
local original=s.doc.rows[2].front[1]
E.begin(s)
assert(E.edge(s,'front',2,1,original-5))
assert(E.edge(s,'front',2,1,original-10))
E.finish(s)
assert(#s.undo==1);near(s.doc.rows[2].front[1],original-10)
assert(E.undo(s));near(s.doc.rows[2].front[1],original)
assert(E.redo(s));near(s.doc.rows[2].front[1],original-10)
near(sample.rows[2].front[1],original)
assert(E.landmark(s,'front','elbow',120,100))
near(s.doc.labels.elbow.side[2],100)
local before=s.doc
local ok=E.change(s,function(d) d.rows[2].front[2]=d.rows[2].front[1] end)
assert(not ok and s.doc==before)
assert(E.resize(s,'side',480,480))
near(s.doc.labels.elbow.side[2],200)
local img={}
function img:getDimensions() return 480,480 end
function img:getPixel(x,y) return 1,1,1,(x>=180 and x<300) and 1 or 0 end
assert(E.scan(s,'side',img))
near(s.doc.rows[2].side[1],180);near(s.doc.rows[2].side[2],300)
assert(E.depth(s,.5));near(s.doc.rows[2].side[1],210)
local n=#s.doc.rows
assert(E.addRow(s,2));assert(#s.doc.rows==n+1)
assert(E.removeRow(s,3));assert(#s.doc.rows==n)
assert(not E.removeRow(s,1))
local compiler=loadstring or load
local doc=assert(compiler(E.export(s)))()
local again=E.new(doc)
assert(again.result.topology.closed)
near(again.doc.rows[2].side[1],210)
assert(loadfile('examples/drawing_editor.lua'))
assert(loadfile('main.lua'))
print('Drawing editor tests: transactional edits, undo/redo, calibrated import, alpha scan, rows and data export')
