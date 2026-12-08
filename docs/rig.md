# Esqueleto e pele

Rig.new recebe uma lista de ossos em ordem hierárquica, com uma raiz. Cada osso tem name, length, parent (nome do pai), offset (posição local no pai, por padrão a ponta do pai), rest (rotação inicial XYZ em graus), min e max (limites XYZ relativos ao repouso). O eixo longitudinal local é +Y. A ordem matricial das rotações é Rz Ry Rx; a rotação de pose é aplicada no referencial local de repouso. Um osso pode ter vários filhos. Rig.pose aceita ângulos por nome e uma translação global da raiz.

```lua
local lm=require("luamolde")
local rig=lm.Rig.new{
  {name="upper",length=10},
  {name="lower",parent="upper",length=8,min={0,0,0},max={0,0,140}}
}
local mesh=lm.Mesh.build(lm.Pattern.new{
  segments=16,step=1,
  sections={{y=0,rx=2,rz=2},{y=18,rx=2,rz=2}}
})
local weights={}
for _,v in ipairs(mesh.vertices) do
  local t=math.max(0,math.min(1,(v.y-8)/4))
  weights[v.physical]={upper=1-t,lower=t}
end
local binding=lm.Rig.bind(rig,mesh,weights)
local pose=lm.Rig.pose(rig,{lower={0,0,90}})
local result=lm.Rig.deform(binding,pose)
```

Rig.bind calcula coordenadas locais de repouso e normaliza pesos não negativos por ID físico. Rig.deform aplica linear blend skinning e atualiza a posição uma única vez por ID físico, garantindo continuidade nas costuras sem modificar as coordenadas UV. A malha original permanece intacta; a topologia e os metadados não geométricos são compartilhados e devem ser tratados como somente leitura. Campos geométricos em cache (physical, report, frames) são removidos da saída.

Limitações: pesos e medidas são definidos explicitamente pelo autor, ainda sem leitura automática de marcações gráficas, cinemática inversa, ARAP, conservação de volume, músculos, colisões ou animação temporal. A interpolação linear pode reduzir volume em flexões intensas. Não é um modelo anatômico completo.

Testes: lua tests/rig.lua e as quatro suítes anteriores. O teste cobre 247 combinações de ângulos, repouso, limites, continuidade da costura, comprimentos e uma posição conhecida a 90 graus.
