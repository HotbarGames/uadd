-- UADD - Last Target: start-up, on and off, fonts and names, the status line and "/uadd ltg ...".
--
-- Last Target (our own addon) takes a language from outside: LastTarget_AddLanguage(code, name, texts, isDefault,
-- options). It draws every text itself, by its key, and asks `options` as it goes; so there is no walker, no text hook
-- and no print hook here. LastTarget_SetLanguageOn(code, on) takes the language off the screen and back at once: this
-- module off, UADD off, the hold key. «Українська» is in its own language list (Options > AddOns > Last Target); any
-- other language picked there wins over ours, and Last Target keeps that choice.
--
-- Fonts (options.font, before each text of ours):
--   * its own labels: our font (U.CyrFix), its own back when ours leaves the screen (options.left) and at off. A
--     button's label comes the same way: U.CyrFix gives all the button's states our font, or none (lesson 46);
--   * a game tooltip's line, which every addon shares: never a font of ours and no hook. Ours only when the font on it
--     draws Cyrillic itself (the game's, or ClassicUA's own file, which it puts on the game's fonts), else English;
--   * the row of its language menu: our font object only (lesson 38); the menu takes it back when it closes.
-- Names (options.name): an NPC's or a mob's, from ClassicUA or UALL Forever by its number. Last Target asks only about
-- an NPC, never about a player; its macro, its saved lists and its name field keep the game's own name.

local ADDON, ns = ...
local U = UADD
local db
local ready, added = false, false
local drawn = false                              -- our language is on Last Target's labels now
local KEY, TITLE, TARGET = "ltg", "Last Target", "LastTarget"
local CODE, NAME = "ukUA", "Українська"
local SAMPLE = "Її"                              -- letters a font must have, for the core's font tests

local kept = setmetatable({}, { __mode = "k" })  -- its label -> its own font (U.SaveFont)

local function Say(msg) U.Print(TITLE .. ": " .. msg) end

local english = U.EnglishClient == true          -- the core read the client's language once (lesson 84)

local function Loaded(name)
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if type(fn) ~= "function" then return false end
    local ok, yes = pcall(fn, name)
    return ok and yes and true or false
end

local function Api(name)
    local fn = rawget(_G, name)
    return type(fn) == "function" and fn or nil
end

function ns.On() return ready and db ~= nil and db.enabled == true and english end
function ns.WordsWanted() return ns.On() and not U.originalShown end

-- The language picked by hand in Last Target when it is not ours (its saved choice; only read here).
local function OtherPicked()
    local saved = rawget(_G, "LastTargetDB")
    local code = type(saved) == "table" and saved.language
    return type(code) == "string" and code ~= CODE
end

-- ── Fonts ─────────────────────────────────────────────────────────────────────────────────────

-- 0x456, 0x491: і and ґ, which a font made for Russian only may lack.
local function DrawsCyrillic(fs)
    local path = fs:GetFont()
    return U.IsCyrFont(path) or U.Glue.FamilyCyr(fs, SAMPLE, true)
        or U.GlyphHas(path, 0x456) == true and U.GlyphHas(path, 0x491) == true
end

-- A tooltip line of ours with a player's name in it («Збережена ціль: Bořěk»): false when the file that draws the line
-- lacks a letter of it. That line is English then: the game draws it in its Latin file, which has more of them.
local function DrawsAll(fs)
    local text, CF = U.Plain(fs:GetText()), U.CharFix
    if type(text) ~= "string" then return true end
    local path = U.Glue.FamilyCyr(fs, text, true) and CF.CYR or fs:GetFont()
    local _, _, uses = CF.Fix(text, path, true)      -- no switch of the font on a tooltip's line (lesson 18)
    for _, use in ipairs(uses or {}) do if use[2] == "keep" then return false end end
    return true
end

-- A button with no label yet comes as itself: no font to look at, so English.
local function Font(fs, kind)
    if type(fs) ~= "table" or type(fs.GetFont) ~= "function" or not ns.WordsWanted() then return false end
    if U.Locked(fs) then return U.CyrOnLocked(fs) and U.IsCyrFont((fs:GetFont())) end
    if kind == "tooltip" then                    -- the game's own line
        if not DrawsCyrillic(fs) then return false end
        if fs:GetParent() == GameTooltip then      -- the line is filled already
            if not DrawsAll(fs) then return false end
            U.Glue.Once(fs)                          -- ClassicUA's ʼ in a name: one swap, no hook
        end
        return true
    end
    local known = kept[fs] ~= nil
    drawn = true
    if not U.CyrFix(fs, kept) then return false end
    if not known then U.Hooks.Watch(fs, KEY) end     -- the same for each text it writes there later
    return true
end

-- Last Target has drawn another language: each label's own font back. Held: the core keeps ours on (the English
-- stays in our font), and the record with it.
local function FontsBack()
    for fs in pairs(kept) do U.CyrUnfix(fs, kept) end
