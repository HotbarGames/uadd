-- UADD - EllesmereUI: a font with Ukrainian letters for its texts, through its own locale font setting.
-- EllesmereUI keeps a fallback font for languages its chosen faces lack (EllesmereUI/EllesmereUI.lua:1048-1062,
-- EllesmereUI_Fonts.lua:268-335): with the script set to cyrillic, a face that has Cyrillic keeps its own file and
-- every other face gives the fallback. We set the fallback to UADD's Cyrillic font (U.CyrFontPath) and make its two
-- "the game's own font" picks (EllesmereUI_Fonts.lua:217-226) give it too while the game's font has no Cyrillic.
--   * Our words go out only once our font is in (Engine's Wanted asks Live()): no boxes from a font set too late.
--   * The hold key keeps our font (owner's rule: the English stays in UADD's font).
--   * Off (owner's rule: its own font back): the English goes back on its drawn texts first (Screen.lua), then the
--     addon's own values come back at once. A line still showing our words keeps UADD's font on that line only.
--   * Its refresh call only sets fields (no frame is touched); after an /uadd eui on in combat it waits for the fight's
--     end, and our words wait with it.
-- Any error leaves the addon's own font.

local _, ns = ...
local U = UADD

local F = {}
ns.Fonts = F

local KEY = "eui"
local saved = nil                                -- the addon's own values: { font, script }
local live = false                               -- our fallback is in the addon's fields
local wrapped = {}                               -- name -> the addon's function under ours
local mine = {}
local chained = {}                                -- name -> ours went in and was not taken out (maybe under a wrap)
local pending = false

local function Eui()
    local eui = rawget(_G, "EllesmereUI")
    return type(eui) == "table" and eui or nil
end

local function Fault(err)
    err = tostring(err)
    pcall(U.ReportError, err)
    if type(U.Fault) == "function" then pcall(U.Fault, KEY, err) end
end

local function Refresh()
    local eui = Eui()
    if eui and type(eui.RefreshLocaleFontFallback) == "function" then
        local ok, err = pcall(eui.RefreshLocaleFontFallback)
        if not ok then Fault(err) return false end
    end
    return true
end

-- Its "the game's font" picks give ours while the game's own font has no Cyrillic (an English client).
local function Wrap(name)
    local eui = Eui()
    local cur = eui and eui[name]
    if type(cur) ~= "function" or cur == mine[name] then return end
    if chained[name] then return end              -- another addon's wrap over ours calls ours: ours is in (lesson 85)
    chained[name] = true
    wrapped[name] = cur
    mine[name] = mine[name] or function(...)
        local fn = wrapped[name]
        local ok, path = pcall(fn, ...)
        if not ok then return U.fontPath or "Fonts\\FRIZQT___CYR.TTF" end
        if live and not U.IsCyrFont(path) then
            local cyr = U.CyrFontPath()
            if cyr then return cyr end
        end
        return path
    end
    eui[name] = mine[name]
end
local function Unwrap(name)
    local eui = Eui()
    if eui and mine[name] and eui[name] == mine[name] and type(wrapped[name]) == "function" then
        eui[name] = wrapped[name]
        chained[name] = nil
    end
end

local function Put()
    pending = false
    local eui = Eui()
    local cyr = U.CyrFontPath()
    if not eui or not cyr then return end
    if not live then
        saved = { font = eui._localeFont, script = eui._localeScript }
    end
    local was = live
    eui._localeFont, eui._localeScript = cyr, "cyrillic"
    live = true
    Wrap("GetBlizzardFontPath")
    Wrap("GetBlizzardChatFontPath")
    if not Refresh() and not was then              -- its refresh failed: its own values back, no words of ours
        eui._localeFont, eui._localeScript = saved.font, saved.script
        live = false
        Unwrap("GetBlizzardFontPath")
        Unwrap("GetBlizzardChatFontPath")
    end
    -- our font just went in: what it drew in English meanwhile gets ours now (a window drawn once never asks again)
    if not was and live and ns.Screen and IsLoggedIn and IsLoggedIn() then U.SafeCall(ns.Screen.Sync) end
end

-- On: at load, at login and on "/uadd eui on". A player's own language in EllesmereUI keeps its own font.
function F.Install()
    if not ns.On() then return end
    local eui = Eui()
    if not eui then return end
    local loc = eui.LOCALE
    if loc ~= nil and loc ~= "enUS" and loc ~= "enGB" then return end
    if live and eui._localeFont == U.CyrFontPath() and eui._localeScript == "cyrillic" then return end
    -- before login nothing is drawn yet: at once; in a fight later: after it
    if type(InCombatLockdown) == "function" and InCombatLockdown() and IsLoggedIn and IsLoggedIn() then
        if not pending then
            pending = true
            local function Again()
                if not pending then return end
                if U.AfterCombat(Again) then return end
                if ns.On() then U.SafeCall(Put) else pending = false end
            end
            U.AfterCombat(Again)
        end
        return
    end
    Put()
end

-- Off: the addon's own values back at once. The caller (Module's End) has put the English back on its drawn texts
-- first (Screen.lua, lesson 45); a line of ours it could not put back keeps UADD's font on that line alone.
function F.Remove()
    pending = false
    if not live then return end
    local eui = Eui()
    if eui and saved then
        if eui._localeFont == U.CyrFontPath() then eui._localeFont = saved.font end
        if eui._localeScript == "cyrillic" then eui._localeScript = saved.script end
    end
    live = false
    Unwrap("GetBlizzardFontPath")
    Unwrap("GetBlizzardChatFontPath")
    Refresh()
    return true
end

function F.Live() return live end
function F.Saved() return saved end
