# Skin — correção de deformação por arestas

Skin.new(mesh) prepara um grafo de vértices físicos e comprimentos das arestas em repouso. Skin.correct recebe uma malha deformada com os mesmos IDs e ordem de vértices, e tenta reduzir a compressão e o estiramento excessivos por relaxação iterativa das restrições de distância. UVs, topologia e os dados da malha de entrada são preservados.

```lua
local model=lm.Skin.new(binding.mesh)
local source=lm.Muscle.deform(muscle,state,pose)
local corrected,report=lm.Skin.correct(model,source)
local skin=lm.Tissue.deform(tissue,tissueState,pose,corrected)
```

Opções: minRatio (.8 por padrão, .01–1), maxRatio (1.3, 1–10), iterations (5, inteiro 0–32), strength (.65, 0–1), maxOffset (.4, 0–2, fração do comprimento médio das arestas de repouso incidentes ao vértice) e pins (mapa de IDs físicos fixos). A correção é limitada em relação à posição de entrada, não à posição de repouso. Cada iteração é aceita somente se reduzir a soma quadrática das violações normalizadas. O relatório before/after contém compressed, stretched e error.

O método não garante preservação volumétrica, suavidade das normais, remoção de auto-interseções nem correção de arestas completamente colapsadas. O relatório descreve a etapa Skin, antes de outras deformações. Em particular, a projeção Tissue pode alterar novamente comprimentos de arestas. Não é um simulador de elasticidade física. O custo é proporcional ao número de arestas vezes o número de iterações.

Teste isolado: lua tests/skin.lua. Integração: lua tests/humanoid.lua.
