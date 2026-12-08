# Materiais corporais e mobilidade da pele

Na versão 0.23, os dez volumes com feature fat nos perfis detalhados têm material fat em vez de soft. As bochechas permanecem soft, e os perfis antigos não mudam. O número total de volumes continua 55. O multiplicador padding também continua afetando fat.

Os parâmetros padrão são heurísticos, não medições clínicas: gordura tem densidade .9, frequência 2.5 Hz, amortecimento .75, deslocamento máximo de .35 vezes o menor raio, compressão máxima .30. Muscle mantém frequência 8 Hz, deslocamento .12 e compressão .12. Rigid continua fixado aos ossos. Tissue usa integração implícita, e a compressão preserva o produto dos raios. A gordura não aceita muscleScale. As sobreposições de depuração dos renderizadores exibem fat em amarelo.

```lua
local H=require('examples.humanoid')
local h=H.new({
  anatomy={features={fat=1.2}},
  tissue={materials={fat={frequency=3,travel=.25,damping=.9}}},
  skinMobility={head=.3,torso=.85,handL=.5,handR=.5}
})
```

Skin.mobility(binding,byBone,default) interpola os valores de mobilidade (0–1) pelos pesos existentes de cada vértice físico. O padrão é 1 para ossos omitidos. Skin.correct(model,source,{mobility=map}) pondera as correções de aresta e os limites de deslocamento individuais; pins continua prioritário. Zero bloqueia somente esta etapa de correção, não o skinning ou a projeção de tecidos. O parâmetro é mobilidade numérica da correção, não módulo de Young ou medida direta da elasticidade da pele. A topologia e os UV não mudam. O manequim aplica um mapa padrão com menor mobilidade na cabeça, mãos e pés; passar skinMobility={} restaura mobilidade uniforme.

A gordura é representada por elipsoides internos, não por uma camada volumétrica contínua. O modelo não calcula contato entre tecidos ou conservação global de massa, e a correção da pele não resolve uma dinâmica viscoelástica independente. Não há garantia de diferença visual para todos os movimentos, porque o efeito dos volumes depende da superfície externa. A execução gráfica em LÖVE precisa ser verificada separadamente.

Teste: lua tests/materials.lua.
