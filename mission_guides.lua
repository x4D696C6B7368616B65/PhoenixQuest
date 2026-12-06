-- Human-authored route checkpoints. Provenance and open checks live in notes/.
local G={}
for _,name in ipairs({'cities','zilart','cop','toau'}) do
    for key,guide in pairs(require('mission_guides_'..name)) do G[key]=guide end
end
return G
