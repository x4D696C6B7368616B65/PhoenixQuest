-- Small level-reference table. Requirements and planning suggestions stay separate.
-- Minimums come from reviewed Phoenix wiki/source gates. Town-only suggestions
-- are explicitly inferred planning guidance. Missing values remain unknown.
return {
    ['80:19'] = {
        name = "A Squire's Test II", minimum_level = 10,
        level_note = "Main-job requirement in the reviewed Phoenix quest script; A Squire's Test must also be completed. This is not a safe-solo recommendation.",
        source = {confidence='Explicit Phoenix source level gate; live confirmation pending'},
    },
    ['80:2'] = {
        name = 'Rosel the Armorer', recommended_solo_level = 1,
        level_note = 'Planning suggestion for a dialogue/delivery route within town. Not a server requirement; confirm the named prince.',
        source = {confidence='Planning suggestion inferred from the reviewed town-only route'},
    },
    ['80:4'] = {
        name = 'Father and Son', recommended_solo_level = 1,
        level_note = 'Planning suggestion for a dialogue route within town. Not a server requirement.',
        source = {confidence='Planning suggestion inferred from the reviewed town-only route'},
    },
    ['120:129'] = {
        name = 'Forge Your Destiny',
        minimum_level = 30,
        recommended_solo_level = nil,
        level_note = 'Minimum main-job level to start. This does not establish safe solo completion or all eligibility conditions.',
        source = {
            url = '',
            revision = '4d8106b810b0',
            page_revision = '43770',
            checked = '2026-10-18',
            confidence = 'Explicit Phoenix wiki main-job requirement',
        },
    },
    ['104:19'] = {
        name = 'Path of the Beastmaster',
        minimum_level = 30,
        recommended_solo_level = nil,
        level_note = 'Minimum main-job level to start; Save My Son is also a prerequisite. This is not a solo-safety recommendation.',
        source = {
            url = '',
            revision = '4d8106b810b0',
            page_revision = '43765',
            checked = '2026-10-18',
            confidence = 'Explicit Phoenix wiki main-job requirement',
        },
    },
    ['80:29'] = {
        name = "A Knight's Test",
        minimum_level = 30,
        recommended_solo_level = nil,
        level_note = "Minimum main-job level to start; A Squire's Test II is also a prerequisite. This is not a solo-safety recommendation.",
        source = {
            url = '',
            revision = '4d8106b810b0',
            page_revision = '43753',
            checked = '2026-10-18',
            confidence = 'Explicit Phoenix wiki main-job requirement',
        },
    },
}
