-- UADD - Questie: the show-original key over the Journey window and its hints (Questie 12.22).
--
-- The Journey (Journey/Window/JourneyWindow.lua) is a window of Questie's own: the global QuestieJourneyFrame is
-- the frame itself (before 12.22 it was an AceGUI window with the frame in .frame). It is made on first open, each
-- side tab on its first show, and its lists reuse their rows: a row filled while the key is held is not the row we
-- swapped. No hook of ours sees a tab click or a scroll. So:
--   * the key pressed or let go: Questie brings the shown tab up to date itself (JourneyWindow.Refresh; it does so
--     while the window is used, with the tab, the pick and the scroll kept), in the language l10n speaks now;
--     OriginalWindows.lua swaps the words that call does not set again (buttons, titles, our names from QuestieDB);
--   * held: every LOOK seconds the shown Journey is walked again (rows filled since, a tab built since). Only
--     while the key is held and the window is shown, never in combat (Questie closes the window then, and the core
--     tells of a key change once the fight is over).
-- The hints (Journey/JourneyHints.lua) are the game's own HelpTip frames, shared with the whole game. Questie finds
-- a hint again only by its text, and keeps the text it showed last. After a language change its next Update shows
-- the hint in the other language, and the first one could never be hidden. So a post-hook on HelpTip.Show notes
-- the hint Questie showed last, and hides that one when Questie shows another text (HelpTip:Hide with the exact
-- parent and text, as Questie does). No text or font on a HelpTip is changed here, and no other addon's HelpTip is
-- touched: Questie's own l10n gives the words, and the game's font family draws them. The one exception is the
-- button of Questie's hint, only while the tip shows it (GameHints.lua). The window's own labels get our font
-- (JourneyFont.lua); the game's words and names in it: GameWords.lua, GameNames.lua.

local _, ns = ...
local U = UADD
local O = ns.Original

local LOOK = 0.5
local FROM = "AddOns[/\\]Questie[/\\]"

local function Module(name)
    local ok, mod = pcall(function() return QuestieLoader:ImportModule(name) end)
    return ok and type(mod) == "table" and mod or nil
end

local function Fault(err)
    U.ReportError(err)
    U.Fault("questie", err)
end

-- The Journey's frame, or nil while Questie has not made it.
function O.Journey()
    local j = rawget(_G, "QuestieJourneyFrame")
    if type(j) ~= "table" then return nil end
    local old = rawget(j, "frame")
    if type(old) == "table" then return old end
    return type(j.GetObjectType) == "function" and j or nil
end

-- Is fs in our font, so that it draws every letter of our Ukrainian? Only then does the Ukrainian go back on a
-- release; a row first filled while the key was held is filled again by Questie's own Refresh.
function O.Drawn(fs)
    local ok, yes = pcall(function() return U.IsCyrFont((fs:GetFont())) end)
    return ok and yes and true or false
end

local function Shown()
    local f = O.Journey()
    local ok, yes = pcall(function() return f and f:IsVisible() end)
    return ok and yes and f or nil
end

-- ── The window ────────────────────────────────────────────────────────────────────────────────

local function Refresh()
    local W = Module("JourneyWindow")
    if W and type(W.Refresh) == "function" and Shown() and not InCombatLockdown() then pcall(W.Refresh) end
end

local looking = false
local function Look()
    looking = false
    if not O.held then return end
    local f = Shown()
    if f and not InCombatLockdown() then O.Shown(f) end
    looking = pcall(C_Timer.After, LOOK, Look)
end

local hint                                          -- { parent, text }: the hint Questie showed last

local function Hint()
    local H = hint and Module("JourneyHints")
    if not H or type(H.Update) ~= "function" or InCombatLockdown() then return end
    local ok, yes = pcall(hint.parent.IsVisible, hint.parent)
    if ok and yes then pcall(H.Update) end
end

-- The key changed (O.Redraw). Held: before the words are swapped; let go: after they are back.
function O.JourneyKey()
    local ok, err = pcall(function()
        ns.GameWords.Turn()
        Refresh()
        Hint()
        if O.held and not looking then
            local f = Shown()
            if f and O.HeldShown then O.HeldShown(f) end        -- rows filled from now on may be English
            looking = pcall(C_Timer.After, LOOK, Look)
        end
    end)
    if not ok then Fault(err) end
end

