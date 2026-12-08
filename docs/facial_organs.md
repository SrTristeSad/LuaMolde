# FacialOrgans — olhos volumétricos e cavidade oral experimental

H.new({facialOrgans=true}) habilita detailedFace automaticamente e exige pelo menos 24 segmentos corporais. A costura do molde da cabeça é rotacionada para trás; um retângulo frontal é recortado e fechado por uma parede e fundo recuados, com vértices físicos compartilhados. A pele permanece uma superfície conectada e fechada; os olhos são malhas separadas, apenas para renderização. O modo facial anterior continua disponível.

```lua
local H=require('examples.humanoid')
local h=H.new({facialOrgans=true})
H.look(h,.5,-.2) -- olhar local, X/Y entre -1 e 1
H.expression(h,'A')
H.update(h,1/60,0,0,false)
local mesh=H.visualMesh(h) -- pele e olhos, somente para renderização
```

A cavidade possui aro externo, aro interno e fundo. FacialOrgans.deform atualiza a abertura vertical com jaw, mantendo uma pequena abertura residual para evitar colapso da geometria, e reposiciona a parede interna após a projeção de tecidos. A cavidade é escura por cor de vértice; não contém dentes, língua ou gengivas. A abertura é uma aproximação geométrica, não uma abertura anatômica completa. A pele permanece fechada topologicamente porque o fundo da cavidade faz parte dela.

Os olhos são esferas trianguladas com bandas de cor para íris e pupila, orientadas por gaze, e ancoradas em amostras baricêntricas do rosto. A esfera é parcialmente embutida na pele; ainda não há órbitas recortadas ou contato com pálpebras reais. O piscar comprime o globo visual verticalmente e o oculta perto de 100%, apenas como aproximação. H.visualMesh não deve ser enviado ao rig, ao simulador de tecidos ou a Topology: seus olhos não possuem IDs físicos da pele.

Geometry Lab: X alterna o modo de órgãos, Z aproxima, E muda expressão e Q alterna o piscar. Na aproximação, o cursor controla o olhar. Os renderizadores aceitam cor opcional por vértice; o modo de órgãos desativa a textura de xadrez para mostrar as cores. O modo perspectiva usa o depth buffer; o ortográfico usa ordenação de triângulos. Não há garantia de oclusão perfeita no ortográfico, nem validação visual em GPU. A troca de modo reconstrói o corpo e reinicia seu estado.

Teste: lua tests/facial_organs.lua.
