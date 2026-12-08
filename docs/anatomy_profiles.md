# Perfis anatômicos detalhados

A partir de 0.21, Anatomy.new aceita sete novos papéis: torsoDetailed, pelvisDetailed, upperArm, forearm, thigh, calf e headDetailed. Os quatro perfis antigos continuam inalterados. Os volumes elipsoidais são estimados pelas dimensões dos pontos influenciados pelo osso, conforme Anatomy.new; a orientação local +Y segue o osso e +Z deve apontar para trás.

```lua
local H=require('examples.humanoid')
local h=H.new({segments=16, anatomy={
  features={chest=1.2, abdomen=.9, shoulders=1.1, calves=1.3, fat=.8}
}})
```

Controles features: chest, abdomen, back, glutes, shoulders, arms, thighs, calves, fat, nose, cheeks e jaw. Cada multiplicador aceita .25–2 e vale 1 por padrão. Afeta os três raios dos volumes correspondentes; não altera o comprimento dos ossos nem as dimensões do molde de repouso. Os multiplicadores globais muscle e padding continuam funcionando e são cumulativos. Aplique valores conservadores: volumes aumentados podem projetar a pele para fora e provocar interseções.

O manequim ativa esses perfis por padrão e oferece detailedAnatomy=false para restaurar os perfis anteriores. São 55 volumes internos, com grupos independentes, incluindo peitorais simétricos, oblíquos, deltoides, bíceps, tríceps, glúteos, quadríceps, panturrilhas e estruturas faciais. Tissue herda os materiais existentes. Os volumes são aproximações, não músculos individualmente contraídos: a contração Muscle continua limitada aos flexores existentes. Não há uma camada física contínua de gordura, simulação de fáscia, preservação global de volume ou geração de medidas corporais automaticamente a partir de uma imagem. As bochechas e o nariz podem apenas projetar vértices existentes; não geram olhos, boca ou novos detalhes topológicos.

Teste: lua tests/anatomy_profiles.lua.
