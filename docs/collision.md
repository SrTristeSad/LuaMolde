# Collision: colisões corporais aproximadas

O módulo usa caixas orientadas (OBB) que envolvem os elipsoides anatômicos. O teste SAT usa até 15 eixos candidatos. Pode indicar colisão mesmo quando os elipsoides não se tocam. Não testa triângulos da pele. O custo é quadrático no número de volumes.

```lua
local C = require("luamolde").Collision
local model = C.new(anatomy)
local report = C.check(model, pose)
local safePose, guard = C.guard(model,
  {angles=previousAngles,translation=previousTranslation},
  {angles=desiredAngles,translation=desiredTranslation})
-- Use safePose para atualizar pele, músculos e tecidos.
```

C.new recebe Anatomy.new e opções: epsilon (tolerância em unidades do molde), includeAdjacent (false por padrão) e ignore (pares de nomes de volumes). Volumes do mesmo osso nunca são comparados, porque podem se sobrepor intencionalmente. Por padrão também exclui ossos pai/filho. C.check retorna clear, hits e pairs. Cada hit contém a, b, depth (sobreposição projetada mínima das caixas) e normal orientada de a para b. O argumento opcional volumes aceita a lista de Tissue.volumes, na mesma ordem.

C.guard interpola ângulos locais e translação, aplicando Rig.pose, e testa steps amostras (1–256, padrão 32). Refina o primeiro intervalo bloqueado com refinements bisseções (0–24, padrão 10). Retorna a última pose verificada livre e um relatório com fraction, blocked, initialOverlap, hits, angles e translation. Se a pose inicial já colidir, retorna essa pose e sinaliza initialOverlap; não separa corpos. Usa apenas os volumes estáticos de Anatomy e não é chamado automaticamente pelo player.

Limitações: colisão discreta pode perder contatos entre amostras; a bisseção não garante encontrar o primeiro contato contínuo. Pares excluídos não são protegidos. Não há resposta de forças, colisões externas, chão, ou detecção exata de pele e tecido. Ajuste os filtros conforme o modelo. Testes: lua tests/collision.lua.
