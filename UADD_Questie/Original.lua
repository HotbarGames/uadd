-- UADD - Questie: while the show-original key is held (UADD.OnOriginal, UADD/Original.lua),
-- Questie shows English; when it is let go, Ukrainian again (in UALLF's reverse mode the other way
-- round). Only on/off of the key does work.
--
-- Questie's l10n() looks the language up on every call (Localization/l10n.lua, SetUILocale and
-- GetUILocale), so we switch it to enUS and back. Its menus, messages and tooltip lines that are
-- built from now on are English. On top of that we redraw what can be seen:
--   a map or minimap pin tooltip under the mouse: shown again from the start, the way Questie
--                refreshes it (MapIconTooltip.lua, _RefreshTooltip): the "!" and "?" pin titles
--                are built when it is shown, so redrawing it (_Rebuild) would keep them Ukrainian;
--   quest names from QuestieLib:GetColoredQuestName (pin tooltips, Journey, quest lists):
--                the Ukrainian name is swapped for QuestieDB's English one.
--   our NPC and item names in a pin tooltip's rows (TooltipLayout:Render): swapped for English.
--   the open options window and Journey: their shown words swapped (OriginalWindows.lua).
-- Not switched: those names elsewhere in Questie's data (QuestieDB keeps its own copies;
-- changing its language is too heavy for a key press).
-- The tracker is drawn in English (Tracker.lua); only its recipe lines are ours, Recipes.lua redraws them.
-- No item or unit tooltip is touched, so Shift still compares items.
--
-- Shift is also Questie's own key: held over a map pin it shows a fuller tooltip. With Shift as
-- our key that fuller tooltip turns English once the key has been held for the core's delay
-- (0.25 s). That is wanted: holding the key means "show the original", as in UALL. A quick
-- shift-click (hide a pin, post a quest link) ends before the delay, so it stays Ukrainian.

local _, ns = ...
local U = UADD
local L, N = ns.Locale, ns.Names
local O = { held = false }
ns.Original = O

local function Module(name)
    local ok, mod = pcall(function() return QuestieLoader:ImportModule(name) end)
    return ok and type(mod) == "table" and mod or nil
end

local function SetLocale(locale)
    local l10n = L.Questie_l10n()
    if l10n and l10n.SetUILocale then pcall(l10n.SetUILocale, l10n, locale) end
end

local function Current()
    local l10n = L.Questie_l10n()
    local ok, current = pcall(function() return l10n:GetUILocale() end)
    return ok and current or nil
end

-- ── Quest names ───────────────────────────────────────────────────────────────────────────────

function O.EnglishName(text, questId)
    local uk = type(questId) == "number" and N.maps.Quest and N.maps.Quest[questId]
    local fixed, raw = N.EnglishNames("Quest", questId)
    local en = type(fixed) == "string" and fixed ~= "" and fixed or raw
    if type(uk) ~= "string" or uk == "" or type(en) ~= "string" or en == "" then return text end
    local at = text:find(uk, 1, true)
    if not at then return text end
    if O.held and O.MadeEnglish then O.MadeEnglish(en, uk) end   -- a page built now: Ukrainian again on release
    return text:sub(1, at - 1) .. en .. text:sub(at + #uk)
end

local nameDone
local function WrapQuestName()
    local lib = Module("QuestieLib")
    local original = lib and lib.GetColoredQuestName
    if nameDone or type(original) ~= "function" then return end
    nameDone = true
    lib.GetColoredQuestName = function(self, questId, ...)
        local text = original(self, questId, ...)
        if not O.held or type(text) ~= "string" then return text end
        local ok, en = pcall(O.EnglishName, text, questId)
        return ok and en or text
    end
end

-- ── NPC and item names in a pin tooltip ───────────────────────────────────────────────────────
-- The pin tooltip's NPC and item names (MapIconTooltip.lua: the giver line, the creature list
-- Shift shows, an item objective) come from QuestieDB, where Names.lua put our Ukrainian. Questie
-- keeps them in its icons, so the l10n switch never reaches them, and UALLF's map hook skips any
-- Cyrillic line. While the key is held, each row that TooltipLayout:Render gets has a name of ours
-- (whole, or between Questie's own marks: an indent, colour codes or "0/8 " before it, a level
-- "(12-14+)", a rank icon or "|r" after it) swapped for QuestieDB's English, before the rows are
-- measured and drawn. Hash look-ups only, and only while held.