end

local OPTIONS = {
    english = "Ukrainian",
    font = U.Safe(KEY, Font),
    chat = U.Safe(KEY, function() return ns.WordsWanted() and U.ChatDraws(rawget(_G, "DEFAULT_CHAT_FRAME"), SAMPLE) end),
    -- The first value only: nil also on "not now" (a fight, a name not read yet). Last Target draws the name again
    -- after the fight, with a new target and when its window opens.
    name = U.Safe(KEY, function(name, id)
        local ua = U.UALL.Npc(name, id)
        return ua
    end),
    left = U.Safe(KEY, function()
        drawn = false
        FontsBack()
    end),
}

-- ── On, off, the hold key ─────────────────────────────────────────────────────────────────────

local function Sync()
    local want = ns.WordsWanted()
    local add, set = Api("LastTarget_AddLanguage"), Api("LastTarget_SetLanguageOn")
    if not add or not set then return end            -- an older Last Target: it stays English (Status says so)
    if added then
        set(CODE, want)
    elseif want then
        added = true
        add(CODE, NAME, ns.TEXTS, true, OPTIONS)
    end
    -- `left` came while the key was held, or another language was picked then: our fonts are still on. Judged by what is
    -- drawn, not by the saved choice: a saved language that is gone shows ours.
    if not want or not drawn then FontsBack() end
end
ns.Sync = Sync

-- Every text comes by its key (tools/drift_ltg.py finds a new one), and its lists hold names of players the player
-- met: nothing of it is noted as missed.
local function Keep() return true end

local function Ready()
    if ready or not db or not Loaded(TARGET) then return end
    ready = true
    U.SafeCall(U.MissedModule, KEY, { addon = TARGET, keep = Keep, test = function() return false end })
    U.SafeCall(Sync)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON then return end
        db = U.DB(KEY)
        ns.db = db
        if db.enabled == nil then db.enabled = true end
    end
    U.SafeCall(Ready)
end)

if U.OnOriginal then
    U.OnOriginal(function()
        if ready then U.SafeCall(Sync) end
    end, TITLE)
end

-- ── Status ────────────────────────────────────────────────────────────────────────────────────

local function Status()
    if not db then return "ще не завантажено" end
    if not english then return "не працює: клієнт не англійський" end
    if not ready then return "чекає: Last Target не завантажено" end
    if not Api("LastTarget_AddLanguage") then return "чекає: потрібна новіша версія Last Target" end
    if not db.enabled then return "вимкнено (/uadd ltg on)" end
    if OtherPicked() and not drawn then return "увімкнено, але в налаштуваннях Last Target вибрано іншу мову" end
    return "увімкнено: Last Target українською"
end

-- ── Commands ──────────────────────────────────────────────────────────────────────────────────

local HELP = {
    "/uadd ltg on - Last Target українською",
    "/uadd ltg off - вимкнути, Last Target знову англійською",
}

local function Command(args)
    if not db then return Say("ще не завантажено.") end
    local cmd = (args or ""):lower():match("^(%S*)")
    if cmd == "on" then
        if db.enabled then return Say("вже увімкнено.") end
        db.enabled = true
        U.SafeCall(Sync)
        Say("увімкнено.")
    elseif cmd == "off" then
        if not db.enabled then return Say("вже вимкнено.") end
        db.enabled = false
        U.SafeCall(Sync)
        Say("вимкнено. Last Target знову англійською.")
    else
        Say(Status())
        for _, line in ipairs(HELP) do U.Print("  " .. line) end
    end
end

U.RegisterModule(KEY, { title = TITLE, Status = Status, Command = Command })

-- For the checks (tools/harness): the module's parts, by name.
ns.Status, ns.Command, ns.Options, ns.Kept = Status, Command, OPTIONS, kept
