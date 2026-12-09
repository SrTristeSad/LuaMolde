# Character — montagem por peças anotadas

A versão 0.31 integra Drawing, Branch, Junction, AutoRig e Rig. Character.new(doc) recebe uma calibração padrão, parts e links. Cada parte tem nome único, rows, labels, bones, segments, step, capStart, capFinish e opcionalmente holes (Branch.cut). Uma calibração individual pode substituir a padrão; todas devem representar o mesmo sistema mundial de coordenadas. Os rótulos de articulações são globalmente únicos. Os ossos são ordenados por parte, com pais antes dos filhos. Cada link usa nomes de partes a/b, portas ap/bp e rows. A resolução dos contornos conectados precisa coincidir.

O exemplo examples/character.lua fornece dez peças: tronco, cabeça, dois braços, duas mãos, duas pernas e dois pés. Nove pontes conectam as portas, e 15 ossos recebem pesos automáticos limitados aos grupos das peças adjacentes. A montagem deve ser uma única superfície fechada, manifold e de Euler 2. Isso é uma garantia topológica, não de ausência de interseções geométricas.

```lua
local lm=require('luamolde')
local model=lm.Character.new(require('examples.character').document())
local part=lm.Character.partDocument(model,'armL')
local editor=lm.DrawingEditor.new(part)
lm.DrawingEditor.edge(editor,'front',2,1,part.rows[2].front[1]-.5)
local ok,err=lm.Character.replace(model,'armL',editor.doc)
```

Character.replace valida e reconstrói antes de substituir a montagem. Preserva hierarquia global, conexões, resolução e recortes existentes. PartDocument extrai a hierarquia local para a prévia individual. Ajustes que alterem os índices dos recortes podem exigir editar a descrição dos recortes manualmente; não existe editor visual das portas nesta versão.

Geometry Lab: 6 abre a montagem. Tab ou clique seleciona peça; Enter abre o editor individual. Arraste imagens para as vistas selecionadas e use A para ler alfa. Enter aplica à montagem; Escape retorna mantendo o rascunho. Space anima o corpo, arraste para girar, roda para zoom. F5 na montagem exporta character-annotations.lua (dados, não imagens) para a pasta de salvamento do LÖVE. Não há importação de arquivos de projeto pela interface.

Limitações: a montagem inicial tem hierarquia e conexões predefinidas; adicionar/remover peças e editar links exige editar os dados Lua. Imagens precisam respeitar a calibração comum; não há segmentação automática. A textura é projetada na prévia individual, mas a montagem usa cor uniforme, sem atlas multivista. Os volumes anatômicos, mãos detalhadas e rosto do manequim procedural não são automaticamente gerados para esta nova montagem. A interface ainda requer validação gráfica em LÖVE.

Teste: lua tests/character.lua.
