# Drawing — reconstrução a partir de vistas 2D

A versão 0.29 aceita duas vistas ortográficas alinhadas: frontal (X,Y) e lateral (Z,Y), com Z positivo para trás. Cada imagem possui width, height, originX, top e bottom em pixels, e uma altura mundial comum. A escala é calculada separadamente para cada vista, portanto as resoluções não precisam ser iguais. Coordenadas em pixels seguem a convenção de bordas: X de 0 a width, Y de 0 a height, crescendo para baixo.

```lua
local lm=require('luamolde')
local D=lm.Drawing
local m=D.new{
  height=10,
  front={width=200,height=200,originX=100,top=20,bottom=120},
  side={width=400,height=400,originX=200,top=40,bottom=240}
}
local rows={
  {front={80,120,120},side={180,220,240}},
  {front={100,140,20},side={220,260,40}}
}
local mesh,pattern=D.tube(m,rows,{segments=24,step=.25,closed=true})
mesh=D.uv(m,mesh,'front')
local labels={
  a={front={100,120},side={200,240}},
  b={front={120,20},side={240,40}}
}
local binding=D.bind(m,mesh,labels,{{name='root',from='a',to='b'}})
```

Cada linha de contorno é {borda esquerda, borda direita, altura em pixel}. As linhas devem estar ordenadas de baixo para cima. O centro e os dois raios são extraídos de cada par de intervalos, interpolados ao longo do eixo Y e convertidos em seções elípticas horizontais. segments deve ser múltiplo de quatro para preservar os extremos da elipse. closed adiciona tampas; o padrão é um tubo com portas abertas. A planificação Pattern contém os raios e alturas relativas, mas não constitui uma planificação isométrica de superfícies curvas ou deslocadas lateralmente. tolerance (padrão .01 da altura mundial) limita diferenças entre alturas de pontos correspondentes.

D.scan(image,row,threshold) lê uma linha de uma imagem que implementa getDimensions e getPixel (por exemplo, LÖVE ImageData), retornando um intervalo pelos pixels com alfa acima do limiar. A linha é um índice inteiro de pixel; o resultado usa bordas horizontais e centro vertical do pixel. Rejeita linhas vazias ou com múltiplos intervalos separados. Desenhos com vários membros na mesma linha precisam de recortes/partes separados. A função não detecta articulações nem segmenta uma imagem opaca.

D.landmarks triangula coordenadas ortográficas por correspondência de rótulos (não por visão computacional); D.bind usa esses pontos e uma hierarquia de ossos explícita para produzir pesos automáticos. D.uv projeta a vista frontal ou lateral na malha inteira, preservando IDs físicos e coordenadas flatX/flatY. A vista de trás reutiliza a projeção; não há atlas de múltiplas vistas, oclusão de textura ou recuperação de detalhes invisíveis.

Geometry Lab: tecla 4 abre o braço reconstruído a partir de dados de anotação em examples/drawing.lua. Opcionalmente coloque drawing-front.png (240 x 240, alinhado à calibração desse exemplo) na raiz. O programa usa a imagem como textura, mas não muda os contornos automaticamente com essa imagem. T alterna textura; espaço pausa a animação. Altere os dados de anotação para outros desenhos. Não há editor interativo de marcações ou importação de personagem inteiro nesta versão. Os testes são numéricos; ainda é necessária validação gráfica em LÖVE.

Teste: lua tests/drawing.lua.
