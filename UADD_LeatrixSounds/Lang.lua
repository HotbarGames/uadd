-- UADD - Leatrix: «Українська» in its own Language drop-down (lesson 101). The same file in UADD_LeatrixPlus,
-- UADD_LeatrixMaps and UADD_LeatrixSounds (tools/harness/flow_lea_lang.py checks they match); LangRow.lua (loaded
-- before it) holds its list and our row; Module.lua sets the addon's saved table with P.Setup.
--
-- Its drop-down: 1 Automatic, 2 English, 3-12 other languages, saved in its own data (AddonLanguage) and read by its
-- locale file at load, so a pick shows after a reload (Leatrix Sounds reloads at once). Its list: rows with a tick and
-- a text, each holding its value (Plus and Maps make the rows on the first click, Sounds with its window). Ours is one
-- more row under them, our flag after the name. Ours picked: when it is on another language, its own English row is
-- pressed (a language it knows, written by its own code); our choice "uk" in our saved data (UADD_DB.modules.<key>);
-- the module is on as soon as Leatrix draws English (now, or after its reload). Another row picked: choice "other",
-- the module steps aside, that language whole. Nothing saved (first install): ours. Its saved language another one at
-- login: that is the player's pick ("other"). The button shows «Українська» while ours is picked. A list that does not
-- look like its language list is left as it is (lesson 19). Nothing here is protected: a pick in combat is never
-- refused; only the walk for the button waits for the fight's end (lesson 36). Its saved data is only read.

local _, ns = ...
local U = UADD
local P = ns.Pick or {}
ns.Pick = P

local N, ENGLISH = P.N, P.ENGLISH
local Rows, FindList, RowValue = P.Rows, P.FindList, P.RowValue
-- Its button's text before its list was ever opened (so before its row names are known): its two English rows.
local FACE = { Automatic = 1, English = 2 }

local spec                                          -- P.Setup: { key = "lp", saved = "LeaPlusDB", any = false }
local drops = setmetatable({}, { __mode = "k" })    -- its drop-down -> true: hooked
local lists = setmetatable({}, { __mode = "k" })    -- its list -> our row
local listOf = setmetatable({}, { __mode = "k" })   -- its drop-down -> its list, once found
local rowHooked = setmetatable({}, { __mode = "k" })
local kept = setmetatable({}, { __mode = "k" })     -- U.CyrFix records of the button's text
local last = setmetatable({}, { __mode = "k" })     -- drop-down -> the text it set last
local names = {}                                    -- its row names (plain) -> value, from its list
local cur                                           -- its language value now, as we know it
local pressing, painting = false, false
local rootHooked = setmetatable({}, { __mode = "k" })
local confirmed = setmetatable({}, { __mode = "k" }) -- drop-down -> true: its list seen to be the language list

