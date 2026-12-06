-- Explicit twelve-guide schema binding. Missing/changed steps fail closed.
-- NPCs were enumerated from authored acceptance/interactions, not parsed from prose.
-- false NPC means inventory, player trading, object or a composite subquest;
-- never mark an NPC merely mentioned in a step with non-interaction objectives.
return {
 ["104:3"]={name="Save the Clock Tower",category="Jeuno",steps={
  {id="accept",zone=245,where="Derrick, H-7",npc="Derrick"},
  {id="signature-pitantimand",zone=246,where="Pitantimand",npc="Pitantimand"},
  {id="signature-teigero-bangero",zone=245,where="Teigero-Bangero",npc="Teigero-Bangero"},
  {id="signature-zauko",zone=245,where="Zauko, I-6",npc="Zauko"},
  {id="signature-baudin",zone=244,where="Baudin, G-8",npc="Baudin"},
  {id="signature-collet",zone=244,where="Collet, G-7",npc="Collet"},
  {id="signature-constance",zone=244,where="Constance",npc="Constance"},
  {id="signature-monberaux",zone=244,where="Monberaux",npc="Monberaux"},
  {id="signature-souren",zone=244,where="Souren",npc="Souren"},
  {id="signature-zuber",zone=244,where="Zuber",npc="Zuber"},
  {id="signature-radeivepart",zone=243,where="Radeivepart, H-9",npc="Radeivepart"},
  {id="complete",zone=245,where="Derrick, H-7",npc="Derrick"},
 }},
 ["104:6"]={name="A Candlelight Vigil",category="Jeuno",steps={
  {id="accept",zone=244,where="Ilumida, G-8",npc="Ilumida"},
  {id="candle-making",zone=244,where="Rouliette, H-9",npc=false},
  {id="complete",zone=244,where="Ilumida, G-8",npc="Ilumida"},
 }},
 ["104:24"]={name="Northward",category="Jeuno",steps={
  {id="accept",zone=243,where="Radeivepart, H-9",npc="Radeivepart"},
  {id="degen",zone=243,where="Inventory; available trade, auction house or synthesis",npc=false},
  {id="complete",zone=243,where="Radeivepart, H-9",npc="Radeivepart"},
 }},
 ["104:25"]={name="The Antique Collector",category="Jeuno",steps={
  {id="accept",zone=246,where="Imasuke, E-6",npc="Imasuke"},
  {id="sword",zone=246,where="Inventory; available trade or auction house",npc=false},
  {id="complete",zone=246,where="Imasuke, E-6",npc="Imasuke"},
 }},
 ["104:7"]={name="The Wonder Magic Set",category="Jeuno",steps={
  {id="accept",zone=245,where="Panta-Putta, H-10",npc="Panta-Putta"},
  {id="childs-play",zone=246,where="Karl, H-8",npc=false},
  {id="complete",zone=245,where="Panta-Putta, H-10",npc="Panta-Putta"},
 }},
 ["104:9"]={name="Your Crystal Ball",category="Jeuno",steps={
  {id="accept",zone=245,where="Kurou-Morou, I-7",npc="Kurou-Morou"},
  {id="lens",zone=111,where="Inventory; Bat Eye in Beaucedine Glacier",npc=false},
  {id="soak",zone=198,where="Rockwell, G-5, Map 1",npc=false},
  {id="sphere",zone=198,where="Rockwell, G-5, Map 1",npc=false},
  {id="complete",zone=245,where="Kurou-Morou, I-7",npc="Kurou-Morou"},
 }},
 ["104:10"]={name="Collect Tarut Cards",category="Jeuno",steps={
  {id="accept",zone=245,where="Chululu, I-8",npc="Chululu"},
  {id="cards",zone=245,where="Exchange surplus cards with other players",npc=false},
  {id="complete",zone=245,where="Chululu, I-8",npc="Chululu"},
 }},

 ["104:22"]={name="Candle Making",category="Jeuno",steps={
  {id="accept",zone=244,where="Rouliette, H-9",npc="Rouliette"},
  {id="lanolin",zone=244,where="Inventory; acquisition caution",npc=false},
  {id="complete",zone=244,where="Rouliette, H-9",npc="Rouliette"},
 }},
 ["104:23"]={name="Child's Play",category="Jeuno",steps={
  {id="accept",zone=246,where="Karl, H-8",npc="Karl"},
  {id="white-rock",zone=246,where="Inventory; available trade or auction house",npc=false},
  {id="complete",zone=246,where="Karl, H-8",npc="Karl"},
 }},
 ["104:26"]={name="Deal with Tenshodo",category="Jeuno",steps={
  {id="accept",zone=245,where="Garnev, J-7",npc="Garnev"},
  {id="mask",zone=149,where="Orcish Trooper, Davoi",npc=false},
  {id="complete",zone=245,where="Garnev, J-7",npc="Garnev"},
 }},
 ["104:0"]={name="Crest of Davoi",category="Jeuno",steps={
  {id="accept",zone=244,where="Baudin, G-8",npc="Baudin"},
  {id="meat",zone=244,where="Inventory; available trade or auction house",npc=false},
  {id="complete",zone=244,where="Baudin, G-8",npc="Baudin"},
 }},
 ["104:74"]={name="The Gobbiebag Part V",category="Jeuno",steps={
  {id="accept",zone=245,where="Bluffnix, H-9",npc="Bluffnix"},
  {id="materials",zone=245,where="Bluffnix, H-9",npc=false},
  {id="complete",zone=245,where="Bluffnix, H-9",npc="Bluffnix"},
  {id="capacity",zone=245,where="Bluffnix, H-9",npc=false},
 }},
}
