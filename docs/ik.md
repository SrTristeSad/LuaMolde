# IK: cinematica inversa

IK.solve(rig,tip,target,options) posiciona a ponta de um osso em um alvo 3D no espaco global. O algoritmo usa descida por coordenadas (CCD) nos eixos Euler locais, com os limites de Rig. Ele retorna uma pose e um relatorio; nao altera o rig nem os angulos de entrada.

```lua
local lm=require('luamolde')
local pose,report=lm.IK.solve(rig,'lower',{3,8,0},{
  root='upper',tolerance=.005,iterations=100
})
local mesh=lm.Rig.deform(binding,pose)
print(report.reached,report.error)
```

root seleciona um ancestral inclusive (padrao: raiz do rig). angles fornece a pose inicial, por nome de osso; translation define a translacao global. Ossos fora da cadeia mantem seus angulos locais. iterations e o maximo de varreduras por tentativa (1-200, padrao 40); restarts permite 0-4 tentativas adicionais com sementes deterministicas (padrao 2). tolerance usa unidades do molde (padrao .001). report inclui reached, error, iterations (total de varreduras), attempts, angles e translation. Se nao convergir, retorna a melhor pose encontrada sem violar os limites. Para animacao continua, use os angulos do quadro anterior como semente; restarts=0 reduz mudancas bruscas de configuracao.

O solver nao garante otimo global, nao controla orientacao da mao/pe, nao resolve varios alvos simultaneos, nao detecta colisoes e nao fixa automaticamente os pes ao solo. reached=false significa que a tolerancia nao foi atingida, nao prova que o alvo e impossivel. A pose retornada pode alimentar Rig.deform, Muscle.update ou Tissue.update.

Teste: lua tests/ik.lua.
