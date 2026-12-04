-- Narrative data gates: run with Lua 5.1: lua tests/narratives.lua <repository root>
local root = (arg and arg[1]) or "."
local ns = {db={language="es"},locale="esMX"}
local languages = {"fr","de","pt","pl","ru"}
local files = {"Stories.lua","Stories_Undead.lua","Narratives.lua","Stories_ForeverTirisfal.lua"}
for _,lang in ipairs(languages) do files[#files+1]="Narratives_"..lang..".lua" end
local function words(text) local n=0;for _ in text:gmatch("%S+") do n=n+1 end;return n end
local function nonempty(value) return type(value)=="string" and value:find("%S")~=nil end
-- A repeated key silently replaces the earlier entry, so check the source text.
local storyKeys = {}
for _,name in ipairs(files) do
    local file=assert(io.open(root.."/QuestLore/"..name,"r"))
    local keys = name:find("^Stories") and storyKeys or {}
    local number=0
    for line in file:lines() do
        number=number+1
        local key=line:match("^ns%.Stories%[(%d+)%]%s*=") or line:match("^%s*%[(%d+)%]%s*=")
            or line:match("^ns%.Narratives%[(%d+)%]%s*=") or line:match("^ns%.NarrativeTranslations%.%a+%[(%d+)%]%s*=")
        if key then
            assert(not keys[key],"duplicate quest "..key.." in "..name..":"..number.." (first at "..tostring(keys[key])..")")
            keys[key]=name..":"..number
        end
    end
    file:close()
    assert(loadfile(root.."/QuestLore/"..name))("QuestLore",ns)
end
local count=0
for id,entry in pairs(ns.Narratives) do
    count=count+1
    for _,field in ipairs({"es","en","titleEN"}) do assert(nonempty(entry[field]),"empty "..field.." for quest "..id) end
    assert(type(entry.titleES)=="string","titleES must be a string for quest "..id)
    assert(entry.es~=entry.en,"Spanish equals English for quest "..id)
    for _,field in ipairs({"es","en"}) do assert(words(entry[field])<=100,"over 100 words: quest "..id.." "..field) end
    local story=ns.Stories[id]
    assert(not story or story.text==entry.es,"Stories*.lua disagrees with Narratives.lua es for quest "..id)
end
for _,lang in ipairs(languages) do
    for id,text in pairs(ns.NarrativeTranslations[lang]) do
        assert(ns.Narratives[id],"translation without narrative: quest "..id.." "..lang)
        assert(words(text)<=100,"over 100 words: quest "..id.." "..lang)
    end
end
for id,story in pairs(ns.Stories) do
    assert(nonempty(story.text) and type(story.anchors)=="table","malformed story "..id)
    assert(story.byID or #story.anchors>0,"story without anchors or byID: "..id)
end
print("Narrative data checks passed: "..count.." quests")
