-- UADD - BigWigs: a boss page's labels that are game names or glued from parts, and the role icons after them.
-- Gui.lua asks these only for a text inside a window of ours, never an open list's rows (lesson 13) but a boss's
-- (Rows.Boss). Lesson 106.

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

local Rows = {}
ns.Rows = Rows
local weak = { __mode = "k" }

-- A label that is a game name alone (a boss page's spell, a boss, a zone: a tree label of the boss tabs, the instance
-- a boss module is in): ClassicUA's, then UALL Forever's word, through the core's routes (lessons 9, 20, 25), the
-- whole label one name (never cut into parts), icons at its ends kept. A name not known yet ("wait") or no source:
-- nil, the English stays, never kept for this text (lesson 40); the core's memo keeps its misses, so a text asked
-- again costs one look-up. A description (sentences) is no name: it stays English.
-- NO_WORD (lesson 9): BigWigs' own words a source knows only in another sense, by the hash of the English (all rights
-- reserved): they stay English, never the source's word.
local KINDS, WHOLE = { "spell", "npc", "zone" }, { whole = true }
local NO_WORD = {
    ["1b61271e"] = "the boss tabs' list header, the server's name (UALL Forever has the word only as an adverb)",
}
function Rows.Name(en)
    local head, core, tail = "", en, ""
    if find(en, "|", 1, true) then head, core, tail = ns.Words.Peel(en) end
    if NO_WORD[U.Hash(core)] then return nil end
    local uk, wait = U.NameText(core, KINDS, WHOLE)
    if uk then return head .. uk .. tail end
    return nil, wait
end

-- An open list's row that is a boss's name (the boss-select dropdown of the raid and dungeon tabs, lesson 13 again):
-- known by where it comes from, never by what it says. Its AceGUI item (the row's frame's `obj`) holds a list key
-- that is a boss module's key in BigWigs, and the row's English is that module's displayName, as BigWigs lists it. Then
-- the row asks Rows.Name, like the chosen boss on the dropdown's button. A player's name (a profile) is no boss module's
-- key: it stays as typed. Read only: the key, the item and the module are never changed (BigWigs selects by the key).
function Rows.Boss(fs, en)
    if type(U.NameText) ~= "function" or type(en) ~= "string" then return false end
    local ok, f = pcall(fs.GetParent, fs)
    local item = ok and type(f) == "table" and rawget(f, "obj")
    if type(item) ~= "table" or rawget(item, "text") ~= fs then return false end
    local data = rawget(item, "userdata")
    local key = type(data) == "table" and rawget(data, "value")
    local core = rawget(_G, "BigWigs")
    if type(key) ~= "string" or type(core) ~= "table" then return false end
    local okM, m = pcall(core.GetBossModule, core, key, true)
    return okM and type(m) == "table" and rawget(m, "displayName") == en or false
end

-- One part of a boss page's label: ours (its common words), a game name, or a part with no letters ("+3") as it is.
-- nil: that part stays English, and so does the whole label (no half lines, lesson 6).
local function Part(s)
    if not find(s, "%a") then return s end
    local uk = ns.Words.Text(s)
    if uk then return uk end
    if type(U.NameText) ~= "function" then return nil end
    local name, wait = Rows.Name(s)
    return name, wait or ns.Words.Waited()
end

-- An ability row's label: the ability's name, then its short name or note in one colour in brackets
-- ("<name> (|c........<word>|r)", ", +2" after the word when it has more), as the boss page glues them. Each part is
-- asked alone (plain finds, no lazy patterns over the line: lesson 22); one part unknown, the whole label English.
-- Returns ours, or nil and whether a part's name is not known yet.
function Rows.Tagged(en)
    if sub(en, -3) ~= "|r)" then return nil end
    local a = find(en, " (|c", 1, true)
    if not a or a + 13 > #en - 3 then return nil end
    local name, colour, tag = sub(en, 1, a - 1), sub(en, a + 2, a + 11), sub(en, a + 12, -4)
    local more = ""
    local m = find(tag, ", +", 1, true)
    if m and not find(sub(tag, m + 3), "%D") and m + 3 <= #tag then more, tag = sub(tag, m), sub(tag, 1, m - 1) end
    if name == "" or tag == "" then return nil end
    local nameUk, wait = Part(name)
    if not nameUk then return nil, wait end
    local tagUk, wait2 = Part(tag)
    if not tagUk then return nil, wait2 end
    return nameUk .. " (" .. colour .. tagUk .. more .. "|r)"
end

-- BigWigs puts an ability row's role icons right after its label, measured once on the English it set (the label's
-- width + 5). Ours is wider: the icons would sit over its letters. Each time the label's text or font changes (ours
-- drawn, then our font on it; the English back, then its font) the first icon goes after the text drawn now, as
-- BigWigs places it.
local placed = setmetatable({}, weak)    -- a CheckBox label FontString we hooked -> its widget's frame (false: not one)
local function Place(fs)
    local f = placed[fs]
    local w = type(f) == "table" and rawget(f, "obj")
    if type(w) ~= "table" or rawget(w, "text") ~= fs or type(w.GetUserData) ~= "function" then return end
    local icons = w:GetUserData("icons")
    local first = type(icons) == "table" and icons[1]
    if type(first) ~= "table" or type(first.SetPoint) ~= "function" then return end
    first:ClearAllPoints()
    first:SetPoint("LEFT", fs, "LEFT", fs:GetStringWidth() + 5, 0)
end
local PlaceSafe = ns.Guard(Place)       -- not U.Safe (lesson 19): the English's icons go back after an off too
local PLACE_ON = { "SetText", "SetFont", "SetFontObject" }
-- A text inside a window of ours: a CheckBox's label gets the hooks once (the hooks stay with a pooled widget; Place
-- looks at its icons each time).
function Rows.Watch(fs)
    if placed[fs] ~= nil then return end
    local ok, f = pcall(fs.GetParent, fs)
    local w = ok and type(f) == "table" and rawget(f, "obj")
    if type(w) ~= "table" or rawget(w, "type") ~= "CheckBox" or rawget(w, "text") ~= fs then placed[fs] = false return end
    placed[fs] = f
    for _, m in ipairs(PLACE_ON) do
        if type(fs[m]) == "function" then hooksecurefunc(fs, m, PlaceSafe) end
    end
end
