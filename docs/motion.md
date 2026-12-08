# Motion — movimentos procedurais

Motion.clip(rig,map,kind,options) cria clipes compatíveis com Animation, sem desenhos adicionais. Os movimentos disponíveis são walk, run, idle (oscilação de repouso), squat e jump. O mapa semântico associa cada papel a um nome de osso ou a {bone="nome",axis=1,sign=-1}. Axis seleciona X/Y/Z (1/2/3) e sign inverte a direção, conforme o referencial local e os limites do rig. Cada osso pode ocupar um papel.

```lua
local lm = require("luamolde")
local map = {
  hipL="leftThigh", hipR="rightThigh",
  kneeL={bone="leftShin",sign=-1},
  kneeR={bone="rightShin",sign=-1},
  spine="torso"
}
local walk = lm.Motion.clip(rig,map,"walk",{duration=1,amplitude=.8})
local run = lm.Motion.clip(rig,map,"run")
local player = lm.Animation.player(walk)
lm.Animation.play(player,run,.2)
local pose = lm.Animation.update(player,1/60)
```

Os papéis hipL/R e kneeL/R são obrigatórios para walk, run, squat e jump. Os opcionais são ankleL/R, armL/R, elbowL/R, spine e head. Options: duration (segundos), samples (8–240), amplitude (0–2), scale (unidades do molde; por padrão a média dos comprimentos somados das pernas mapeadas) e height (altura nominal de salto, padrão 0.25*scale). A translação vertical presume +Y para cima. Os limites de Rig são aplicados durante a criação do clipe. Caminhada, corrida e repouso repetem; agachamento e salto são únicos. Animation.deform pode usar estes clipes com o pipeline existente de pele, músculos e tecidos.

Limitações: são padrões aproximados para bípedes, não captura de movimento. Caminhada e corrida são no lugar, sem avanço horizontal, contato de pés, equilíbrio ou IK. Idle apenas oscila tronco e cabeça, não simula expansão torácica. Salto é uma curva cinemática, não dinâmica balística com colisão. O mapa e as direções são fornecidos pelo autor. Execute lua tests/motion.lua.
