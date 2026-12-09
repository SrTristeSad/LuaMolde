-- Pure Lua annotation editor. A failed edit never replaces a valid model.
local D=require('luamolde.drawing')
local T=require('luamolde.topology')
local E={}
local function clone(t)
  if type(t)~='table' then return t end
  local r={};for k,v in pairs(t) do r[k]=clone(v) end;return r
end
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
local function validView(v) assert(v=='front' or v=='side','invalid view') end
local function build(doc)
  local model=D.new(doc.calibration)
  local mesh,pattern=D.tube(model,doc.rows,{segments=doc.segments or 24,closed=true})
  mesh=D.uv(model,mesh,'front')
  local binding=D.bind(model,mesh,doc.labels,doc.bones)
  local topo=T.inspect(mesh);assert(topo.closed and topo.components==1 and topo.manifold,'invalid reconstructed surface')
  return {model=model,mesh=mesh,pattern=pattern,binding=binding,topology=topo}
end
function E.new(doc)
  local data=clone(doc)
  return {doc=data,result=build(data),undo={},redo={},revision=0}
end
local function push(stack,doc)
  stack[#stack+1]=doc;if #stack>40 then table.remove(stack,1) end
end
-- A drag can be coalesced into one history entry with begin/finish.
function E.begin(s) assert(not s.gesture,'gesture already active');s.gesture=s.doc end
function E.finish(s)
  if not s.gesture then return end
  if s.doc~=s.gesture then push(s.undo,s.gesture);s.redo={} end
  s.gesture=nil
end
function E.change(s,fn)
  local doc=clone(s.doc)
  local ok,result=pcall(function() fn(doc);return build(doc) end)
  if not ok then return false,tostring(result) end
  if not s.gesture then push(s.undo,s.doc);s.redo={} end
  s.doc,s.result=doc,result;s.revision=s.revision+1;return true
end
function E.undo(s)
  E.finish(s);if #s.undo==0 then return false end
  local doc=table.remove(s.undo);local result=build(doc)
  push(s.redo,s.doc);s.doc,s.result=doc,result;s.revision=s.revision+1;return true
end
function E.redo(s)
  E.finish(s);if #s.redo==0 then return false end
  local doc=table.remove(s.redo);local result=build(doc)
  push(s.undo,s.doc);s.doc,s.result=doc,result;s.revision=s.revision+1;return true
end
function E.edge(s,view,row,edge,x)
  validView(view);assert(edge==1 or edge==2,'invalid edge');assert(finite(x),'invalid x')
  return E.change(s,function(d)
    local r=assert(d.rows[row],'unknown contour row')[view];local w=d.calibration[view].width
    if edge==1 then r[1]=clamp(x,0,r[2]-math.min(1,r[2]))
    else r[2]=clamp(x,r[1]+math.min(1,w-r[1]),w) end
  end)
end
function E.landmark(s,view,name,x,y)
  validView(view);assert(finite(x) and finite(y),'invalid landmark position')
  return E.change(s,function(d)
    local p=assert(d.labels[name],'unknown landmark')
    local v=d.calibration[view];local other=view=='front' and 'side' or 'front';local o=d.calibration[other]
    y=clamp(y,v.top,v.bottom);p[view]={clamp(x,0,v.width),y}
    p[other][2]=o.top+(y-v.top)/(v.bottom-v.top)*(o.bottom-o.top)
  end)
end
-- Recalibrate an imported image by preserving normalized annotation positions.
function E.resize(s,view,width,height)
  validView(view)
  assert(finite(width) and finite(height) and width>=2 and height>=2 and width<=8192 and height<=8192,'unsupported image dimensions')
  return E.change(s,function(d)
    local v=d.calibration[view];local sx,sy=width/v.width,height/v.height
    for _,r in ipairs(d.rows) do local q=r[view];q[1],q[2],q[3]=q[1]*sx,q[2]*sx,q[3]*sy end
    for _,p in pairs(d.labels) do local q=p[view];q[1],q[2]=q[1]*sx,q[2]*sy end
    v.originX,v.top,v.bottom,v.width,v.height=v.originX*sx,v.top*sy,v.bottom*sy,width,height
  end)
end
-- Sample every existing row at the nearest pixel. Keep calibrated Y so the
-- opposite view stays aligned even when image resolutions differ.
function E.scan(s,view,image,threshold)
  validView(view)
  return E.change(s,function(d)
    local w,h=image:getDimensions();local v=d.calibration[view]
    assert(w==v.width and h==v.height,'image calibration mismatch')
    for _,r in ipairs(d.rows) do
      local q=r[view];local a=D.scan(image,clamp(math.floor(q[3]),0,h-1),threshold)
      q[1],q[2]=a[1],a[2]
    end
  end)
end
function E.depth(s,factor)
  assert(finite(factor) and factor>0,'invalid depth factor')
  return E.change(s,function(d)
    local v=d.calibration.side
    for _,r in ipairs(d.rows) do
      local q=r.side;local c=(q[1]+q[2])*.5;local radius=(q[2]-q[1])*.5*factor
      q[1],q[2]=clamp(c-radius,0,v.width),clamp(c+radius,0,v.width)
    end
  end)
end
function E.addRow(s,index)
  return E.change(s,function(d)
    assert(type(index)=='number' and index%1==0 and index>=1 and index<#d.rows,'invalid row insertion')
    assert(#d.rows<64,'row limit reached')
    local a,b=d.rows[index],d.rows[index+1];local r={}
    for _,v in ipairs({'front','side'}) do r[v]={};for j=1,3 do r[v][j]=(a[v][j]+b[v][j])*.5 end end
    table.insert(d.rows,index+1,r)
  end)
end
function E.removeRow(s,index)
  return E.change(s,function(d)
    assert(type(index)=='number' and index%1==0 and index>1 and index<#d.rows,'only interior rows can be removed')
    table.remove(d.rows,index)
  end)
end
-- Deterministic Lua data export for developer-controlled projects. No parser
-- or execution of untrusted annotation files is provided.
local function encode(v,indent)
  local kind=type(v)
  if kind=='number' then assert(finite(v),'nonfinite export');return string.format('%.17g',v)
  elseif kind=='string' then return string.format('%q',v)
  elseif kind=='boolean' then return tostring(v) end
  assert(kind=='table','unsupported annotation value')
  local keys={};for k in pairs(v) do assert(type(k)=='number' or type(k)=='string','unsupported key');keys[#keys+1]=k end
  table.sort(keys,function(a,b) if type(a)==type(b) then return a<b end;return type(a)<type(b) end)
  local lines={'{'}
  for _,k in ipairs(keys) do lines[#lines+1]=indent..'  ['..encode(k,'')..']='..encode(v[k],indent..'  ')..',' end
  lines[#lines+1]=indent..'}';return table.concat(lines,'\n')
end
function E.export(s) return 'return '..encode(s.doc,'')..'\n' end
return E