-- ── The History tab ───────────────────────────────────────────────────────────────────────────
-- Its Refresh lists the entries again only when the journey or the filter changed (MyJourneyTab.lua). So a list made
-- while the key was held stayed English after it, until the next entry. Questie counts the entries to see a change:
-- when the list on screen was made in the other language, it looks once with the last entry there twice, then (the
-- entry taken out again, whatever happened) once more. Both in one call: nothing else ever sees the longer journey.

local function History()
    local J = Module("QuestieJourney")
    local private = J and J.private
    local tab = type(private) == "table" and private.myJourney
    return type(tab) == "table" and type(tab.Refresh) == "function" and tab or nil
end

local function Ours() return ns.Locale.state == "on" and ns.Locale.IsActive() and not O.held and true or false end

local function Relist(refresh)
    local journey = Questie.db.char.journey
    local n = type(journey) == "table" and #journey or 0
    if n == 0 then return end
    journey[n + 1] = journey[n]
    pcall(refresh)
    journey[n + 1] = nil
end

local listing, listed = false, nil                  -- listed: was the list made in our language?
function O.Listing() return listing end
local historyDone = false
local function WrapHistory()
    local tab, Tree = History(), Module("JourneyTree")
    if historyDone or not tab or not Tree or type(Tree.SetNodes) ~= "function" then return end
    historyDone = true
    hooksecurefunc(Tree, "SetNodes", function() if listing then listed = Ours() end end)
    local original = tab.Refresh
    tab.Refresh = function(...)
        listing = true
        -- While held too: an entry with a number or a date in it ("Level 6") has no word to swap on the screen.
        local ok, stale = pcall(function() return listed ~= nil and listed ~= Ours() end)
        if ok and stale then pcall(Relist, original) end
        local done, err = pcall(original, ...)
        listing = false
        if not done then error(err, 0) end
    end
end

-- ── The hints ─────────────────────────────────────────────────────────────────────────────────

local function HintShown(tips, parent, info)
    local text = type(info) == "table" and U.Plain(info.text)
    if type(text) ~= "string" or type(parent) ~= "table" or not U.CalledFrom(FROM) then return end
    local old = hint
    hint = { parent = parent, text = text }
    if old and old.text ~= text then pcall(tips.Hide, tips, old.parent, old.text) end
    ns.GameHints.Shown(tips, text)
end

-- ── Where an NPC is ───────────────────────────────────────────────────────────────────────────
-- A quest's page glues its own words and a place into one text ("<starts this quest>\n<zone>  63.8, 73.6"). The zone
-- comes from ZoneDB.GetZoneName: the client's English name, or l10n's in the language of its first use, kept for
-- the session. So the line was half ours. The place alone (JourneyEntityDetails.GetPlace) gets the language the words
-- have now; a zone we have no name for stays English (lesson 9).

local function Place(text)
    if type(text) ~= "string" then return nil end
    local zone, tail = text:match("^(.-)(  [ %d]*%d%.%d, .*)$")
    if not zone then zone, tail = text, "" end
    if ns.Locale.state == "on" and ns.Locale.IsActive() and not O.held then
        local l10n = ns.Locale.Questie_l10n()
        local entry = l10n and type(l10n.translations) == "table" and rawget(l10n.translations, zone)
        local uk = type(entry) == "table" and rawget(entry, ns.Locale.LOCALE)
        return type(uk) == "string" and uk ~= "" and uk .. tail or nil
    end
    local en = zone:find("[\208-\210]") and O.Rev()[zone]
    return en and en .. tail or nil
end
O.Place = Place

local placed = false
local function WrapPlace()
    local E = Module("JourneyEntityDetails")
    local original = E and E.GetPlace
    if placed or type(original) ~= "function" then return end
    placed = true
    E.GetPlace = function(...)
        local function Give(text, ...)
            local ok, now = pcall(Place, text)
            return ok and now or text, ...
        end
        return Give(original(...))
    end
end

local hooked = false
-- With the module on (HeaderFont.lua H.Start). It stays after an off: the Ukrainian hint still up must go then.
function O.WatchJourney()
    WrapPlace()
    WrapHistory()
    local tips = rawget(_G, "HelpTip")
    if hooked or type(tips) ~= "table" or type(tips.Show) ~= "function" or type(tips.Hide) ~= "function" then return end
    hooked = true
    hooksecurefunc(tips, "Show", function(self, parent, info) U.SafeCall(HintShown, self, parent, info) end)
end
