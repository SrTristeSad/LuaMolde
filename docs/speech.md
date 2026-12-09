# Speech — visemas e estruturas orais experimentais

Speech.clip(events,duration) recebe eventos estritamente crescentes em segundos, antes do fim do clipe. Visemas: REST, M, A, E, I, O, U, F, L, S, CH, K. O módulo interpola quatro controles (jaw, pucker, smile, tongue) e acrescenta uma pose de repouso no fim. Se o primeiro evento não começa em zero, acrescenta repouso no início. Speech.sample permite amostragem aleatória; Speech.player, seek e update mantêm estados independentes.

```lua
local lm=require('luamolde')
local H=require('examples.humanoid')
local h=H.new({oralDetails=true})
local clip=lm.Speech.clip({
  {time=0,viseme='M'},
  {time=.12,viseme='A'},
  {time=.4,viseme='L'},
  {time=.6,viseme='O'}
},.9)
H.expression(h,'smile')
H.speak(h,clip)
-- Se houver áudio externo, use o relógio real do áudio a cada frame:
-- H.speechTime(h,source:tell('seconds'))
H.update(h,1/60,0,0,false)
local renderMesh=H.visualMesh(h)
```

H.speak inicia o relógio interno. H.speechTime seleciona o relógio externo e congela o avanço automático; atualize o tempo a cada frame. Ao fim ou em H.stopSpeech, o controle retorna à expressão de base. A fala substitui jaw/pucker durante o clipe e combina smile pelo maior valor; piscar, sobrancelhas, scowl e frown permanecem sob a expressão de base. O filtro facial existente suaviza a resposta, de modo que os movimentos não são exatamente instantâneos nos timestamps.

oralDetails=true implica facialOrgans e detailedFace. Acrescenta seis formas dentárias superiores, seis inferiores e uma língua elipsoidal na malha exclusivamente visual quando jaw>=.16; as posições são estimadas pela abertura atual da boca. O visema L eleva e avança a língua. Não são arcadas anatômicas completas, gengivas ou dentes com rig individual. Não há colisão bucal, garantia de oclusão ou sincronização automática a partir de áudio/texto. A biblioteca não sintetiza voz nem extrai fonemas: um aplicativo ou TTS deve fornecer os timestamps. F2 no Geometry Lab inicia/para uma sequência silenciosa; X habilita também os detalhes orais. O modo antigo permanece compatível. A execução gráfica precisa de validação em LÖVE.

Teste: lua tests/speech.lua.
