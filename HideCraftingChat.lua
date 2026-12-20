-- Craft announcements can have an empty sender. Match the localized text that
-- WoW puts in chat, including both "creates" and "creates:" messages.
local own, others = {}, {}

local function addFormat(patterns, template)
    if not template or template == "" then return end

    -- In Korean the first-person format starts with the item itself. It also
    -- matches the end of every other player's craft, so it can't identify us.
    if patterns == own and template:find("^%%s") then return end

    -- Chat can contain either a Korean particle marker or its rendered form.
    local prefix, a, b, suffix = template:match("^(.-)|1([^;]+);([^;]+);(.*)$")
    if prefix then
        addFormat(patterns, prefix .. a .. suffix)
        addFormat(patterns, prefix .. b .. suffix)
    end

    local index = 0
    local pattern = template:gsub("([().+*?^%[%]%-])", "%%%1")
    pattern = pattern:gsub("%%(%d*)%$?([sd])", function(position, kind)
        index = index + 1
        if kind == "d" then return "%d+" end
        -- The crafter is argument 1, even for numbered formats such as %1$s.
        if patterns == others and (tonumber(position) or index) == 1 then
            return "(%S+)"
        end
        return ".+"
    end)
    -- Some chat filters strip the final period before we see the line.
    if template:sub(-1) == "." then pattern = pattern .. "?" end
    patterns[#patterns + 1] = "^" .. pattern .. "$"
end

addFormat(own, TRADESKILL_LOG_FIRSTPERSON)
addFormat(own, LOOT_ITEM_CREATED_SELF)
addFormat(own, LOOT_ITEM_CREATED_SELF_MULTIPLE)
addFormat(others, TRADESKILL_LOG_THIRDPERSON)
addFormat(others, CREATED_ITEM)
addFormat(others, CREATED_ITEM_MULTIPLE)

local function isPlayer(crafter)
    local name, realm = UnitFullName("player")
    if not name then return true end
    crafter = crafter:match("|Hplayer:([^:|]+)") or crafter
    crafter = crafter:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[%[%]]", "")
    return crafter == name or (realm and crafter == name .. "-" .. realm)
end

local function hideCraft(_, _, message)
    if issecretvalue and issecretvalue(message) then return false end
    if type(message) ~= "string" then return false end

    -- Some locales use the same verb for first and third person.
    for _, pattern in ipairs(own) do
        if message:match(pattern) then return false end
    end
    for _, pattern in ipairs(others) do
        local crafter = message:match(pattern)
        if crafter then return not isPlayer(crafter) end
    end
    return false
end

ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_TRADESKILLS", hideCraft)
ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_LOOT", hideCraft)
