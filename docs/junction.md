# Junction — pele contínua entre dois moldes

Junction.assemble cria uma faixa de transição entre duas portas tubulares abertas, de mesma resolução. Os anéis seguem a orientação de Mesh.build (start/finish), mesmo após Surface.sweep. A faixa tem UV próprio; Surface.assemble costura seus extremos aos moldes, preservando IDs físicos compartilhados. A correspondência circular minimiza a soma das distâncias quadráticas ou usa shift explícito.

```lua
local mesh,info=lm.Junction.assemble({partA,partB},{
  {a=1,ap='finish',b=2,bp='start',rows=4}
})
local groups={[1]={'torso'},[2]={'head'},[info[1].part]={'torso','head'}}
local weights=lm.AutoRig.weights(rig,mesh,{parts=groups})
local binding=lm.Rig.bind(rig,mesh,weights)
```

rows define subdivisões longitudinais (1–128). shift é inteiro entre 0 e número de segmentos menos um. O algoritmo interpola linearmente cada par de pontos; não resolve auto-interseções, não garante continuidade de tangentes e não suaviza texturas entre cartas UV. Portas coincidentes devem ser unidas diretamente por Surface.assemble, não por uma faixa degenerada. A criação de furos laterais é fornecida pelo módulo Branch; Junction aceita portas nomeadas com orientação explícita, mas não une resoluções distintas.

No manequim, cabeça e membros são unidos ao tronco e às extremidades por nove faixas soldadas com influência dos ossos vizinhos. Topology.inspect verifica se a superfície é única. O relatório closed descreve as bordas de cada componente, não garante uma única superfície corporal ou ausência de interseções.

Teste: lua tests/junction.lua.
