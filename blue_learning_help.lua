-- Display-only shared BLU prerequisites; never grants learning or writes settings.
local M={}
local generic="Use BLU as main job and meet the learning skill requirement. Witness the move and defeat the enemy; learning is not guaranteed. Listed level is the casting level, not a safe camp level."
local paragraphs={
    "Use BLU as your main job. Your effective Blue Magic skill must be at most 29 points below the spell's casting-level skill cap. Let the enemy use the matching move—not merely ready it.",
    "Stay alive and nearby when you or your party/alliance receive defeat credit. You need not be hit or land the final blow.",
    "Call for Help prevents learning from that defeat. Learning is not guaranteed. Listed levels are casting levels, not safe camp levels.",
}
function M.is_generic_note(note) return note==generic end
function M.draw(imgui,colors,surface)
    if imgui.CollapsingHeader('How BLU learning works##blue_learning_help:'..surface) then
        imgui.PushStyleColor(0,colors.muted)
        for _,paragraph in ipairs(paragraphs) do imgui.TextWrapped(paragraph) end
        imgui.PopStyleColor()
    end
end
return M
