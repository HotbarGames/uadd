-- UADD - Road to Sixty: texts of its Stats and Social screens read by where they are, not only by their words
-- (2026-12-09, the owner's check of 1.24.0; the glued lines: Stats.lua). Screen.lua asks S.Cell first and S.Name last.
--   * S.Name: a bare game name in a row's field, only through the routes (ClassicUA, then UALL Forever; lessons 9,
--     20, 25, 34, 40); a route that says "wait" marks it not to be kept.
--   * S.Cell: a Social summary cell's label, its plural (U.Plural: 1, 2-4, 5+, 11-14) by the number above it.

local _, ns = ...
local U = UADD
local find, match = string.find, string.match

local S = ns.Stats
local JP = ns.JournalParts
local Key = JP.Key

-- A Social summary cell's label (Code.<hash of its English>): our forms by the number in its value above it.
local CELL = {
    ["Code.fcee81f7"] = "{гравець|гравці|гравців} з ваших груп",
    ["Code.6ce3228a"] = "{зустрінутий|зустрінуті|зустрінутих} уперше",
    ["Code.82d45a90"] = "{проходження|проходження|проходжень} підземель і рейдів",
}

-- A bare game name in a row's field (a zone in "Zones by time" or a History or Social title; a zone, an NPC or an
-- item in a record's value): through the routes, by where it is (a Button's .name, .title or .value).
local PLACE = "^%u[%a' :%-]*%a$"
local KINDS = { name = { JP.Zone }, title = { JP.Zone }, value = { JP.Zone, JP.Npc, JP.Item } }
local BAR = { JP.Item }
function S.Name(en, fs)
    local x = U.Plain(en)
    if type(x) ~= "string" or #x > 60 or not find(x, PLACE) or type(fs) ~= "table" then return nil, false end
    local okP, p = pcall(fs.GetParent, fs)
    if not okP or type(p) ~= "table" or type(rawget(p, "entry")) == "table" then return nil, false end
    local kinds
    for field, list in pairs(KINDS) do
        if rawget(p, field) == fs then kinds = list break end
    end
    -- a gear bar's item name (its Gear screen's timeline, 2026-12-21 audit; lesson 56): the bar keeps the frame on
    -- top of it as .top and this text, made on that frame, as .text
    if not kinds then
        local okG, g = pcall(p.GetParent, p)
        if okG and type(g) == "table" and rawget(g, "top") == p and rawget(g, "text") == fs then kinds = BAR end
    end
    if not kinds then return nil, false end
    JP.Unwait()
    for _, route in ipairs(kinds) do
        local okR, uk = pcall(route, x)
        if okR and type(uk) == "string" then return uk, false end
    end
    return nil, JP.Waited()
end

-- Never kept (the number changes under the same label); the value's SetText makes the label read again while ours
-- shows.
local hooked = setmetatable({}, { __mode = "k" })
local function Again(label)
    local W = ns.Screen and ns.Screen.W
    local r = W and W.Ours(label)
    if r and ns.On() then pcall(label.SetText, label, r.en) end
end
function S.Cell(en, fs)
    local x = U.Plain(en)
    if type(x) ~= "string" or #x > 40 or type(fs) ~= "table" then return nil end
    local forms = CELL[Key(x)]
    if not forms then return nil end
    local okP, p = pcall(fs.GetParent, fs)
    if not okP or type(p) ~= "table" or rawget(p, "label") ~= fs then return nil end
    local v = rawget(p, "value")
    if type(v) ~= "table" or type(v.GetText) ~= "function" then return nil end
    local okT, t = pcall(v.GetText, v)
    t = okT and type(t) == "string" and match(t, "^(%d[%d,]*)$")
    if not t then return nil end
    if not hooked[v] and type(hooksecurefunc) == "function" then
        hooked[v] = true
        hooksecurefunc(v, "SetText", ns.Guard(function() Again(fs) end))
    end
    return U.Plural(t .. " " .. forms, true):sub(#t + 2)
end
