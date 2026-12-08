# Visualizador Geometry Lab

Baixe o repositório completo, extraia o ZIP e execute `love .` na raiz com LÖVE 11.x. O núcleo Lua permanece independente da engine. O adaptador opcional é `require("luamolde.loveview")`.

- 1: cubo de origami; A/D: abrir/fechar.
- 2: braço articulado; F: molde plano; espaço: pausar.
- Setas ou arraste: câmera; roda do mouse: zoom; R: restaurar.
- W: malha; S: superfície; B: ossos; V: volumes; C: caixas; T: textura.

A cena de braço usa AutoRig, Anatomy, Muscle, Tissue e Animation. A textura quadriculada é gerada em memória. Não precisa de imagens externas. View.camera usa yaw/pitch em radianos, scale em pixels/unidade, x/y em pixels e center em coordenadas do molde. View.triangles projeta e ordena faces por profundidade média. LoveView.draw recebe renderer, mesh, camera e opções wire, surface, texture, color e unlit. Bones e volumes são sobreposições de depuração sem oclusão. A iluminação é uma aproximação baseada na normal em relação à câmera.

Limitações: sem buffer de profundidade, perspectiva, sombras, materiais múltiplos ou correção de oclusão de triângulos que se cruzam. A textura é única por chamada. O cubo não tem UV de textura nesta demonstração. Não há edição de moldes ou resposta a colisões automática. A visualização não é um jogo completo.

Testes: `lua tests/view.lua` testa a projeção, ordenação, UV, chamadas simuladas de gráficos e sintaxe de main.lua. Ainda é necessário executar o aplicativo em LÖVE para validar a renderização real.
