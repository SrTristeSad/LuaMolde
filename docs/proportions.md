# Proportions — medidas estruturais do manequim

```lua
local H=require('examples.humanoid')
local h=H.new({
  proportions={scale=1.1,legs=1.15,arms=.95,shoulders=1.1,hips=.9},
  anatomy={features={chest=1.2,fat=.85}}
})
```

Todos os parâmetros são multiplicadores relativos à base, com padrão 1. scale aceita .75–1.25; legs, arms, torso, head, shoulders, hips, depth e limbWidth aceitam .8–1.2. scale altera todas as dimensões lineares; legs altera as posições verticais das pernas e o comprimento dos pés; arms altera o comprimento e inclinação espacial da cadeia do braço a partir do ombro; torso altera o comprimento vertical do tronco; head altera as dimensões da cabeça; shoulders e hips alteram larguras e posições laterais; depth altera profundidade do tronco; limbWidth altera seções transversais dos membros.

Proportions.new valida e copia os parâmetros. landmarks gera os pontos espaciais do rig. profile gera novas seções dos moldes sem alterar os originais. H.new reconstrói costuras, pesos, volumes, músculos, animações e estado físico usando essas medidas. h.height é a altura nominal da coroa em unidades do molde, não uma altura clínica nem a altura exata da pele deformada. Velocidade de deslocamento escala com as pernas; os clipes mantêm seus tempos e amplitudes angulares. O salto usa a escala de pernas do módulo Motion.

No Geometry Lab, N alterna Standard, Tall e Broad na cena 3, recriando o personagem e reiniciando seu estado e posição. A câmera adapta o enquadramento à altura nominal. Não é edição ao vivo, e ainda não há arquivos de presets persistidos. Os limites são conservadores, mas combinações de medidas podem produzir interseções e deformações ruins; não há garantia visual ou biomecânica. Os parâmetros não inferem anatomia de uma imagem 2D.

Teste: lua tests/proportions.lua.
