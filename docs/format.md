# Formato inicial de molde

O molde é uma tabela Lua com `sections`, `segments` e `step`. As seções descrevem altura e dois raios de uma elipse. As unidades devem ser consistentes (por exemplo, milímetros).

O motor gera linhas de amostragem incluindo todas as seções, uma superfície tubular triangular e um mapa UV baseado no comprimento do contorno poligonal. O molde aberto usa coordenadas `flatX/flatY`; a costura longitudinal duplica os vértices gráficos, mas compartilha IDs físicos. Uma textura deve seguir as coordenadas UV. Abertura e fechamento nesta etapa são uma interpolação geométrica, não origami isométrico.

`Assembly.chain` conecta portas coaxiais de mesma geometria e quantidade de segmentos. Cada parte conserva sua própria carta UV. IDs físicos comuns permitem que o sistema posterior de deformação mantenha as juntas fechadas. Ainda não há bifurcações, tampas, solver de origami ou rig nesta API.

Execute na raiz, com Lua 5.1–5.4: `lua tests/core.lua` e `lua examples/chain.lua`. Não requer LÖVE. A renderização será um adaptador separado.