-- back[uk] = { kind, id, kind2, id2, ... }: every id of every kind with that Ukrainian (lesson 23:
-- two NPCs may share one). backFrom[kind]: the N.maps table read. A name of several ids is
-- English only when all give the same English (O.English, once, kept in the entry).
local back, backFrom = {}, {}
local ORDER = { "Npc", "Item", "Quest" }

local function Back()
    local stale = false
    for _, kind in ipairs(ORDER) do
        if backFrom[kind] ~= N.maps[kind] then stale = true end
    end
    if not stale then return back end
    back = {}
    for _, kind in ipairs(ORDER) do
        local map = N.maps[kind]
        backFrom[kind] = map
        if type(map) == "table" then
            for id, uk in pairs(map) do
                if type(uk) == "string" and uk ~= "" then
                    local e = back[uk]
                    if e then e[#e + 1] = kind; e[#e + 1] = id else back[uk] = { kind, id } end
                end
            end
        end
    end
    return back
end
O.Back = Back

local HEAD = { "^|T[^|]*|t", "^|c%x%x%x%x%x%x%x%x", "^|r", "^ +", "^%d+/%d+ " }
local TAIL = { "|r$", " |T[^|]*|t$", " %([^()]*%)$", " +$" }

local function One(kind, id)
    local fixed, raw = N.EnglishNames(kind, id)
    if type(fixed) == "string" and fixed ~= "" then return fixed end
    return type(raw) == "string" and raw ~= "" and raw or nil
end

-- The English of a back entry, or nil: no English, or ids whose English differ (wrong English is
-- worse than our Ukrainian, so the text stays as it is).
local function English(found)
    if #found <= 2 then return One(found[1], found[2]) end
    if found.en ~= nil then return found.en or nil end
    local en = One(found[1], found[2])
    for i = 3, #found - 1, 2 do
        local other = en and One(found[i], found[i + 1])
        if not other or other:lower() ~= en:lower() then en = nil; break end
    end
    found.en = en or false
    return en
end
O.English = English

-- text with the one name of ours in it swapped for its English, else text as it was.
function O.EnglishText(text, map)
    if type(text) ~= "string" or not text:find("[\208-\210]") then return text end
    local s, n = 1, #text
    for _ = 1, 8 do                                  -- Questie's marks before the name
        local moved = false
        for _, p in ipairs(HEAD) do
            local _, stop = text:find(p, s)
            if stop then s, moved = stop + 1, true; break end
        end
        if not moved then break end
    end
    local body = text:sub(s, n)
    for _ = 1, 5 do                                  -- and after it, one at a time
        local found = map[body]
        if found then
            local en = O.English(found)
            if not en then return text end
            return text:sub(1, s - 1) .. en .. text:sub(s + #body)
        end
        local cut
        for _, p in ipairs(TAIL) do
            cut = body:find(p)
            if cut then break end
        end
        if not cut or cut <= 1 then return text end
        body = body:sub(1, cut - 1)
    end
    return text
end

function O.EnglishRows(rows)
    local map = O.Back()
    for _, row in ipairs(rows) do
        if type(row) == "table" then
            row.text = O.EnglishText(row.text, map)
            row.leftText = O.EnglishText(row.leftText, map)
            row.rightText = O.EnglishText(row.rightText, map)
        end
    end
end

local layoutDone
local function WrapLayout()
    local layout = Module("TooltipLayout")
    local original = layout and layout.Render
    if layoutDone or type(original) ~= "function" then return end
    layoutDone = true
    layout.Render = function(self, tooltip, rows, ...)
        if O.held and type(rows) == "table" then
            local ok, err = pcall(O.EnglishRows, rows)
            if not ok then U.ReportError(err); U.Fault("questie", err) end
        end
        return original(self, tooltip, rows, ...)
    end
end

-- ── What is on screen ─────────────────────────────────────────────────────────────────────────

local function Over(frame)
    if not (frame and frame.IsShown and frame:IsShown()) then return false end
    local compat = _G.QuestieCompat
    local ok, yes = pcall(function()
        if compat and compat.MouseIsOver then return compat.MouseIsOver(frame) end
        return frame:IsMouseOver()
    end)
    return ok and yes and true or false
end

-- Only a Questie pin's tooltip, only while the mouse is on the map or minimap. Shown again with
-- MapIconTooltip.ShowOnTooltip(icon, GameTooltip, owner, icons), as Questie's _RefreshTooltip
-- does; hiding it first gets past ShowOnTooltip's 0.05 s throttle (it only skips a shown tooltip).
function O.RebuildPinTooltip()
    local tip = GameTooltip
    local icon = tip and tip._owner
    if not (tip and tip:IsShown() and icon) then return false end
    local owner = tip._showOwner                    -- a path's tooltip belongs to the path
    if tip.GetOwner and tip:GetOwner() ~= (owner or icon) then return false end  -- not Questie's: leave it
    if not (Over(WorldMapFrame) or Over(Minimap)) then return false end
    local MIT = Module("MapIconTooltip")
    local show = MIT and MIT.ShowOnTooltip
    if type(show) == "function" and tip.ShownAsMapIcon and icon.data and icon.data == tip._showData then
        -- Showing a faded out icon does nothing: keep its tooltip as it is.
        local alpha = 1
        if icon.texture and icon.texture.GetVertexColor then alpha = select(4, icon.texture:GetVertexColor()) end
        if alpha == 0 and not owner then return false end
        local icons                                 -- pooled: drop icons reused since it was shown
        if tip._showIcons then
            icons = {}
            for _, listed in ipairs(tip._showIcons) do
                if listed.data and tip._showIconData and listed.data == tip._showIconData[listed] then
                    icons[#icons + 1] = listed
                end
            end
        end
        local QF = Module("QuestieFrame")
        if QF and QF.ResetHoverHighlights then pcall(QF.ResetHoverHighlights, icon) end
        tip:Hide()
        show(icon, tip, owner, icons)
        return true
    end
    -- An older Questie without ShowOnTooltip: redraw what it built.
    if type(tip._Rebuild) ~= "function" then return false end
    tip:Hide()
    tip:ClearLines()
    tip:SetOwner(owner or icon, "ANCHOR_CURSOR")
    tip:_Rebuild()
    tip:SetFrameStrata("TOOLTIP")
    tip:Show()
    return true
end

-- ── The key ───────────────────────────────────────────────────────────────────────────────────

function O.Changed(show)
    if show then
        if O.held or L.state ~= "on" or not L.IsActive() then return end
        WrapQuestName()
        WrapLayout()
        O.held = true
        SetLocale("enUS")
    else
        if not O.held then return end
        O.held = false
        -- After "/uadd questie off" Questie already speaks the client's language: leave it.
        if L.state ~= "on" or Current() ~= "enUS" then
            if O.Forget then O.Forget() end   -- off put the English back: keep it
            return
        end
        SetLocale(L.LOCALE)
    end
    if O.Redraw then O.Redraw() end           -- the open windows: OriginalWindows.lua
    U.SafeCall(O.RebuildPinTooltip)
end

if U.OnOriginal then U.OnOriginal(O.Changed, "Questie") end
