# Drawing Editor — editor inicial de uma peça

Na versão 0.30, pressione 5 no Geometry Lab (LÖVE 11.x). O editor apresenta três áreas: frontal, lateral e prévia 3D. Começa com as anotações do braço de exemplo. Clique na vista desejada e arraste um PNG para a janela; a calibração existente e as anotações são redimensionadas proporcionalmente à imagem, portanto o desenho deve ter enquadramento semelhante. Não é uma calibração automática de imagens arbitrárias.

- Arraste os pontos verdes para modificar a largura das seções. Arraste os pontos amarelos para modificar as articulações; a altura correspondente é sincronizada na outra vista.
- A lê os contornos alfa de todas as linhas existentes na vista selecionada. Requer fundo transparente, uma única faixa opaca em cada linha e imagem compatível com a calibração.
- + / - ajustam a profundidade lateral. Insert adiciona uma seção interpolada depois da linha selecionada; Delete remove uma linha interna.
- Ctrl+Z / Ctrl+Y desfazem e refazem até 40 alterações. Um arraste é uma operação de histórico. Importar imagem reinicia o histórico porque os arquivos visuais ficam fora dele.
- Arraste na prévia para girar, use a roda para zoom, espaço para animar o cotovelo.
- F5 exporta drawing-annotations.lua para a pasta de salvamento do LÖVE, mostrada na barra de status. Contém dados de calibração, seções e ossos, não as imagens. Não há carregamento automático desse arquivo na interface; use os dados em DrawingEditor.new em um projeto controlado.

O módulo puro DrawingEditor.new(doc) mantém doc e result (model, mesh, pattern, binding, topology). Operações retornam true ou false e mensagem; reconstrução inválida preserva os dados anteriores. O exemplo de interface não faz parte do núcleo e requer LÖVE.

Limitações: uma peça tubular, hierarquia de braço fixa na interface, seção elíptica, reconstrução por duas vistas, sem segmentação automática de corpo inteiro. A prévia ortográfica usa o renderizador existente; a textura frontal é reaproveitada no verso. A calibração ainda não tem controles independentes para origem e limites verticais. Não há importação de anotações pela interface ou atlas multivista nesta versão. Os testes são numéricos e de sintaxe, não validação de interação gráfica.

Teste: lua tests/drawing_editor.lua.
