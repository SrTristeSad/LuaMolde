# Branch — aberturas laterais

Branch.cut(mesh, holes) recorta retângulos de células em uma malha tubular de Mesh.build ou Surface.sweep, inclusive com tampas nas extremidades. Cada abertura recebe um nome, índices de anéis row1/row2 e índices de colunas col1/col2, inclusivos. A faixa de faces removida ocupa [row1,row2) e [col1,col2). Os contornos têm 2*(row2-row1+col2-col1) arestas. Para Junction, essa resolução deve corresponder ao anel da peça conectada.

```lua
local trunk=lm.Branch.cut(trunkMesh,{
  {name='shoulder',row1=4,row2=7,col1=3,col2=6}
})
local mesh,info=lm.Junction.assemble({trunk,armMesh},{
  {a=1,ap='shoulder',b=2,bp='start',rows=4}
})
```

O recorte preserva os UV e IDs físicos dos vértices restantes, compacta os vértices inutilizados e fornece uma porta com orientação de contorno em portDirections. A malha original não muda. As aberturas devem ficar afastadas das extremidades e da costura UV e não podem se tocar. Todas devem ser solicitadas na mesma chamada; rings e frames deixam de existir no resultado. Junction agora aceita portas nomeadas com direção de contorno +1 ou -1. As portas start/finish continuam compatíveis.

O manequim possui pescoço, ombros e quadris costurados; braços e pernas compartilham a superfície do tronco. Pulsos e tornozelos usam Junction. A resolução do manequim deve ser par entre 8 e 32 para acomodar as aberturas retangulares. A topologia é validada, mas não há suavização de tangentes, retopologia anatômica, interseções de faces ou garantia de volume durante a flexão. A pele conectada é verificada pelo módulo Topology. Teste: lua tests/branch.lua.
