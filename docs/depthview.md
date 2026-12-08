# DepthView: perspectiva e profundidade

O adaptador opcional `require('luamolde.depthview')` prepara coordenadas homogêneas de recorte para um shader de vértices LÖVE 11.x. A GPU usa teste de profundidade para superfícies opacas e recorte nos planos near/far. A textura mantém os UV originais e recebe interpolação em perspectiva.

No Geometry Lab, P alterna entre perspectiva com profundidade e o visualizador ortográfico anterior. O molde plano continua ortográfico. O programa solicita depth=24 no modo da janela; se o buffer ou a criação do shader não estiver disponível, usa a projeção antiga. Os ossos, volumes, caixas e linhas de malha são sobreposições de depuração sem oclusão. As linhas com extremidades fora dos planos de recorte não são desenhadas.

```lua
local V=require('luamolde.view')
local D=require('luamolde.depthview')
-- Configure uma janela com depth=24 antes de criar o adaptador.
local renderer=D.new()
local base=V.camera{x=400,y=300,scale=100}
local camera=D.camera(base,800,600,10,1,100)
-- Limpe o buffer de profundidade antes de cada quadro.
D.draw(renderer,mesh,camera,{texture=image})
```

A chamada D.draw pressupõe um destino de renderização com profundidade, dimensões correspondentes à câmera e transformação de tela padrão. Use materiais opacos; ainda não existe composição correta de transparências, sombras ou múltiplos materiais. Não há otimização de culling ou lotes de partes diferentes. Os testes Lua validam matemática, UV, recorte e chamadas gráficas simuladas, não a compilação do shader nem a execução na GPU real.

Documentação oficial da API: https://love2d.org/wiki/love.graphics.setDepthMode e https://love2d.org/wiki/love.graphics.newMesh.

Testes: `lua tests/view.lua` e `lua tests/depthview.lua`.
