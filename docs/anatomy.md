# Anatomia procedural

Anatomy.new(binding, roles, options) gera volumes elipsoidais internos em coordenadas locais dos ossos. Use os rótulos semânticos limb (membro), torso (tronco), head (cabeça) e joint (articulação). Os tamanhos e centros vêm da caixa envolvente dos vértices de repouso com influência óssea suficiente. O eixo local -Z representa a frente nos perfis de cabeça e tronco.

```lua
local A = require('luamolde').Anatomy
local model = A.new(binding, {upper='limb',lower='limb'}, {muscle=1.2,padding=1})
local pose = lm.Rig.pose(rig,{lower={0,0,90}})
local volumes = A.volumes(model,pose)
local mesh,report = A.deform(model,pose)
-- Também aceita uma malha já deformada por Muscle.deform.
```

muscle e padding escalam os raios das categorias muscle e soft (0.1–2); minWeight determina o peso mínimo para pertencer à região (0.01–1, padrão 0.35). Os volumes têm propriedades de rigidez descritivas; não há simulação de tecidos. A.deform projeta amostras internas da pele para fora dos volumes associados, em até oito iterações por padrão (1–64). Preserva IDs físicos e UV. O relatório informa moved, remaining e maxNormalizedPenetration, medido em unidades normalizadas da elipsoide. A saída não modifica a malha de entrada.

Ajuste aproximado: caixas envolventes e perfis fixos não garantem anatomia correta, nem que volumes estejam inteiramente contidos na malha. A projeção é por vértice, sem conservação de área/volume, sem ARAP, sem colisão de faces ou dinâmica. Sobreposições podem deixar restrições não resolvidas. Não infere ossos ou profundidade de uma imagem comum. Os rótulos são fornecidos pelo autor; a geração das dimensões e dos volumes é automática.

Testes: lua tests/anatomy.lua.
