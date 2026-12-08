# LuaMolde

Biblioteca Lua para construir superfícies tridimensionais articuladas a partir de moldes 2D, inspirada em planificação geométrica e origami.

O objetivo é desenhar a superfície e descrever suas costuras, medidas e articulações sem precisar modelar manualmente em 3D. A geometria tridimensional é gerada pelo motor. Uma imagem isolada não contém todas as informações de profundidade; o molde inclui metadados explícitos.

Projeto experimental. A API e o formato de molde ainda estão em desenvolvimento.

## Geometry Lab

Para testar o visualizador, baixe o repositório, extraia e execute `love .` na raiz (LÖVE 11.x). Há três cenas: cubo dobrável, braço articulado e [manequim humanoide procedural](docs/humanoid.md) com textura, ossos e tecidos. Consulte [controles e limitações](docs/viewer.md).

A biblioteca continua independente de LÖVE: `local lm = require("luamolde")`. A documentação de cada módulo está em `docs/` e os testes em `tests/`.
