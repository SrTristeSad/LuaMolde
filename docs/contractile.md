# Contractile — alteração automática do formato muscular

Contractile.new(anatomy,spec) associa volumes de material muscle a pares de pontos de inserção em ossos diferentes. Cada spec contém volume, from={bone,point}, to={bone,point}, minimum (padrão .72; .6–1), maximum (1.22; 1–1.4), gain (1; 0–2) e response (14; 0–1000). Os pontos usam coordenadas locais do osso. A distância de repouso deve ser positiva.

```lua
local C=lm.Contractile
local model=C.new(anatomy,C.humanoid(anatomy))
local state=C.state(model)
local scales,report=C.update(model,state,pose,dt)
lm.Tissue.update(tissue,tissueState,pose,dt,{muscleScale=scales})
local skin=lm.Tissue.deform(tissue,tissueState,pose,source)
```

A razão da distância atual pela de repouso determina a escala axial, com limites e suavização exponencial. dt=nil avalia imediatamente; dt=0 mantém a escala anterior. Cada relatório inclui length, restLength, strain, target, axialScale, radialScale, shortening e extension. A escala radial é 1/sqrt(axialScale), conservando o produto dos raios do elipsoide. A compressão manual de Tissue continua cumulativa, também com conservação do produto dos raios. muscleScale é um mapa opcional de nomes de volumes musculares para escalas .6–1.4; nomes omitidos retornam a 1. Não é necessário editar os volumes originais.

C.humanoid gera 18 ligações aproximadas a partir da convenção de nomes do manequim: bíceps, tríceps, flexores e extensores dos antebraços, quadríceps, posteriores da coxa, dois volumes gastrocnêmios e sóleo de cada lado. A geração depende dos perfis detalhados. Os demais volumes permanecem sem contração individual. Para evitar duplicar o abaulamento, o exemplo usa somente a deformação por volumes musculares detalhados nesse modo; o modo detailedAnatomy=false mantém os quatro flexores do módulo Muscle anterior.

Limitações: a distância entre inserções é uma aproximação cinemática, não ativação neural, força, torque ou modelo de tendões com roteamento. Não representa músculos isométricos ou esforço contra uma carga. O elipsoide encurta em seu eixo local Y, não acompanha uma trajetória curva de fibras. Preservar o volume de cada elipsoide não garante o volume da pele ou do corpo, e um volume interno que não alcança a superfície pode não produzir alteração visual. Peitorais, deltoides, glúteos e face ainda não têm inserções automáticas.

Teste: lua tests/contractile.lua.
