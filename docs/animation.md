# Animation

Clipes em segundos, com rotacoes locais em graus e translacao global. Cada quadro e uma pose completa: ossos ou translacao omitidos usam zero. Os limites de Rig sao aplicados na criacao do clipe. A interpolacao e por componente Euler (nao quaternion), com easing linear, smooth ou step no quadro de origem. Clipes em loop devem terminar na mesma pose inicial para evitar saltos. O tempo final exato de um loop retorna ao inicio.

```lua
local A=lm.Animation
local clip=A.clip(rig,{
  {time=0},
  {time=.5,angles={lower={0,0,90}},easing='smooth'},
  {time=1}
},{loop=true})
local player=A.player(clip)
local pose=A.update(player,1/60)
local mesh=lm.Rig.deform(binding,pose)
-- A.play(player,otherClip,.2) inicia uma transicao suave de 0.2 s.
```

A.sample retorna angles e translation. A.player cria estado independente; rate controla velocidade nao negativa e paused interrompe o relogio e a transicao. A.play reinicia o clipe e opcionalmente mistura a pose atual congelada com o destino, inclusive ao interromper outra transicao. A.update retorna pose e amostra. A.deform(player,dt,binding,options) atualiza pose e pele; options.muscle e options.tissue recebem {model,state} e entradas opcionais overrides/inputs. Alternativamente options.anatomy recebe um modelo estatico. Tissue tem prioridade sobre Anatomy, pois ja inclui a projecao. Quando usar Tissue, dt deve ser <=0.25; pause interrompe a animacao, mas nao a simulacao dos tecidos.

Ainda nao inclui locomocao pronta, IK, eventos, mistura por camadas, retargeting, editor ou renderizador. Execute lua tests/animation.lua.
