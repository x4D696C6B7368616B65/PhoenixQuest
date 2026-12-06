-- Data-only existing-guide correction. No new keys, checkpoints or game hooks.
return function(guides)
    local g = assert(guides['112:29'], 'existing mannequin guide required')
    local ids = {'accept','catalogue','diagrams','collect-parts','trade-parts','assembly-wait','reward'}
    assert(#g.steps == #ids, 'review current checkpoint layout before applying')
    for i,id in ipairs(ids) do assert(g.steps[i].id == id, 'stable checkpoint IDs differ') end
    g.steps[6].text = 'The pinned pre-SOA era module sets collection for the next real JST midnight after the five-part trade; equality at the stored deadline qualifies. Without that override, the base handler waits 60 real seconds. Deployed module selection is unverified. Talk to Fyi Chalmwoh again: event 310 means wait, and event 311 means ready. No zoning requirement appears in this check.'
    g.steps[6].warnings = {'The source distinction is resolved: era-module midnight versus base 60 seconds. This does not verify which branch the live deployment enables.'}
    g.steps[7].text = 'Make at least one Inventory slot available and speak to Fyi Chalmwoh. Collection is rejected if you already own the matching race/gender mannequin. Full inventory or the already-owned check leaves the quest accepted, so resolve that condition and return. Verify actual receipt: the handler completes the quest before addItem, so an unexpected item-delivery failure after the checks is not safely retryable through this quest.'
    g.steps[7].warnings = {'A completed journal or item-obtained message alone does not prove the furnishing was delivered. Check Inventory.'}
    g.source = {
        url = 'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/scripts/quests/otherAreas/Its_Raining_Mannequins.lua',
        revision = '21dff3a01128c1905fd794ae667429beeae30cb4',
        checked = '2026-10-22',
        confidence = 'Pinned quest/helper and actual era-module override tested with mocked engine; no live game verification',
        additional_urls = {'https://github.com/phoenixffxi/Phoenix/blob/21dff3a01128c1905fd794ae667429beeae30cb4/modules/era/lua/quests/otherareas/its_raining_mannequins.lua'},
        note = 'Preserves all seven stable checkpoint IDs. Base 60-second and pre-SOA next-JST-midnight waits tested at equality boundaries; full, duplicate and unexpected addItem failure branches tested. Deployed module selection remains unknown.'
    }
    return guides
end
