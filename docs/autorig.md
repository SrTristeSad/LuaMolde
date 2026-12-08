# AutoRig

AutoRig gera comprimentos, orientações e pesos a partir de marcações espaciais explícitas (x, y e profundidade z) e uma lista de conexões hierárquicas. Não é reconhecimento de imagens. As marcações devem estar no mesmo referencial e unidade que a malha montada.

```lua
local lm = require("luamolde")
local mesh = lm.Mesh.build(lm.Pattern.new{
  segments=16, step=1,
  sections={{y=0,rx=2,rz=2},{y=18,rx=2,rz=2}}
})
local marks = {shoulder={0,0,0}, elbow={0,10,0}, wrist={0,18,0}}
local bones = {
  {name="upper",from="shoulder",to="elbow",role="limb"},
  {name="lower",parent="upper",from="elbow",to="wrist",
   role="limb",min={0,0,0},max={0,0,140}}
}
local binding, roles, weights = lm.AutoRig.bind(marks,bones,mesh)
local anatomy = lm.Anatomy.new(binding,roles)
local pose = lm.Rig.pose(binding.rig,{lower={0,0,90}})
local result = lm.Anatomy.deform(anatomy,pose)
```

AutoRig.generate(marks,bones) retorna rig e papéis anatômicos. Cada osso tem name, from, to, parent opcional (pai anterior na lista), role opcional e limites min/max opcionais. O eixo +Y aponta da origem à ponta; back indica um vetor de referência para +Z, por padrão {0,0,1}, com fallback se paralelo. Limites são relativos à pose de repouso, não inferidos automaticamente.

AutoRig.weights(rig,mesh,options) retorna pesos normalizados por ID físico, com até maxInfluences (padrão 4, faixa 1–8). smooth é uma distância positiva nas unidades da malha (padrão 0.1). A influência decai com a distância ao segmento ósseo. options.parts é um mapa opcional do campo part dos vértices para listas de nomes de ossos permitidos. Em costuras entre partes, as listas são unidas; uma parte sem restrição permite todos os ossos. AutoRig.bind combina geração, pesos e Rig.bind.

Limitações: a topologia hierárquica, profundidade e rótulos ainda são fornecidos pelo autor; pesos por proximidade podem influenciar membros vizinhos, por isso use restrições por parte. Não há segmentação automática de PNG, pesos geodésicos, IK ou garantia de volume. Anatomy requer amostras suficientes em cada região rotulada. Execute lua tests/autorig.lua na raiz.
