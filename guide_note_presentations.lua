-- Editorial display mappings of existing guide text, not new game rules.
-- Exact matches fail open to the original text if guide content later changes.
-- The UI retains every original in its full notes / original-step disclosure.
local M={}
local display={
    ['THF main job; AF2_QUEST_LEVEL or higher (pinned default50)']=
        'THF main job, Lv50+ by default (server setting may differ)',
    ['Prerequisites: The Tenshodo Showdown complete; THF main job; AF2_QUEST_LEVEL or higher (pinned default50). Speak to Nanaa Mihgo and accept the scene option1 for Gang Whereabouts Note and two Forged Envelopes. Consort conversations are optional.']=
        'Complete The Tenshodo Showdown first. Use THF main, Lv50+ by default (server setting may differ). Speak to Nanaa Mihgo and choose to accept her request. Receive Gang Whereabouts Note and two Forged Envelopes. Talking to her consorts is optional.',
}

function M.text(value)
    if type(value)~='string' then return value end
    if display[value] then return display[value] end
    -- Literal identifier glossary only: retain the entire surrounding sentence,
    -- numeric defaults and deployment uncertainty, without inferring predicates.
    local words={
        GIL_RATE='server gil multiplier',EXP_RATE='server EXP multiplier',
        AF1_QUEST_LEVEL='server-configured first artifact quest level',
        AF2_QUEST_LEVEL='server-configured second artifact quest level',
        AF3_QUEST_LEVEL='server-configured third artifact quest level',
        SUBJOB_QUEST_LEVEL='server-configured support-job level',
        ADVANCED_JOB_LEVEL='server-configured advanced-job level',
    }
    return (value:gsub('%f[%w_]([A-Z][A-Z0-9_]*)%f[^%w_]',function(token)return words[token] or token end))
end

function M.action(value)
    if value=='Prerequisites: The Tenshodo Showdown complete; THF main job; AF2_QUEST_LEVEL or higher (pinned default50). Speak to Nanaa Mihgo and accept the scene option1 for Gang Whereabouts Note and two Forged Envelopes. Consort conversations are optional.' then
        return 'Speak to Nanaa Mihgo and choose to accept her request. Receive Gang Whereabouts Note and two Forged Envelopes. Talking to her consorts is optional.'
    end
    return M.text(value)
end

function M.changed(value)
    return type(value)=='string' and M.text(value)~=value
end

-- A small reviewed set of guide-wide hazards belongs beside the actual action,
-- not only inside the guide-wide notes. Match both the original note and stable
-- step IDs. This does not alter the guide, checklist or evidence model.
local trial_steps={step2=true,step3=true}
local promotions={
    ['96:70']={
        {steps={step2=true},original='Tower locations qm2–qm7: (196.830,31.300,206.078), (417.121,15.598,-137.466), (129.587,-0.600,-235.525), (-117.713,15.237,45.929), (363.481,23.600,6.335), (-193.869,15.400,276.837). Terrain access to each not live-validated.',text='Tower locations: expand Route notes. Tower access is not live-validated.'},
        {steps={step2=true,step4=true},original='The two envelope branches use separate key-item/progress tracking and can be completed in either order.',text='Complete the two envelope branches in either order.'},
        {steps={step5=true,step6=true},original='Stealth/terrain routing through Dangruf geysers and northwest North Gustaberg is reference-level; no safe solo claim.',text='Dangruf geyser and northwest North Gustaberg routes are unverified; safe solo travel is not guaranteed.'},
    },
    ['96:85']={steps=trial_steps,original='Do not choose option3 in reminder event662 unless intentionally abandoning the quest; it deletes quest and training/map key items.',text='Avoid the cancel option: it abandons the quest and removes your training/map key items.'},
    ['96:86']={steps=trial_steps,original='Reminder event579 option1 replaces a missing trial weapon; option3 abandons the quest and deletes training/map key items.',text='Avoid the cancel option: it abandons the quest and removes your training/map key items.'},
    ['96:87']={steps=trial_steps,original='Reminder event446 option1 replaces a missing trial weapon; option3 abandons the quest and deletes training/map key items.',text='Avoid the cancel option: it abandons the quest and removes your training/map key items.'},
    ['112:20']={steps={step3=true},original='Finish the normal matching reward selection (event 52 options 1/2/3 for 881/874/864). The callback marks completion and sets its wait before validating the option; an unexpected/cancel option can consume the daily opportunity without payout or item consumption.',text='Choose the matching reward. Canceling or choosing an unexpected option can use your daily opportunity without paying you.'},
    ['128:6']={steps={travel=true,key=true,irongates=true,ship=true,talacca=true},original='Sneak and Invisible do not hide you from true-sight imps. A level-30 character may need an escort.',text='Sneak and Invisible do not hide you from true-sight imps. A level-30 character may need an escort.'},
}
for _,key in ipairs({'80:98','80:99','80:102'}) do
    promotions[key]={steps=trial_steps,original='Trial can be cancelled during dialogue; avoid cancellation when requesting a replacement weapon. Normal completed quest has no repeat reward path.',text='Avoid canceling the trial when requesting a replacement weapon.'}
end
for _,key in ipairs({'120:146','120:147'}) do
    promotions[key]={steps=trial_steps,original='Before weapon handover, continuation option 2 cancels this quest and removes the training guide/map. Avoid cancellation unless intended. It leaves the weapon held. Other finish options can replace a missing weapon; replacement does not promise to preserve lost-weapon points.',text='Avoid canceling before weapon handover: it removes your training guide/map. Replacing a lost weapon may not preserve its points.'}
end

function M.for_step(guide,key,step_id)
    local entries=promotions[key]
    if not entries then return {} end
    if entries.steps then entries={entries} end
    local out={}
    for _,entry in ipairs(entries) do
        if entry.steps[step_id] then
            for _,value in ipairs(guide.warnings or {}) do
                if value==entry.original then out[#out+1]=entry.text;break end
            end
        end
    end
    return out
end

return M
