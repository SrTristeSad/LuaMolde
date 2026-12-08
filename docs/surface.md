# Superfícies curvas

Surface.sweep recebe uma malha tubular original de Mesh.build, uma função path(y,length) que retorna centro e tangente 3D e, opcionalmente, um vetor inicial xHint que não seja paralelo à tangente. A rotação mínima entre tangentes sucessivas transporta a seção, preservando raios, IDs físicos e UV. Use sempre a malha original, não a saída de uma deformação anterior.

```lua
local lm = require("luamolde")
local radius = 20
local mold = lm.Pattern.new{
  segments=24,step=2,
  sections={{y=0,rx=3,rz=2},{y=radius*math.pi/2,rx=3,rz=2}}
}
local tube = lm.Mesh.build(mold)
local curved = lm.Surface.sweep(tube,function(y)
  local t=y/radius
  return {radius*(1-math.cos(t)),radius*math.sin(t),0},
         {math.sin(t),math.cos(t),0}
end)
```

Surface.assemble(parts,links,tolerance) combina peças já posicionadas no mesmo espaço. Cada link usa a e b (índices de peças), ap e bp (nomes de portas, finish e start por padrão), shift (deslocamento cíclico inteiro) e reverse (opcional). As portas devem ter a mesma discretização e coordenadas coincidentes; não podem ser reutilizadas. O motor compartilha IDs físicos, mantém as cartas UV separadas pelo campo part e rejeita discrepâncias e erros de aresta. As duas pontas livres de um tubo continuam abertas.

Esta etapa preserva as medidas transversais, não os comprimentos longitudinais nem o volume total durante curvaturas. Não é um solver físico, não detecta auto-interseções, não gera tampas ou bifurcações automaticamente e não integra as dobras rígidas de Origami com a pele contínua. A função de trajetória fornece explicitamente a profundidade. Não há ainda rig ou renderização.

Testes: lua tests/surface.lua, além de tests/core.lua, tests/origami.lua e tests/closure.lua. O teste de superfície também serve como exemplo de montagem de três moldes em uma curva de 90 graus.
