-- Preserve existing Olduum IDs and all unrelated travel guides.
return function(guides)
    local g=assert(guides['128:2'],'Olduum guide missing')
    g.source={
        url='https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/ahtUrhgan/Olduum.lua',
        revision='21dff3a01128c1905fd794ae667429beeae30cb4',checked='2026-10-24',
        confidence='Pinned public quest/helper handlers and NPC data; deployment and gameplay unverified',
        note='Excavation scene start is not receipt: success grants a device only when the scene finishes. Device ownership proves recovery, not delivery. Completion follows successful Lightning Band delivery; the later Olduum Ring exchange remains separate.',
    }
    g.prerequisites={'Reach Aht Urhgan Whitegate.','For excavation: reach Aydeewa Subterrane and bring Pickaxes.','For the reward: leave room in Inventory for Lightning Band.'}
    g.requirements={{id=605,name='Pickaxe',count=1,required_until='excavate',note='Bring spares; each excavation attempt consumes one, including failed attempts.'}}
    g.warnings={'Finished excavation attempts consume a Pickaxe, including failures.','An owned Olduum Ring blocks excavation.','Olduum ends with Lightning Band; the Leypoint ring exchange is separate.'}
    for _,s in ipairs(g.steps)do
        if s.id=='accept'then
            s.title='Receive Dkhaaya’s research journal'
            s.text='Talk to Dkhaaya and finish the opening conversation for his Research Journal. No Pickaxe is needed for this conversation.'
            s.complete_when='Dkhaaya’s research journal has been received.'
        elseif s.id=='excavate'then
            s.text='Trade one Pickaxe to the quest Excavation Site and finish the scene. Repeat until Key Items shows Electrocell, Electropot or Electrolocomotive. One device is enough.'
        elseif s.id=='return'then
            s.text='Talk to Dkhaaya with the device and room in Inventory. Finish the reward conversation for Lightning Band. If full, make room and talk again; the device is retained.'
        end
    end
end
