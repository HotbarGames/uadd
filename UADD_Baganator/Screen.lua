-- UADD - Baganator: its windows, walked by the core walker (U.Walk): each text of theirs that is a whole text of ours
-- shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours still shows
-- (lesson 23).
--   * Its windows are made at PLAYER_LOGIN (after our ADDON_LOADED) and carry the skin's key in their names, so the
--     roots are its window names joined with each skin key, read when a walk starts; a frame it makes later by its
--     name prefix ("Baganator": its options window, its dialogs, the welcome and search help) starts a walk again
--     (U.Walk's new-frame fan, lesson 89). Its Settings page is a nameless canvas: found through the game's Settings.
--   * Its options window compares a checkbox's shown text with its own English once, while it builds itself
--     (CustomiseDialog/Main.lua, the reset button's anchor). The whole build runs inside its CreateFrame call and a
--     walk runs only on a later frame (W.Later: C_Timer.After), so that compare always sees its English. While the
--     window is still being made (no tabs yet) the walk skips it, so no order of calls can show ours too early.
--   * Category headers glue a colour code and a count onto a name (Words.lua W.Header): our name, the rest kept.
--   * Its item buttons (BGR*: counts, item levels, short corner marks that stay English) are never walked: hundreds
--     of buttons with no text of ours (lesson 84). Its tab buttons (BGR...TabButton) are.
--   * The player's own names (lesson 13): Words.lua W.Player, by Baganator's saved data. A text box: only its
--     hint (put in anew at each show), never the typed text (lesson 44).
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD
local find, sub = string.find, string.sub

local S = {}
ns.Screen = S

-- Window names; each is joined with a skin key (code ids of its skins, not words).
local WINDOWS = {
    "Baganator_SingleViewBackpackViewFrame", "Baganator_CategoryViewBackpackViewFrame",
    "Baganator_SingleViewBankViewFrame", "Baganator_CategoryViewBankViewFrame",
    "Baganator_SingleViewGuildViewFrame", "Baganator_CharacterSelectFrame", "Baganator_CurrencyPanelFrame",
    "BaganatorCustomiseDialogFrame",
}
local SKINS = { "blizzard", "blizzard_black", "dark", "elvui", "gw2_ui", "ndui", "ellesmereui" }
local FIXED = { "Baganator_SearchHelpFrame", "Baganator_WelcomeFrame", "BaganatorCustomiseDialogImportDialog" }
-- Its own dialogs: "BaganatorDialog" .. one counter for every kind and skin (Core/Dialogs.lua), so the names run
-- 1, 2, 3 ... with no gap: read up to the first missing one (each new one is also a new frame of its prefix).
local DIALOGS = 400
local CATEGORY = "Baganator"                -- its Settings category's name (a name, kept English)

-- Its Settings page, found once; a miss is asked again at most every 2 s (every game menu asks: Menu.lua, lesson 12).
local canvas, missAt = nil, nil
local function Find()
    if type(Settings) ~= "table" or type(Settings.GetCategory) ~= "function" then return nil end
    local ok, cat = pcall(Settings.GetCategory, CATEGORY)
    local panel = rawget(_G, "SettingsPanel")
    if not ok or type(cat) ~= "table" or type(panel) ~= "table" or type(panel.GetLayout) ~= "function" then return nil end
    local okL, layout = pcall(panel.GetLayout, panel, cat)
    if not okL or type(layout) ~= "table" or type(layout.GetFrame) ~= "function" then return nil end
    local okF, f = pcall(layout.GetFrame, layout)
    if okF and type(f) == "table" and type(f.GetObjectType) == "function" then return f end
    return nil
end
local function Canvas()
    if canvas then return canvas end
    local now = GetTime and GetTime() or 0
    if missAt and now >= missAt and now - missAt < 2 then return nil end
    canvas = Find()
    if not canvas then missAt = now end
    return canvas
end

-- Lesson 13: a character's row in its character list keeps the name as it is, known by source: the row (or a parent
-- up to 3 levels) holds the character's full name (ItemViewCommon/CharacterSelect.lua), as in UADD_Syndicator.
local function PlayerLabel(fs)
    local f, i = fs, 0
    while U.CanRead(f) and i < 4 do
        if rawget(f, "fullName") ~= nil then return true end
        local ok, p = pcall(f.GetParent, f)
        if not ok then return false end
        f, i = p, i + 1
    end
    return false
end

local function Skins()
    local cur
    local api = rawget(_G, "Baganator")
    local sk = type(api) == "table" and type(api.API) == "table" and api.API.Skins or nil
    if type(sk) == "table" and type(sk.GetCurrentSkin) == "function" then
        local ok, k = pcall(sk.GetCurrentSkin)
        if ok and type(k) == "string" then cur = k end
    end
    return cur
end

local function Roots()
    local list, seen = {}, {}
    local function Put(name)
        local f = rawget(_G, name)
        if type(f) == "table" and not seen[f] then seen[f], list[#list + 1] = true, f end
    end
    local cur = Skins()
    for _, w in ipairs(WINDOWS) do
        if cur then Put(w .. cur) end
        for _, k in ipairs(SKINS) do Put(w .. k) end
    end
    for _, name in ipairs(FIXED) do Put(name) end
    for i = 1, DIALOGS do
        if rawget(_G, "BaganatorDialog" .. i) == nil then break end
        Put("BaganatorDialog" .. i)
    end
    local c = Canvas()
    if c and not seen[c] then list[#list + 1] = c end
    return list
end

-- Never walked: item buttons (no words of ours), and the options window until it has finished building itself.
local function Skip(frame, name)
    if type(name) == "string" then
        if sub(name, 1, 3) == "BGR" then return not find(name, "TabButton", 4, true) end
        if sub(name, 1, 29) == "BaganatorCustomiseDialogFrame" then
            local tabs = rawget(frame, "Tabs")
            return type(tabs) ~= "table" or rawget(tabs, 1) == nil or rawget(frame, "optionFrames") == nil
        end
    end
    return false
end

local SPEC = {
    key = "bgt",
    title = "Baganator",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = Skip,
    Lookup = function(en) return ns.Words.Screen(en) end,
    prefix = "Baganator",
    font = true,
    hints = true,                               -- the search box's hint, never what is typed (lesson 44)
}
-- Its options window sizes each tab to its text when the tab shows (CustomiseDialog/Components.lua GetTab's OnShow) and
-- itself to its tabs (Main.lua OnShow), both before our walk puts our words in: on the first open a longer word of ours
-- was cut (the owner's check, 2026-12-21). When the walk gives ours for a tab's text, the next frame each tab runs its
-- own OnShow again, the picked tab is picked again, and the window is made as wide as its tabs, as its OnShow does.
-- Not in a fight (lesson 36); once per window per frame.
local refit = {}
local function Refit(d)
    refit[d] = nil
    if not ns.On() or (InCombatLockdown and InCombatLockdown()) then return end
    local tabs = rawget(d, "Tabs")
    if type(tabs) ~= "table" or rawget(tabs, 1) == nil then return end
    for _, t in ipairs(tabs) do
        local ok, f = pcall(t.GetScript, t, "OnShow")
        if ok and type(f) == "function" then pcall(f, t) end
    end
    local pick, i = rawget(_G, "PanelTemplates_SetTab"), rawget(d, "lastIndex")
    if type(pick) == "function" and type(i) == "number" then pcall(pick, d, i) end
    local ok, w = pcall(function() return math.max(d:GetWidth(), tabs[#tabs]:GetRight() - tabs[1]:GetLeft() + 20) end)
    if ok and type(w) == "number" then pcall(d.SetWidth, d, w) end
end
local function TabWindow(fs)
    local b = U.ParentOf(fs)
    local d = U.ParentOf(b)
    local tabs = d and rawget(d, "Tabs")
    if type(tabs) ~= "table" then return nil end
    local ok3, name = pcall(d.GetName, d)        -- the options window only: the bank's tabs are sized by the bank
    if not ok3 or type(name) ~= "string" or name:find("BaganatorCustomiseDialogFrame", 1, true) ~= 1 then return nil end
    for _, t in ipairs(tabs) do if t == b then return d end end
    return nil
end
local function Tab(fs)
    local d = TabWindow(fs)
    if not d or refit[d] or not (C_Timer and C_Timer.After) then return end
    refit[d] = true
    C_Timer.After(0, function() U.SafeCall(Refit, d) end)
end

local Words = SPEC.Lookup
SPEC.Lookup = function(en, fs)                          -- a character's name in its row: never asked (lesson 13)
    if type(fs) ~= "table" then return Words(en) end
    if PlayerLabel(fs) then return nil, false end
    local uk, keep = Words(en)
    if not uk and ns.Shown and U.WalkFrames.Kind(U.ParentOf(fs)) == "EditBox" then uk = ns.Shown.Hint(en) end
    if uk then Tab(fs) end
    return uk, keep
end
local W = U.Walk(SPEC)
S.W = W

function S.Install()
    if not ns.On() then return end
    W.Install()
end
-- On: walk again; off or held: the English back where ours shows.
function S.Sync() W.Sync() end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
function S.Canvas() return Canvas() end
