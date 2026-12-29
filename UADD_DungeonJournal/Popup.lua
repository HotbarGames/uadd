-- Dungeon Journal's StaticPopup questions (hide the minimap button, delete a run, reset the tracker, reset
-- the dungeon list, always show the dungeons' places on the map), through the core helper (UADD/Popups.lua,
-- docs/LESSONS3.md "Lesson 1 again, in Auctionator's popups").
--   * The game's YES, NO and OKAY on their buttons are ours while the global is English and our language is on
--     (Language.lua: L.Active), English while held, with another language and off. The globals are never
--     written; one already Cyrillic stays.
--   * The journal draws each question's text itself, in our words while our language is on. The texts and button
--     words without a name in them are one whole text of ours each (WHOLE), so a shown one flips both ways too.
--     The run question has a dungeon's name in it and stays as the journal drew it.
--   * The route's questions (journal 4.0.3) have names in them: Slots.lua keeps what each was made of and gives
--     the other language's text. One whose list has a quest still English is put whole into English (Fix).
--   * Fonts: the core's own way (U.CyrFix, U.CyrUnfix), as when a module gives no fix of its own.

local _, ns = ...
local U = UADD
local P = {}
ns.Popup = P

local KEY = "dj"
-- The journal's locale keys of whole texts.
local WHOLE = { "MINIMAP_HIDE_CONFIRM", "RESET_UI_CONFIRM", "ALWAYS_PLACES_ASK", "TRACKER_RESET_CONFIRM",
    "ROUTE_WINGS_DIREMAUL", "ROUTE_TASTE_CHAIN", "ROUTE_TASTE_DRAKE", "ROUTE_LOW_MANY", "ROUTE_LOW_ASK",
    "ROUTE_LOW_GO", "ROUTE_LOW_NO" }

-- The journal's English for a key (read from it in the game, never kept here), and ours.
local function English(k)
    local fdj = rawget(_G, "ForeverDungeonJournal_NS")
    local en = type(fdj) == "table" and type(fdj.Locales) == "table" and type(fdj.Locales.enUS) == "table"
        and rawget(fdj.Locales.enUS, k)
    return type(en) == "string" and en ~= "" and en or nil
end

local function Ours(k)
    local v = type(ns.uiStrings) == "table" and ns.uiStrings[k]
    return type(v) == "string" and v ~= "" and v or nil
end

local function ToOurs(en)
    for _, k in ipairs(WHOLE) do if en == English(k) then return Ours(k) end end
end
local function ToEnglish(uk)
    for _, k in ipairs(WHOLE) do if uk == Ours(k) then return English(k) end end
end

local fonts = setmetatable({}, { __mode = "k" })

-- The font with the words. A list with a quest's English name between our words: the whole question in English.
local function Fix(fs)
    local now = U.Plain(fs:GetText())
    if now and ns.Slots.Half(now) then
        local en = ns.Slots.English(now, ToEnglish)
        if en then fs:SetText(en) end
    end
    U.CyrFix(fs, fonts)
end

U.Popups.Register(KEY, {
    names = { FOREVERDUNGEONJOURNAL_HIDE_MINIMAP = true, FDJ_RUNLOG_DELETE = true, FDJ_TRACKER_RESET = true,
        FDJ_RESET_HOME_UI = true, FDJ_ALWAYS_PLACES_ASK = true, FDJ_ROUTE_CHOICE = true, FDJ_ROUTE_ASK = true,
        FDJ_ROUTE_WINGS = true, FDJ_ROUTE_LOW = true },
    globals = { YES = "ui.yes", NO = "ui.no", OKAY = "ui.ok" },
    text = function(en) return ToOurs(en) or ns.Slots.Ours(en, ToOurs) end,
    english = function(uk) return ToEnglish(uk) or ns.Slots.English(uk, ToEnglish) end,
    fix = Fix,
    back = function(fs) U.CyrUnfix(fs, fonts) end,
    wanted = function() return ns.Lang.Active() end,
})

-- After login, on, the hold key: the button fields and the shown dialogs as our language says now.
function P.Sync() U.Popups.Sync(KEY) end

-- Language.lua calls L.Forget on every change of language (ours picked, another one, install, uninstall).
local forget = ns.Lang.Forget
function ns.Lang.Forget(...)
    forget(...)
    P.Sync()
end

-- "/uadd dj off": the English back where it is still ours.
function P.Off() U.Popups.Off(KEY) end

-- For the checks: how many dialogs show our words.
function P.Count() return U.Popups.Count(KEY) end
