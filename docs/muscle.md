# Músculos virtuais e tensão de tendões

Muscle.new(binding, spec) recebe uma vinculação criada por Rig.bind e uma lista de músculos. Cada músculo define name, bone (região), from e to (âncoras no formato {bone="nome",point={x,y,z}} em coordenadas locais). y0 e y1 delimitam a região longitudinal do osso; direction opcional seleciona a região radial. O perfil suave senoidal e os pesos ósseos limitam a deformação.

```lua
local M = require("luamolde").Muscle
-- binding e rig são os do exemplo em docs/rig.md.
local model = M.new(binding, {
  {name="flexor",bone="upper",
   from={bone="upper",point={0,4,0}},
   to={bone="lower",point={0,6,0}},
   direction={0,0,-1},maxShortening=.25,
   gain=1,response=12,stiffness=10}
})
local state = M.state(model)
local pose = lm.Rig.pose(rig,{lower={0,0,90}})
local report = M.update(model,state,pose,1/60)
local mesh = M.deform(model,state,pose)
```

maxShortening é a fração de encurtamento que corresponde à ativação máxima (0.001–0.8). gain escala a expansão radial (0–2); response controla a taxa exponencial por segundo (0–1000); stiffness é a constante de tensão (0–1e9). Um tendão sem expansão usa gain=0. Todos os comprimentos usam as mesmas unidades do molde. dt=nil calcula ativação imediatamente; dt>=0 aplica resposta temporal. O argumento opcional overrides permite ativação manual entre 0 e 1, por nome. Crie um state por personagem. O relatório contém length, strain, target, activation, bulge e tension.

A expansão radial aproxima a conservação de volume de uma seção circular encurtada, sem garantir volume global. A tensão é um diagnóstico elástico em tração, não uma força aplicada ao esqueleto. O deslocamento é computado por ID físico e aplicado após o skinning, preservando costuras e UV. A soma de músculos sobrepostos pode exagerar o volume; ajuste gain e regiões. Ainda não há colisão de tecidos, ARAP, cinemática inversa ou simulação física de tendões.

Testes: execute lua tests/muscle.lua. Cobre 141 ângulos de flexão, resposta temporal, invariância sob movimento rígido, preservação de UV e costuras e entradas inválidas. As cinco suítes anteriores permanecem disponíveis.
