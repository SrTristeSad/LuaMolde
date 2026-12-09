# Manequim experimental (Geometry Lab)

Pressione 3 para abrir a cena de corpo inteiro. I/J/K/L deslocam o personagem no plano XZ; Shift corre; G salta; H agacha; Espaço pausa. Setas/arraste orbitam a câmera, roda aproxima, P alterna perspectiva, B mostra ossos, V volumes, C caixas, W malha e T textura. As cenas 1 e 2 continuam disponíveis.

`examples/humanoid.lua` integra Pattern, Mesh, Surface, AutoRig, Rig, Anatomy, Muscle, Tissue, Motion e Animation. Gera dez moldes tubulares, nove faixas de transição soldadas no pescoço, ombros, quadris, pulsos e tornozelos, quinze ossos hierárquicos e pesos restritos por peça. O corpo é um manequim geométrico neutro, sem arte final. Os movimentos são procedurais e o deslocamento global é independente dos ciclos das pernas. A grade é apenas referência visual.

```lua
local H=require('examples.humanoid')
local model=H.new({segments=16})
H.update(model,1/60,0,-1,false)
H.action(model,'jump')
local mesh,pose=H.update(model,1/60,0,0,false)
```

Todas as dez peças são conectadas em uma única superfície topologicamente fechada, verificada por Topology.inspect. A resolução segments deve ser par entre 8 e 32. As faixas de transição ainda podem dobrar, cruzar ou apresentar mudanças bruscas de forma em articulações; a conexão topológica não garante uma anatomia visualmente correta. Mãos e pés são volumes simplificados, sem dedos articulados; rosto sem detalhes. Não há IK de chão, colisão automática, física balística, root motion sincronizado, ou conservação global de volume. A textura quadriculada usa os UV tubulares; as tampas têm UV degenerado na direção longitudinal. O personagem é uma cena de integração, não um modelo de produção.

Teste: `lua tests/humanoid.lua` a partir da raiz. O teste verifica topologia das peças, limites articulares, costuras UV e 240 quadros integrados. A execução real no LÖVE deve ser verificada separadamente.

A partir de 0.20, Skin.correct limita deformações extremas das arestas após Muscle.deform e antes de Tissue.deform. h.skinReport registra o erro antes/depois desta etapa; a projeção anatômica posterior pode modificar novamente as arestas. Para comparar com o método anterior, defina h.correctSkin=false.

A partir de 0.21, o manequim usa 55 volumes anatômicos detalhados. Configure os tamanhos em H.new({anatomy={features={chest=1.2,calves=1.1}}}) ou use detailedAnatomy=false para os perfis antigos. Consulte [perfis anatômicos](anatomy_profiles.md).

A partir de 0.22, Contractile calcula o alongamento e a contração de 18 volumes musculares pelas inserções ósseas. O modo detalhado substitui os quatro abaulamentos antigos por essa deformação volumétrica; detailedAnatomy=false conserva o comportamento anterior. Consulte [Contractile](contractile.md).

A partir de 0.23, o material fat tem inércia e compressão próprias e a correção da pele aceita mobilidade regional. Veja [materiais corporais](materials.md).

A partir de 0.24, H.new aceita proportions para dimensões estruturais e N alterna três corpos de teste no Geometry Lab. Consulte [medidas estruturais](proportions.md).

A partir de 0.25, detailedHands=true habilita dez dedos articulados e 43 ossos no total. Pressione M para alternar esse modo, U/O para fechar ou abrir cada mão. Veja [mãos articuladas](hand.md).

A partir de 0.26, detailedFace=true habilita mandíbula, deformações faciais e traços de prévia; Y alterna o modo, Z aproxima, E muda expressão e Q pisca. Veja [Face](face.md).

A partir de 0.27, facialOrgans=true habilita olhos volumétricos e uma cavidade oral recuada. X alterna o modo, e H.look controla o olhar. Consulte [FacialOrgans](facial_organs.md).

A partir de 0.28, Speech oferece visemas com timestamps e relógio externo. oralDetails=true adiciona dentes e língua visuais; F2 inicia uma demonstração silenciosa. Consulte [Speech](speech.md).
