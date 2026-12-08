# Topology — inspeção da pele soldada

Topology.inspect(mesh) analisa triângulos usando IDs físicos dos vértices; cópias de UV são tratadas como o mesmo ponto. Retorna vertices, edges, faces, euler (V-E+F), components, isolatedVertices, boundaryEdges, nonmanifoldEdges, orientationErrors, degenerateFaces, nonmanifoldVertices, manifold e closed.

```lua
local t=lm.Topology.inspect(mesh)
assert(t.closed and t.components==1 and t.euler==2)
```

A análise usa união de componentes e verifica se a vizinhança de cada vértice forma um único ciclo ou caminho. Assim, duas cascas ligadas apenas por um vértice são detectadas, mesmo se cada aresta pertencer a duas faces. closed exige uma malha não vazia, manifold, sem bordas abertas e com orientação consistente nas arestas.

Este teste é combinatório: não verifica posições, área geométrica, auto-interseções, volume, orientação global para fora ou qualidade visual. Uma superfície conectada fechada com característica de Euler 2 e orientação consistente tem topologia de esfera, mas pode atravessar a si mesma. Use junto com Closure e testes geométricos.

O manequim usa nove junções: pescoço, dois ombros, dois quadris, dois pulsos e dois tornozelos. O tronco possui mais anéis para acomodar as quatro aberturas laterais, e os membros têm extremidades abertas afastadas para gerar faixas intermediárias. Os pesos de cada faixa incluem os ossos das duas peças. A pele de repouso é validada ao construir o personagem.

Teste: lua tests/topology.lua.
