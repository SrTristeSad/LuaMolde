# Hand — mãos articuladas experimentais

H.new({detailedHands=true}) usa 32 segmentos no corpo e gera 28 ossos adicionais: três por dedo indicador, médio, anelar e mínimo e dois por polegar. Cada palma possui um contorno de pulso de 32 arestas, quatro portas distais e uma lateral de seis arestas cada. Os dedos são moldes tubulares de seis segmentos conectados por Junction. Topology verifica que a superfície do personagem continua fechada e conectada. O modo anterior permanece padrão para preservar compatibilidade e desempenho.

```lua
local H=require('examples.humanoid')
local h=H.new({detailedHands=true})
H.grasp(h,'R',1) -- fechar mão direita
H.update(h,1/60,0,0,false)
H.grasp(h,'R',0) -- abrir
```

No Geometry Lab, pressione 3 e M para alternar mãos detalhadas; U alterna a mão esquerda e O a direita. A troca reconstrói o corpo e reinicia o estado. H.grasp aceita 0–1 e suaviza a transição durante H.update. Hand.grip(data,value,angles) também permite gerar diretamente os ângulos. Cada dedo possui limites de flexão individual; o comando de preensão usa um perfil fixo por falange.

A palma é uma superfície retangular simplificada, e as falanges usam tubos retos; as proporções são heurísticas. Ainda não há oposição anatômica do polegar, movimento lateral dos dedos, unhas, tendões individuais, colisão entre dedos, detecção de contato, restrições de objetos ou força de preensão. Não é possível segurar objetos fisicamente nesta versão. As texturas da palma usam UV simples; não são planificações imprimíveis completas. O modelo detalhado aumenta o custo de atualização e não foi validado visualmente em LÖVE.

Teste: lua tests/hand.lua.
