# Origami — dobras rígidas

O módulo Origami recebe pontos 2D e painéis convexos. Cada painel, exceto a raiz, possui uma dobradiça em uma aresta compartilhada com um painel anterior. O sinal do ângulo determina o sentido da dobra pela regra da mão direita em torno da aresta orientada de a para b.

```lua
local O = require("luamolde").Origami
local model = O.new{
  points={{0,0},{1,0},{1,1},{0,1},{2,0},{2,1}},
  panels={
    {vertices={1,2,3,4}},
    {vertices={2,5,6,3},hinge={parent=1,a=2,b=3,angle=90,min=-120,max=120}}
  }
}
local flat = O.pose(model,nil,0)
local folded = O.pose(model,{[2]=90},1)
```

Os ângulos são em graus, indexados pelo painel filho. Progress varia de 0 a 1 e escala os ângulos antes da aplicação dos limites. O resultado inclui vértices 3D, coordenadas planas originais, faces trianguladas e pares de vértices nas dobradiças. A transformação é rígida por painel: preserva distâncias internas e mantém as arestas articuladas coincidentes.

Limitações: árvore de dobradiças, sem ciclos, fechamento de costuras adicionais, colisão entre painéis, elasticidade, textura renderizada ou integração com Assembly. Coordenadas planas podem servir de base para UV. Não é um solver de origami físico nem de tecidos.

Testes: execute `lua tests/core.lua` e `lua tests/origami.lua` na raiz.
