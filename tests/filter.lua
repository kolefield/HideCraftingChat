-- Run from the addon directory with lua tests/filter.lua.
local filters = {}
ChatFrameUtil = {
    AddMessageEventFilter = function(event, callback)
        assert(not filters[event], "duplicate filter for " .. event)
        filters[event] = callback
    end,
}
function UnitFullName(unit)
    assert(unit == "player")
    return "Ari", "MyRealm"
end
function issecretvalue(value)
    return value == "Bo creates [Secret]."
end

local function loadFilters()
    filters = {}
    dofile("HideCraftingChat.lua")
    assert(filters.CHAT_MSG_LOOT and filters.CHAT_MSG_TRADESKILLS)
end

local function check(hidden, text, sender)
    for event, filter in pairs(filters) do
        assert(event == "CHAT_MSG_TRADESKILLS" or event == "CHAT_MSG_LOOT")
        local discard, replacement = filter({}, event, text, sender)
        assert(discard == hidden and replacement == nil, event .. " " .. tostring(text))
    end
end

TRADESKILL_LOG_FIRSTPERSON = "You create %s."
LOOT_ITEM_CREATED_SELF = "You create: %s."
LOOT_ITEM_CREATED_SELF_MULTIPLE = "You create: %sx%d."
TRADESKILL_LOG_THIRDPERSON = "%s creates %s."
CREATED_ITEM = "%s creates: %s."
CREATED_ITEM_MULTIPLE = "%s creates: %sx%d."
loadFilters()
local item = "|cff1eff00|Hitem:118::::::::|h[Minor Healing Potion]|h|r"
check(true, "Bo creates [Potion]")
check(true, "Bo creates: " .. item .. "x3.", "")
check(true, "Ari-OtherRealm creates " .. item .. ".", "Ari-OtherRealm")
check(true, "|Hplayer:Bo:1|h[Bo]|h creates: " .. item .. ".", "Bo")
check(false, "You create " .. item .. ".", "")
check(false, "You create: " .. item .. "x2.", "Ari-MyRealm")
check(false, "Ari creates [Potion].")
check(false, "|Hplayer:Ari-MyRealm:1|h[Ari]|h creates [Potion].")
check(false, "Bo receives loot: " .. item .. ".", "Bo")
check(false, "You receive loot: [Something that creates sparks].")
check(false, "Your skill in Alchemy has increased to 150.")
check(false, "Bo creates [Secret].")
check(false, nil)

TRADESKILL_LOG_FIRSTPERSON = "Ihr erschafft %1$s."
TRADESKILL_LOG_THIRDPERSON = "%1$s erschafft %2$s."
loadFilters()
check(false, "Ihr erschafft [Trank].")
check(true, "Bo erschafft [Trank].")

TRADESKILL_LOG_FIRSTPERSON = "%s|1을;를; 만들었습니다."
TRADESKILL_LOG_THIRDPERSON = "%s|1이;가; %s|1을;를; 만들었습니다."
loadFilters()
check(false, "[물약]을 만들었습니다.")
check(true, "Bo가 [물약]을 만들었습니다.")
check(true, "Bo|1이;가; [물약]|1을;를; 만들었습니다.")
print("HideCraftingChat tests passed")
