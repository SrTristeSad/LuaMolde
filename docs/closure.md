# Fechamento de moldes

Closure.build(mesh, stitches, tolerance) recebe uma malha triangular com vértices x/y/z e pares de costura preexistentes (mesh.seams). Cada costura adicional é uma tabela {a,b,c,d} de índices de vértices: une a a c e b a d. As duas arestas devem estar livres na topologia anterior às costuras adicionais. A tolerância é expressa nas unidades do molde.

O motor só une os extremos de uma costura adicional se ambos estiverem dentro da tolerância. Não altera as coordenadas UV; cópias gráficas passam a apontar para o mesmo ID físico. O resultado contém vertices, faces, physical, physicalCount e report.

O relatório inclui closed, gaps, maxGap, maxSnap, boundaryEdges, nonmanifoldEdges, orientationErrors e degenerateFaces (faces com IDs repetidos). closed indica que todas as costuras declaradas coincidem e todas as arestas físicas têm duas faces de orientação oposta, sem colapsos de IDs. Não certifica ausência de auto-interseções, volume positivo, área geométrica ou topologia manifold nos vértices.

## Cubo de papel

```lua
local cube = require("examples.cube")
local flat = cube.build(0)
local folded = cube.build(1)
assert(folded.report.closed)
print(folded.physicalCount) -- 8
```

O exemplo usa seis painéis, cinco dobradiças e sete costuras. O mesmo módulo também processa a costura longitudinal da malha tubular Mesh.build, mantendo as duas extremidades abertas. Ainda não resolve automaticamente os ângulos para fechar uma forma arbitrária, nem importa costuras de Assembly.chain; as juntas entre peças precisam de um adaptador próprio.

## Testes

Na raiz, execute lua tests/core.lua, lua tests/origami.lua e lua tests/closure.lua. O teste de fechamento inclui 100 estados intermediários, cubo fechado, tubo aberto com UV preservada e topologia inválida.
