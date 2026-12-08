# Face — expressões experimentais

H.new({detailedFace=true}) adiciona uma mandíbula articulada e aumenta a resolução longitudinal da cabeça. A resolução radial padrão passa para 24 (32 se detailedHands também estiver ativo). Face.weights redistribui parte do peso do osso head para jaw na região inferior anterior, por ID físico. Face.new prepara deformações locais e amostras baricêntricas dos traços faciais na superfície de repouso.

```lua
local H=require('examples.humanoid')
local h=H.new({detailedFace=true,detailedHands=true})
H.expression(h,'smile')
H.faceControls(h,{blinkL=1,blinkR=0})
H.update(h,1/60,0,0,false)
H.expression(h,'O')
```

Controles 0–1: jaw, smile, frown, pucker, blinkL, blinkR, browL, browR, scowl. H.faceControls altera somente os controles informados. H.expression substitui o conjunto de alvos por neutral, smile, sad, angry, surprised, A, E, I, O, U ou M. Os últimos seis são poses labiais aproximadas, não fonemas sincronizados a áudio. Face.update suaviza os controles; dt=nil aplica imediatamente. Face.angles gera o ângulo da mandíbula; Face.deform aplica deslocamentos localizados após Tissue.deform. Os deslocamentos podem alterar o contato com volumes internos; não existe garantia de não penetração.

Face.strokes calcula olhos, pupilas, sobrancelhas, nariz e contorno da boca a partir dos triângulos deformados. São traços de prévia, não órgãos, dentes, língua, cavidades ou texturas finais. Face.draw desenha apenas na vista frontal aproximada, sem oclusão por pixel. O piscar comprime a região das pálpebras, não fecha uma abertura ocular real. A boca não se abre topologicamente. As expressões são heurísticas e não possuem controle de músculos faciais individual. O modo antigo permanece disponível.

Geometry Lab: Y alterna o modo facial, Z aproxima o rosto, E percorre expressões e Q alterna o piscar. Y reconstrói o personagem e reinicia o estado. Para usar mãos e rosto juntos, ative M e Y. Teste: lua tests/face.lua. A renderização em LÖVE precisa ser verificada separadamente.
