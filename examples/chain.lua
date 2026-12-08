local lm=require("luamolde")
local upper=lm.Pattern.new{ name="upper", segments=32, step=5,
  sections={{y=0,rx=44,rz=39},{y=270,rx=31,rz=29}} }
local lower=lm.Pattern.new{ name="lower", segments=32, step=5,
  sections={{y=0,rx=31,rz=29},{y=235,rx=19,rz=17}} }
local mesh=lm.Assembly.chain{lm.Mesh.build(upper),lm.Mesh.build(lower)}
print("vertices",#mesh.vertices,"triangles",#mesh.faces,"physical",mesh.physicalCount,"length",mesh.length)
