-- UADD - EllesmereUI: «Українська» in EllesmereUI's own language list (its options, General page, the dropdown of
-- the options' language; lesson 101).
--
-- The list is a row config EllesmereUI builds each time it draws that page: a table of values (each a name and the
-- font that draws it), an order, and its own get and set functions. When its page asks its row builder for that row
-- (EllesmereUI.Widgets.DualRow, called through the table, so our wrapper is reached), we hand the builder a copy with
-- one more value, ours, at the end: our name in our Cyrillic font (else "Ukrainian"). Its own tables stay as they are.
-- Its rows carry no flags or icons, so ours carries none either.
-- Its list may have a Ukrainian of its own (since 10.2.7). It stays as it is, a language like any other of its; ours
-- is then named «Українська (UADD)».
--
-- Picking ours: our choice saved in OUR data (UADD_DB.modules.eui.choice = "uk"), the module on. If EllesmereUI's
-- saved language is not English, its own setter writes its English ("enUS", a code it knows) and asks for its reload,
-- as for any language of its list. Picking any other row (its English and "Automatic" too): choice "other", the module
-- steps aside at once, then its own setter does the rest. Nothing saved (a first install): ours. Its language is
-- only read at its load, so the choice must hold across /reload: at load a saved language of its that is not English
-- (picked in its setup or a profile) is the player's pick of another language (Check). Only its own code writes its
-- saved language. A pick in combat: our part at once; its page is built again only after the fight (Module's Pages).

local _, ns = ...
local U = UADD

local G = {}
ns.Lang = G

G.VALUE = "uadd-ukUA"                 -- our value in its list: never handed to its setter
G.NAME = "Українська"
G.EN_NAME = "Ukrainian"               -- our name when no Cyrillic font takes (never boxes)
G.NAME2 = "Українська (UADD)"         -- the same two when its list has a Ukrainian of its own
G.EN_NAME2 = "Ukrainian (UADD)"

-- Languages it has, other than English: a saved one of these is a language it draws. Anything else it reads as
-- "the client's language", English here (its own Activate: an unknown code falls back to the client).
local OTHER = { deDE = 1, esES = 1, esMX = 1, frFR = 1, itIT = 1, ptBR = 1, ruRU = 1, koKR = 1, zhCN = 1, zhTW = 1,
    ukUA = 1 }

local function Saved()
    local db = rawget(_G, "EllesmereUIDB")
    local v = type(db) == "table" and rawget(db, "displayLocale") or nil
    return v
end
function G.SavedEnglish() return not OTHER[Saved() or ""] end

-- Ours in use: the module on, and EllesmereUI's saved language English.
function G.Ours() return ns.On and ns.On() == true and G.SavedEnglish() end

-- A language of its own saved (its setup, a profile, its list before we were there): the player's pick.
function G.Check()
    local db = ns.db
    if db and db.choice ~= "other" and not G.SavedEnglish() then db.choice = "other" end
end

-- Our name as drawn: our Cyrillic file when one opens (U.CyrFontPath reads it back), else the English name.
-- own: its list has a Ukrainian of its own.
local function Name(own)
    local path = U.CyrFontPath and U.CyrFontPath()
    if path then return own and G.NAME2 or G.NAME, path end
    return own and G.EN_NAME2 or G.EN_NAME, nil
end

-- A string that shows our name: in a Cyrillic font, read back; else the English name (lesson 101, lesson 2).
-- own: as in Name; then its own «Українська» is not ours to touch.
function G.Fix(fs, own)
    local name, en = G.NAME, G.EN_NAME
    if own then name, en = G.NAME2, G.EN_NAME2 end
    if type(fs) ~= "table" or type(fs.GetText) ~= "function" or fs:GetText() ~= name then return end
    if U.OwnCyr(fs) then return end
    local was = U.SaveFont(fs)
    local ok, took = pcall(U.CyrOnLocked, fs)
    -- its builder set a file by hand: our object does not take, then our file by hand (lesson 44), read back
    if not (ok and took) then ok, took = pcall(U.CyrOnOwn, fs, was) end
    if ok and took and U.IsCyrFont((fs:GetFont())) then return end
    fs:SetText(en)
end

-- The list's row config as we know it: a dropdown of locale codes, not translated, with its English and "auto".
local function Known(cfg)
    if type(cfg) ~= "table" or rawget(cfg, "type") ~= "dropdown" then return false end
    local v, o = rawget(cfg, "values"), rawget(cfg, "order")
    if type(v) ~= "table" or type(o) ~= "table" or not rawget(v, "_noLoc") then return false end
    if type(rawget(v, "enUS")) ~= "table" or type(rawget(v, "auto")) ~= "table" or type(rawget(v, "deDE")) ~= "table" then
        return false
    end
    if rawget(v, G.VALUE) ~= nil then return false end   -- ours is in already
    return type(rawget(cfg, "getValue")) == "function" and type(rawget(cfg, "setValue")) == "function"
end

local function Pick(set)
    local db = ns.db
    if not db then return end
    db.enabled = true
    db.choice = "uk"
    if not G.SavedEnglish() then set("enUS") end    -- its own setter: its English saved, its reload asked
    if ns.Begin then U.SafeCall(ns.Begin) end
end

local function Other()
    local db = ns.db
    if not db then return end
    local was = ns.On and ns.On()
    db.choice = "other"                              -- before its setter, so ours is gone first
    if was and ns.End then U.SafeCall(ns.End) end
end

-- Its list has a Ukrainian of its own.
local function OwnUk(cfg) return rawget(cfg.values, "ukUA") ~= nil end

-- A copy of its row config with ours in it; its own tables and functions untouched.
local function Ours(cfg)
    local c, vals, ord = {}, {}, {}
    for k, x in pairs(cfg) do c[k] = x end
    for k, x in pairs(cfg.values) do vals[k] = x end
    for i, k in ipairs(cfg.order) do ord[i] = k end
    local name, font = Name(OwnUk(cfg))
    vals[G.VALUE] = { text = name, font = font }
    ord[#ord + 1] = G.VALUE
    local get, set, dis = cfg.getValue, cfg.setValue, cfg.disabledValues
    c.values, c.order = vals, ord
    c.getValue = function()
        if G.Ours() then return G.VALUE end
        return get()
    end
    c.setValue = function(x, ...)
        if x == G.VALUE then
            local ok, err = pcall(Pick, set)
            if not ok then pcall(U.ReportError, tostring(err)) end
            return
        end
        local ok, err = pcall(Other)
        if not ok then pcall(U.ReportError, tostring(err)) end
        -- Our End built its open page again before its setter wrote (the row still showed the old pick): once more.
        return (function(...) if ns.Pages then pcall(ns.Pages) end return ... end)(set(x, ...))
    end
    if type(dis) == "function" then
        c.disabledValues = function(x, ...)
            if x == G.VALUE then return false end
            return dis(x, ...)
        end
    end
    return c
end

-- Its shown pick on the row just built: our name in a Cyrillic font (its button's label was set by its own font).
local function FixRow(frame, own)
    if type(frame) ~= "table" then return end
    for _, kid in ipairs(U.Children(frame)) do
        for _, r in ipairs(U.Regions(kid)) do
            if type(r) == "table" and r.GetObjectType and r:GetObjectType() == "FontString" then G.Fix(r, own) end
        end
        for _, k2 in ipairs(U.Children(kid)) do
            for _, r in ipairs(U.Regions(k2)) do
                if type(r) == "table" and r.GetObjectType and r:GetObjectType() == "FontString" then G.Fix(r, own) end
            end
        end
    end
end

local wrapped = setmetatable({}, { __mode = "k" })  -- its widget table -> its own DualRow under ours

local function Wrap(W)
    if type(W) ~= "table" or wrapped[W] then return end
    local theirs = rawget(W, "DualRow")
    if type(theirs) ~= "function" then return end
    wrapped[W] = theirs
    W.DualRow = function(self, parent, y, left, right, ...)
        if not U.EnglishClient then return theirs(self, parent, y, left, right, ...) end
        local l, r, hit, own = left, right, false, false
        local ok = pcall(function()
            if Known(left) then l, hit = Ours(left), true elseif Known(right) then r, hit = Ours(right), true end
            if hit then own = OwnUk(l ~= left and left or right) G.Check() end
        end)
        if not ok then l, r, hit = left, right, false end
        local frame, h = theirs(self, parent, y, l, r, ...)
        if hit then pcall(FixRow, frame, own) end
        return frame, h
    end
end

-- Its widget table comes with its options addon (load on demand): wrapped as it loads, or now if it is in.
function G.Install()
    G.Check()
    local eui = rawget(_G, "EllesmereUI")
    local W = type(eui) == "table" and rawget(eui, "Widgets") or nil
    if type(W) == "table" and rawget(W, "DualRow") then Wrap(W) end
end

function G.Wrapped(W) return wrapped[W] end     -- for the harness: its own function under ours

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(_, _, name)
    if name ~= "EllesmereUIOptions" then return end
    U.SafeCall(G.Install)
end)