local function Safe(fn) return U.Safe and spec and U.Safe(spec.key, fn) or fn end
-- A show hook is not under U.Safe (lesson 19): an error is reported and counted as U.Safe does; it never throws.
local function Guarded(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        err = tostring(err)
        pcall(U.ReportError, err)
        if spec and type(U.Fault) == "function" then pcall(U.Fault, spec.key, err) end
    end
end
local function Plain(s) return type(s) == "string" and U.Plain(s) or nil end
local function Kind(x)
    if type(x) ~= "table" or type(x.GetObjectType) ~= "function" then return nil end
    local ok, k = pcall(x.GetObjectType, x)
    return ok and k or nil
end
local function Paint(list) return P.Paint(list, lists[list]) end

-- Its saved language: a number 1..12, else 1 (its own default for anything else).
local function SavedValue()
    local saved = spec and rawget(_G, spec.saved)
    local v = type(saved) == "table" and rawget(saved, "AddonLanguage") or nil
    if type(v) == "number" and v >= 1 and v <= N and v == math.floor(v) then return v end
    return 1
end

function P.Value() return cur or SavedValue() end

-- Ours is the pick: our choice is not "other", the module not switched off, and Leatrix on Automatic or English.
function P.Picked()
    local db = ns.db
    local v = P.Value()
    return db ~= nil and db.enabled == true and db.choice ~= "other" and (v == 1 or v == ENGLISH)
        and U.EnglishClient == true
end

-- At login (Module.lua Ready): its saved language another one is the player's pick.
function P.Start()
    cur = SavedValue()
    local db = ns.db
    if db and cur ~= 1 and cur ~= ENGLISH then db.choice = "other" end
end

-- ── Its button ────────────────────────────────────────────────────────────────────────────────

-- The button's text: «Українська» in our font while ours is picked, else its own text and its own font.
local function Face(drop)
    local fs = rawget(drop, "Text")
    if Kind(fs) ~= "FontString" then return end
    if P.Picked() then
        local took = U.CyrFix(fs, kept)
        local s = took and P.NAME or P.EN_NAME
        painting = true
        pcall(drop.OverrideText, drop, s)
        painting = false
        if took and Plain(fs:GetText()) ~= P.NAME then
            painting = true
            pcall(drop.OverrideText, drop, P.EN_NAME)
            painting = false
        end
    elseif kept[fs] then
        if last[drop] ~= nil then
            painting = true
            pcall(drop.OverrideText, drop, last[drop])
            painting = false
        end
        U.CyrUnfix(fs, kept)
    end
end

function P.Redraw()
    for drop in pairs(drops) do
        pcall(Face, drop)
        local list = listOf[drop]
        if list and list:IsShown() then pcall(Paint, list) end
    end
end

-- Another row picked (its click, before its own code runs): the module steps aside, that language whole.
local function Other(row)
    if pressing or not ns.db then return end
    local v = RowValue(row)
    if v then cur = v end
    ns.db.choice = "other"
    if ns.End then ns.End() end
    P.Redraw()
end

local function Pick(list)
    local db = ns.db
    if not db then return end
    db.enabled = true
    db.choice = "uk"
    local v = P.Value()
    local rows = Rows(list)
    if v ~= 1 and v ~= ENGLISH and rows then       -- its own English row does the switch (Sounds: and its reload)
        local fn = rows[ENGLISH]:GetScript("OnClick")
        if type(fn) == "function" then
            pressing = true
            local ok = pcall(fn, rows[ENGLISH], "LeftButton", false)
            pressing = false
            if ok then cur = ENGLISH end
        end
    end
    pcall(list.Hide, list)
    if ns.Begin then ns.Begin() end
    P.Redraw()
end

-- Its list, made now (Plus and Maps: on the first click) or before (Sounds): our row in it, once.
local function Opened(drop)
    local list = listOf[drop]
    if not (list and list:IsShown()) then list = FindList(drop) end
    if not list then return end
    listOf[drop] = list
    local rows = Rows(list)
    if not rows then return end
    confirmed[drop] = true
    for v, r in pairs(rows) do
        local t = Plain(r.Text:GetText())
        if t then names[t] = v end
        if not rowHooked[r] then
            rowHooked[r] = true
            r:HookScript("PreClick", Guarded(Other))
        end
    end
    if not lists[list] then
        lists[list] = P.Row(list, rows[1], { OnClick = Safe(function() Pick(list) end) })
    end
    Paint(list)
end

-- Its button set a text (its own draw, a pick, or its mouse wheel over the open list, which picks without a click).
local function OnText(drop, text)
    if painting then return end
    last[drop] = text
    local t = Plain(text)
    if not confirmed[drop] and not (t and FACE[t]) then return end   -- not yet known as its language button
    local v = t and names[t]
    if v and v ~= cur and not pressing then
        cur = v
        if ns.db and ns.db.choice ~= "other" then
            ns.db.choice = "other"
            if ns.End then ns.End() end
        end
        local list = listOf[drop]
        if list and list:IsShown() then pcall(Paint, list) end
    end
    Face(drop)
end

-- Its language drop-down: a DropdownButton under its windows; in Plus and Maps the one that needs a reload (its only
-- such), in Sounds its only one. Its list on the click confirms it (Rows).
local function IsDrop(f)
    if Kind(f) ~= "DropdownButton" or type(f.OverrideText) ~= "function" or type(f.HookScript) ~= "function" then
        return false
    end
    return spec.any == true or type(rawget(f, "tipnotes")) == "table"
end

local function Hook(drop)
    if drops[drop] then return end
    drops[drop] = true
    hooksecurefunc(drop, "OverrideText", Guarded(OnText))
    drop:HookScript("OnMouseDown", Safe(function(_, button) if button == "LeftButton" then Opened(drop) end end))
    local fs = rawget(drop, "Text")
    local t = Kind(fs) == "FontString" and fs:GetText() or nil
    if Plain(t) ~= P.NAME and Plain(t) ~= P.EN_NAME then last[drop] = t end
    if Plain(t) and FACE[Plain(t)] then Face(drop) end
end

local function Find(root, depth, left)
    if depth > 7 or left[1] <= 0 then return end
    for _, kid in ipairs(U.Children(root)) do
        left[1] = left[1] - 1
        if IsDrop(kid) then Hook(kid) end
        Find(kid, depth + 1, left)
    end
end

-- Its windows now: its drop-down, hooked once. Not in a fight (a walk): after it (lesson 36).
function P.Install()
    if not spec or not ns.db then return end
    if cur == nil then return end
    if next(drops) then P.Redraw() return end         -- found: no walk again (lesson 84)
    if U.AfterCombat(function() U.SafeCall(P.Install) end) then return end
    for _, root in ipairs(ns.Screen and ns.Screen.Roots and ns.Screen.Roots() or {}) do
        if IsDrop(root) then Hook(root) end
        Find(root, 1, { 1500 })
        if not rootHooked[root] and type(root.HookScript) == "function" then
            rootHooked[root] = true
            root:HookScript("OnShow", Guarded(P.Install))
        end
    end
    P.Redraw()
end

function P.Setup(s) spec = s end
-- Screen.lua leaves its language button alone (its text is ours or its own, never walked): cheap test first (lesson 12)
function P.IsDrop(f)
    if drops[f] then return true end
    return spec ~= nil and type(f) == "table" and type(rawget(f, "OverrideText")) == "function" and IsDrop(f)
end

function P.Entry()                                  -- for the harness: our row, if it is there
    for _, e in pairs(lists) do return e end
end
function P.Drops()                                  -- for the harness: how many drop-downs are hooked
    local n = 0
    for _ in pairs(drops) do n = n + 1 end
    return n
end
