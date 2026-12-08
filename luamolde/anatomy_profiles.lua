-- Normalized ellipsoid templates. Local +Y follows the bone; +Z is the back hint.
-- Each rule: name, material, center as fraction of half-extents, radii as
-- fraction of half-extents, optional independent feature scale.
local P={}
P.profiles={
  torsoDetailed={
    {'frame','rigid',{0,.15,.12},{.54,.78,.42}},
    {'pectoralL','muscle',{-.43,.48,-.38},{.49,.33,.43},'chest'},
    {'pectoralR','muscle',{.43,.48,-.38},{.49,.33,.43},'chest'},
    {'abdomen','muscle',{0,-.38,-.30},{.63,.46,.50},'abdomen'},
    {'obliqueL','muscle',{-.64,-.30,0},{.29,.52,.62},'abdomen'},
    {'obliqueR','muscle',{.64,-.30,0},{.29,.52,.62},'abdomen'},
    {'back','muscle',{0,.08,.40},{.70,.72,.43},'back'},
    {'subcutaneous','soft',{0,0,0},{.88,.84,.86},'fat'}
  },
  pelvisDetailed={
    {'frame','rigid',{0,.05,0},{.58,.65,.50}},
    {'gluteL','muscle',{-.42,-.10,.42},{.48,.64,.46},'glutes'},
    {'gluteR','muscle',{.42,-.10,.42},{.48,.64,.46},'glutes'},
    {'padding','soft',{0,0,0},{.88,.84,.86},'fat'}
  },
  upperArm={
    {'core','rigid',{0,0,0},{.27,.94,.27}},
    {'deltoid','muscle',{0,-.65,0},{.80,.31,.80},'shoulders'},
    {'biceps','muscle',{0,.02,-.34},{.65,.53,.55},'arms'},
    {'triceps','muscle',{0,.02,.30},{.65,.65,.53},'arms'},
    {'padding','soft',{0,0,0},{.83,.82,.83},'fat'}
  },
  forearm={
    {'core','rigid',{0,0,0},{.30,.94,.30}},
    {'flexors','muscle',{0,-.15,-.23},{.70,.64,.60},'arms'},
    {'extensors','muscle',{0,-.10,.28},{.63,.61,.55},'arms'},
    {'padding','soft',{0,0,0},{.80,.81,.80},'fat'}
  },
  thigh={
    {'core','rigid',{0,0,0},{.28,.94,.28}},
    {'quadriceps','muscle',{0,-.10,-.30},{.73,.70,.58},'thighs'},
    {'hamstrings','muscle',{0,.02,.32},{.69,.68,.55},'thighs'},
    {'padding','soft',{0,0,0},{.86,.84,.86},'fat'}
  },
  calf={
    {'core','rigid',{0,0,-.12},{.30,.95,.30}},
    {'gastrocnemiusL','muscle',{-.29,-.30,.30},{.48,.48,.58},'calves'},
    {'gastrocnemiusR','muscle',{.29,-.30,.30},{.48,.48,.58},'calves'},
    {'soleus','muscle',{0,.20,.22},{.60,.53,.56},'calves'},
    {'padding','soft',{0,0,0},{.80,.80,.82},'fat'}
  },
  headDetailed={
    {'skull','rigid',{0,.12,.08},{.80,.78,.73}},
    {'nose','cartilage',{0,-.08,-.76},{.16,.22,.24},'nose'},
    {'cheekL','soft',{-.45,-.28,-.48},{.32,.28,.37},'cheeks'},
    {'cheekR','soft',{.45,-.28,-.48},{.32,.28,.37},'cheeks'},
    {'chin','rigid',{0,-.60,-.12},{.38,.27,.53}},
    {'jawL','muscle',{-.53,-.39,.02},{.27,.35,.52},'jaw'},
    {'jawR','muscle',{.53,-.39,.02},{.27,.35,.52},'jaw'}
  }
}
P.features={}
for _,rules in pairs(P.profiles) do
  for _,r in ipairs(rules) do if r[5] then P.features[r[5]]=true end end
end
return P
