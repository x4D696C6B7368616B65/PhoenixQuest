-- Static starter references from pinned Phoenix quest handlers at
-- 21dff3a01128c1905fd794ae667429beeae30cb4. Map grids are walkthrough references.
-- These are city-area starts, never claims that an outdoor NPC is inside a Mog House.
return {
 ['88:12']={zone=235,area='Bastok Markets',npc='Salimah',grid='L-8',repeatable=true,prerequisites='Speak to Salimah to accept. No fame or level gate is specified in the reviewed start handler. Zone before repeating; choose one food alternative.'},
 ['88:13']={zone=235,area='Bastok Markets',npc='Michea',grid='F-10',repeatable=true,prerequisites='Speak to Michea to accept. Repeats require Bastok fame exactly 1 and zoning after the prior completion; a completed journal alone does not establish repeat eligibility.'},
 ['88:14']={zone=235,area='Bastok Markets',npc='Aquillina',grid='K-9',repeatable=true,prerequisites='Trade four Flint Stones together; speaking first is optional. Her shared oven cooldown can block the trade. Confirm the response before expecting a reward.'},
 ['88:15']={zone=237,area='Metalworks',npc='Hungry Wolf',grid='G-9',repeatable=true,prerequisites='Speak to Hungry Wolf to accept. Cooking timing is configuration-dependent; follow the guide branch. Repeated sausage deliveries are supported.'},
 ['88:16']={zone=235,area='Bastok Markets',npc='Arawn',grid='J-10',repeatable=false,prerequisites='Speak to Arawn to receive the Stamp Sheet before collecting stamps. No fame or level gate is specified in the reviewed start handler.'},
 ['88:17']={zone=236,area='Port Bastok',npc='Qiji',grid='I-7',repeatable=false,prerequisites='Requires Bastok fame 2. Speak to Qiji at the docks and accept before delivering a Brass Hairpin.'},
 ['88:18']={zone=236,area='Port Bastok',npc='Romilda',grid='I-7',repeatable=false,prerequisites='Requires Forever to Hold completed and Bastok fame 3. Speak to Romilda to accept; ordinary introductory dialogue is not acceptance.'},
 ['88:19']={zone=234,area='Bastok Mines',npc='Pavvke',grid='I-7',repeatable=true,prerequisites='Requires Bastok fame 2 for the initial request. Speak to Pavvke before the first trade. Repeated deliveries are supported; check the current dialogue.'},
 ['88:20']={zone=234,area='Bastok Mines',npc='Detzo',grid='I-6',repeatable=false,prerequisites='Requires Bastok fame 3. Speak to Detzo and accept the request to borrow a Mythril Sallet.'},
 ['88:21']={zone=235,area='Bastok Markets',npc='Nbu Latteh',grid='J-9',repeatable=true,prerequisites='Speak to Nbu Latteh with room for the Fire Crystal. Initial acceptance has no fame or level gate in the reviewed handler. Repeats require fame exactly 1, zoning and the appropriate quest-progress state.'},
 ['88:22']={zone=235,area='Bastok Markets',npc='Nbu Latteh',grid='J-9',repeatable=false,prerequisites='Requires Mom, the Adventurer? completed, its zone gate cleared, and Bastok fame 2. Speak to Nbu Latteh again to accept.'},
 ['88:23']={zone=236,area='Port Bastok',npc='Evi',grid='H-6',repeatable=false,prerequisites='Requires Bastok fame 2. Finish Evi’s introductory scene, then speak again to accept. Rafaela is not a required start gate in the reviewed quest handler.'},
 ['88:24']={zone=237,area='Metalworks',npc='Baldric',grid='G-9',repeatable=true,prerequisites='Requires Bastok fame 2. Speak to Baldric at the lower-level Darksteel Forge. Zone before repeating.'},
 ['88:26']={zone=237,area='Metalworks',npc='Cid',grid='H-8',repeatable=false,prerequisites='Requires Bastok fame 4. Speak to Cid in his laboratory to accept; the later restaurant visit is not the starting NPC.'},
 ['88:29']={zone=235,area='Bastok Markets',npc='Michea',grid='F-10',repeatable=false,after=13,fame=2,prerequisites='Bastok fame 2 · The Elvaan Goldsmith completed · Bring a Silver Ingot.'},
 ['88:30']={zone=235,area='Bastok Markets',npc='Gwill',grid='E-11',repeatable=false,after=29,fame=3,prerequisites='Bastok fame 3 · Father Figure completed · Bring Cinnamon and leave one bag slot.'},
 ['88:27']={zone=236,area='Port Bastok',npc='Hilda',grid='E-6',repeatable=false,prerequisites='Requires Cid’s Secret completed and Bastok fame 5. Speak to Hilda at the Steaming Sheep Restaurant and agree to help.'},
}
