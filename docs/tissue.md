# Tissue: dinamica de volumes internos

Tissue.new(anatomy, options) cria materiais para os volumes de Anatomy. Cada categoria (rigid, cartilage, muscle, soft) tem densidade, frequencia de mola (Hz), amortecimento relativo, deslocamento maximo e compressao maxima. Rigid permanece preso ao osso. Os outros volumes podem atrasar e recuperar a posicao durante movimentos.

```lua
local T = lm.Tissue
local model = T.new(anatomy, {gravity={0,-9.8,0}})
local state = T.state(model, pose)
-- a cada quadro (dt em segundos, entre 0 e 0.25):
T.update(model,state,pose,dt)
local volumes = T.volumes(model,state,pose)
local skin,report = T.deform(model,state,pose)
```

Use gravidade nas unidades do molde por segundo ao quadrado. O valor padrao e zero. As densidades padrao sao ilustrativas, nao unidades SI calibradas. options.materials permite ajustar density, frequency, damping, travel e compression por categoria. travel e uma fracao do menor raio, compression limita a reducao do raio Y. A massa e densidade vezes volume. inputs.forces aceita vetores por nome do volume; inputs.compression aceita valores de 0 a 1 por nome. A compressao ajusta os tres raios mantendo o volume elipsoidal. O integrador implicito subdivide dt em passos de no maximo 1/240 s. O limite radial evita afastamento excessivo da ancora. Use um state independente por personagem e reinicialize-o para teletransportes. Chame update antes de volumes/deform com a pose atual.

T.deform aceita opcionalmente uma malha de Muscle.deform como source e utiliza a projecao existente de Anatomy. Preserva IDs fisicos e UV. Nao simula colisoes entre tecidos, pressoes automaticas, propagacao de deformacao, conservacao de volume da pele ou dinamica de ossos. Compressao e uma entrada manual; a estabilidade do integrador nao garante que toda malha esteja livre de intersecoes. Nao e uma simulacao anatomica clinica.

Teste: lua tests/tissue.lua.
