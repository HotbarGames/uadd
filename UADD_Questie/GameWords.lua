-- UADD - Questie: the words Questie takes from the game itself (OVERVIEW, WORLD, REWARDS, SHOW_MAP...), not from
-- its l10n table, so they stayed English in the Journey (the owner's shots, 2026-12-27; lesson 1 again).
--
-- A game string is never written (the game's own windows read it): only what Questie hands on with it is changed.
-- Each spot is a function Questie calls through its module table; there a text that is exactly the named global
-- gets the glossary's word, and only while the global is English and in the sense the glossary knows (its `en`).
-- A text at any other spot, or a player's own one that reads the same, is never touched (lesson 13).
--   * A row or a node is built anew by each Refresh, so the key and off need nothing else: with the key held or the
--     module off, W.Say gives the English. The words on rows Questie does not build again are swapped by
--     OriginalWindows.lua: W.Made() is part of its reverse table.
--   * A button or a label with one word for good (SHOW_MAP, a popup's YES) is kept in a list: W.Turn().
-- The Journey's spots: GameSpots.lua. Names, quest texts and dates: GameNames.lua. The label and the hint:
-- GameHints.lua. Menus, popups: GameMenus.lua.

local _, ns = ...
local U = UADD
local L, O, T = ns.Locale, ns.Original, ns.Tracker
local W = {}
ns.GameWords = W

-- The game's global = the glossary's entry.
local GAME = {
    OVERVIEW = "ui.overview", WORLD = "ui.world", CHARACTER = "game.character", OTHER = "ui.other",
    BUG_CATEGORY4 = "ui.cities", CLASS = "game.class", REPUTATION = "game.reputation", HISTORY = "ui.history",
    REWARDS = "game.rewards", SHOW_MAP = "ui.show_map", QUEST_LOG = "game.quest_log",
    COMBAT_XP_GAIN = "game.experience", FACTION = "game.faction", LFG_TYPE_DUNGEON = "game.dungeon",
    BATTLEGROUND = "game.battleground", ZONE = "game.zone",
    QUEST_WATCH_QUEST_READY = "quest.ready_to_turn_in", QUEST_TOOLTIP_ACTIVE = "quest.active",
    ITEM_MIN_LEVEL = "game.requires_level", TOOLTIP_UNIT_LEVEL = "game.level_n",
    HELP_TIP_BUTTON_GOT_IT = "ride.got_it",
    YES = "ui.yes", NO = "ui.no", CLOSE = "ui.close", CANCEL = "ui.cancel", OKAY = "ui.ok", NONE = "ui.none",
    SETTINGS = "ui.settings", DEFAULT = "ui.default_value", SELF_HIGHLIGHT_MODE_OUTLINE = "ui.outline",
    MASTER_VOLUME = "ui.master_volume", MUSIC_VOLUME = "ui.music", FX_VOLUME = "ui.sound_effects",
    AMBIENCE_VOLUME = "ui.ambience", DIALOG_VOLUME = "ui.dialog_channel",
    DAILY = "quest.tag_daily", WEEKLY = "quest.tag_weekly",
}
W.GAME = GAME

local made = {}                                     -- made[en] = our word, name or date, for this session
local words = {}                                    -- words[NAME] = { en, uk }: the globals that fit

function W.Module(name)
    local ok, mod = pcall(function() return QuestieLoader:ImportModule(name) end)
    return ok and type(mod) == "table" and mod or nil
end

function W.Fault(err)
    U.ReportError(err)
    U.Fault("questie", err)
end

function W.Ours() return L.state == "on" and L.IsActive() and not O.held and true or false end

function W.Cyr(s) return type(s) == "string" and s:find("[\208-\210][\128-\191]") ~= nil end

-- A text of ours and its English; OriginalWindows.lua's reverse table takes it (L.words tells it of a new one).
function W.Keep(en, uk)
    if made[en] == uk then return end
    made[en], L.words = uk, (L.words or 0) + 1
end
function W.Made() return made end

local function Fits(name, id)
    local en = U.Plain(rawget(_G, name))
    local G = U.Glossary
    local e = en and G and type(G.entries) == "table" and G.entries[id]
    if type(e) ~= "table" or W.Cyr(en) then return nil end          -- another addon's word for it: leave it
    for _, x in ipairs(type(e.en) == "table" and e.en or { e.en }) do
        if type(x) == "string" and x:lower() == en:lower() then return en, G.Text(id) end
    end
end

function W.Register()
    for name, id in pairs(GAME) do
        local en, uk = Fits(name, id)
        words[name] = en and W.Cyr(uk) and { en, uk } or nil
        if words[name] then W.Keep(en, uk) end
    end
end

-- en, our word for the global NAME; nil when it is not one we can use.
function W.Pair(name)
    local w = words[name]
    if w then return w[1], w[2] end
end

-- text in our word when it is exactly one of the named globals' and ours is to show; else text.
function W.At(text, ...)
    if type(text) ~= "string" or not W.Ours() then return text end
    for i = 1, select("#", ...) do
        local w = words[(select(i, ...))]
        if w and w[1] == text then return w[2] end
    end
    return text
end

-- text with the named global's word inside Questie's own marks (a colour code, an icon) swapped.
function W.Inside(text, ...)
    if type(text) ~= "string" or not W.Ours() then return text end
    for i = 1, select("#", ...) do
        local w = words[(select(i, ...))]
        local a, b = nil, nil
        if w then a, b = text:find(w[1], 1, true) end
        if a then return text:sub(1, a - 1) .. w[2] .. text:sub(b + 1) end
    end
    return text
end

-- t[key] through say(en) while ours is to show; its English again when it is not (a table Questie keeps).
local put = setmetatable({}, { __mode = "k" })      -- t -> { en, ours }
function W.Put(t, key, say)
    if type(t) ~= "table" then return end
    local now, was = t[key], put[t]
    if was and was[2] == now then now = was[1] end
    local uk = W.Ours() and type(now) == "string" and say(now) or now
    put[t] = uk ~= now and { now, uk } or nil
    t[key] = uk
end

-- A tooltip line Questie just put in with the game's word: `say` gives ours for its left text.
function W.TipLine(say)
    local tip = GameTooltip
    if not W.Ours() then return end
    for i = 2, tip:NumLines() do
        local fs = rawget(_G, tip:GetName() .. "TextLeft" .. i)
        local text = fs and U.Plain(fs:GetText())
        local uk = text and say(text)
        if uk and uk ~= text then fs:SetText(U.TipFix(fs, uk, "questie")) end
    end
end

-- ── Around a function of Questie's ────────────────────────────────────────────────────────────
-- before(args) may change what goes in, after(out, args) what comes out. An error of ours changes nothing more and
-- is reported; Questie's own passes. One wrap per function, also when two of our files work on it; it stays after an
-- off (W.Ours says no then).
local around = {}                                   -- "Module.Function" -> { before = list, after = list }

local function Each(list, ...)
    for _, f in ipairs(list) do
        local ok, err = pcall(f, ...)
        if not ok then W.Fault(err) end
    end
end

function W.Around(module, fn, before, after)
    local M, id = W.Module(module), module .. "." .. fn
    local r, original = around[id], M and M[fn]
    if not r then
        if type(original) ~= "function" then return end
        r = { before = {}, after = {} }
        around[id] = r
        local function Back(args, ...)
            local out = { n = select("#", ...), ... }
            Each(r.after, out, args)
            return unpack(out, 1, out.n)
        end
        M[fn] = function(...)
            local args = { n = select("#", ...), ... }
            Each(r.before, args)
            return Back(args, original(unpack(args, 1, args.n)))
        end
    end
    r.before[#r.before + 1], r.after[#r.after + 1] = before, after
end

-- ── Buttons and labels with one word for good ─────────────────────────────────────────────────

local fixed = setmetatable({}, { __mode = "k" })    -- a button or a FontString -> { en, uk, room, button }

local function Turn(w, r)
    local en, uk = r[1], r[2]
    local now = w:GetText()
    if now ~= en and now ~= uk then fixed[w] = nil end      -- another text by now: not ours to say
    if r.button and (now ~= en and now ~= uk or not (L.state == "on" and L.IsActive())) then
        if now == uk then w:SetText(en) end
        return U.FontsForced(U.ButtonBack, w)
    end
    if not fixed[w] then return end
    if not W.Ours() then
        if now == uk then w:SetText(en) end
        return
    end
    if now == uk then return end
    if r.button and not U.ButtonCyr(w) then return U.LostFont(w, "questie") end
    w:SetText(uk)
    local fs = r.button and w:GetFontString() or w
    local wide = fs and fs:GetStringWidth()
    if r.room and not U.Secret(wide) and type(wide) == "number" and wide > r.room then
        w:SetText(en)
        if r.button then U.FontsForced(U.ButtonBack, w) end
        fixed[w] = nil
        U.Lost("questie", en, "width", fs, { wide, r.room, fs:GetStringWidth() })
    end
end

-- Button or FontString `w` shows the global NAME: our word, within room pixels when given.
function W.Fix(w, name, room, isButton)
    local en, uk = W.Pair(name)
    if not en or type(w) ~= "table" or U.Plain(w:GetText()) ~= en then return false end
    local r = fixed[w] or {}
    r[1], r[2], r.room, r.button = en, uk, room, isButton
    fixed[w] = r
    Turn(w, r)
    return true
end

-- w goes back to its owner: its English and its own fonts.
function W.Free(w)
    local r = fixed[w]
    if not r then return end
    fixed[w] = nil
    if w:GetText() == r[2] then w:SetText(r[1]) end
    if r.button then U.FontsForced(U.ButtonBack, w) end
end

function W.Turn()
    local list = {}
    for w, r in pairs(fixed) do list[#list + 1] = { w, r } end
    for _, x in ipairs(list) do
        local ok, err = pcall(Turn, x[1], x[2])
        if not ok then W.Fault(err) end
    end
end

-- With the module on (Module.lua calls T.Install then). Off: the open window is drawn again in English.
local install, installed = T.Install, false
function T.Install(...)
    local n = install(...)
    U.SafeCall(W.Register)
    if installed then return n end
    installed = true
    for _, part in ipairs({ ns.GameSpots, ns.GameNames, ns.GameHints, ns.GameMenus }) do U.SafeCall(part.Install) end
    return n
end

local switchOff = L.SwitchOff
function L.SwitchOff(...)
    local done = switchOff(...)
    U.SafeCall(O.JourneyKey)                        -- W.Turn() too
    return done
end
