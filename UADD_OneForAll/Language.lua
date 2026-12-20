-- UADD - OneForAll: «Українська» in OneForAll's own language list (Settings > General > Language, lesson 101).
--
-- OneForAll shows every drop-down in ONE list frame of its own (UI.OpenDropDown: a nameless child of UIParent,
-- made on the first open, its rows reused by each list). A post-hook on that function (the addon's table,
-- _G.OneForAll.UI) knows its language list by the options it is given (OneForAll.LANGUAGES itself) and puts one more
-- row under its rows: ours, the same size, tick and colours. Any other list hides our row. OneForAll's rows have no
-- flags, so ours has none either.
--   * Ours picked: our module on. OneForAll on its English: when it saved another language, its own pick function
--     (the one its list was opened with) is given "enUS", so its own code saves it and offers its reload (out of
--     combat only: its reload box has a secure button; lesson 36). Our words come after that reload.
--   * Another row picked (PreClick, before its own OnClick): the module steps aside at once (ns.End), that language
--     whole; its own code saves it and offers the reload.
--   * The choice is ours to keep: UADD_DB.modules.oneforall.choice: nil (never picked: on, a first install), "uk" or
--     "other". OneForAll's saved data is only read here (lesson 14). A change of its language needs a reload, so
--     Module.lua reads it at login: drawn in another language then, that is the player's pick ("other").
--   * Its pick button's label ("<language>  v") reads «Українська» while ours is on: Screen.lua asks Lang.Label.
-- A list that is not the shape we know (rows, texts, ticks, an English row, no Ukrainian of its own) is left as it was.

local _, ns = ...
local U = UADD

local Lg = {}
ns.Lang = Lg

Lg.NAME = "Українська"
Lg.EN_NAME = "Ukrainian"          -- the row's name when no Cyrillic font takes (never boxes)
local OFF = { 0.92, 0.90, 0.84 }  -- a row not picked, as OneForAll colours it
local ON = { 1, 0.82, 0.2 }       -- the picked row, when its own English row gives no colour to copy
local TAIL = "  |cff9d9d9dv|r"    -- after the language's name on its pick button

local list                        -- its list frame, once seen
local entry                       -- our row in it
local hooked = {}                 -- its rows with our PreClick (its one list's rows: never freed, a few)
local open = { lang = false }     -- the list shown now: lang (ours is in it), pick (its pick function), en (its row)
local pressing = false
local installed = false

local function OFA()
    local F = rawget(_G, "OneForAll")
    return type(F) == "table" and F or nil
end
local function Langs() local F = OFA() return F and rawget(F, "LANGUAGES") end

-- Ours is the player's choice (the tick on our row); the module draws only while OneForAll draws English too.
function Lg.Wanted()
    local db = ns.db
    return db ~= nil and db.enabled == true and db.choice ~= "other"
end

-- ── Our row ───────────────────────────────────────────────────────────────────────────────────

-- The row's name as U.MenuRow does it: our Cyrillic font first, read back; the text through CharFix; no font took,
-- a letter it cannot draw, or not ours as read back: "Ukrainian" in its own font.
function Lg.Name(fs)
    local ok, took = pcall(U.CyrOnLocked, fs)
    if ok and took and U.IsCyrFont((fs:GetFont())) then
        local s, uses, good = Lg.NAME, nil, true
        if U.CharFix then s, _, uses = U.CharFix.Fix(Lg.NAME, (fs:GetFont()), true) end
        for _, u in ipairs(uses or {}) do
            if u[2] == "keep" then good = false end
        end
        if good then
            fs:SetText(s)
            if U.Plain(fs:GetText()) == s then return true end
        end
    end
    fs:SetText(Lg.EN_NAME)
    return false
end

local function Colour(fs, c) fs:SetTextColor(c[1], c[2], c[3]) end

local function Paint()
    if not entry or not open.lang then return end
    local on = Lg.Wanted()
    local en = open.en
    if on and en then
        if U.Yes(en.check:IsShown()) then                     -- a secret answer: not shown (lesson 98)
            local r, g, b = en.text:GetTextColor()
            if type(r) == "number" and not (U.Secret(r) or U.Secret(g) or U.Secret(b)) then ON = { r, g, b } end
            en.check:Hide()
        end
        Colour(en.text, OFF)
    end
    entry.check:SetShown(on)
    Colour(entry.label, on and ON or OFF)
end

-- OneForAll on its English through its own pick function: out of combat only (its reload box).
local function Press()
    if U.AfterCombat(function() U.SafeCall(Press) end) then return end
    local db, pick = ns.db, open.pick
    if not db or db.choice ~= "uk" or type(pick) ~= "function" then return end
    if ns.OfaLanguage and ns.OfaLanguage() == "enUS" then return end
    pressing = true
    pcall(pick, "enUS")
    pressing = false
end

local function Pick()
    local db = ns.db
    if not db then return end
    if list then list:Hide() end
    db.enabled = true
    db.choice = "uk"
    Press()
    if ns.Begin then ns.Begin() end                 -- nothing until OneForAll draws English (Module.lua On)
end

local function Other()
    if pressing or not open.lang or not ns.db or ns.db.choice == "other" then return end
    ns.db.choice = "other"                          -- before its own OnClick: our words gone, its language whole
    if ns.End then ns.End() end
end

local function Make(m, w)
    local e = CreateFrame("Button", nil, m)
    e:SetHeight(22)
    local hi = e:CreateTexture(nil, "HIGHLIGHT")
    hi:SetAllPoints()
    hi:SetColorTexture(0.90, 0.66, 0.22, 0.18)
    e.check = e:CreateTexture(nil, "OVERLAY")
    e.check:SetSize(14, 14)
    e.check:SetPoint("LEFT", 5, 0)
    e.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    e.check:Hide()
    Lg.making = true                                -- our row's name: never its list's text (Menus.lua Take)
    e.label = e:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    Lg.making = false
    e.label:SetPoint("LEFT", 22, 0)
    Lg.Name(e.label)
    e:SetScript("OnClick", function() U.SafeCall(Pick) end)
    return e
end

-- ── Its list ──────────────────────────────────────────────────────────────────────────────────

-- Its list frame: the one UIParent child with rows whose owner is the button just clicked (looked for once).
local function Find(owner)
    if list and rawget(list, "owner") == owner then return list end
    if list then return nil end
    local n = 0
    for _, kid in ipairs(U.Children(UIParent)) do
        n = n + 1
        if n > 4000 then return nil end
        if type(rawget(kid, "rows")) == "table" and rawget(kid, "owner") == owner then
            list = kid
            return kid
        end
    end
end

-- Its rows for these options, the shape we know: (the rows, its English row), or nil.
local function Rows(m, options)
    local rows, en = rawget(m, "rows"), nil
    if type(rows) ~= "table" or #options < 2 or #rows < #options then return end
    for i, o in ipairs(options) do
        local r = rows[i]
        if type(o) ~= "table" or type(r) ~= "table" or type(rawget(r, "text")) ~= "table"
            or type(rawget(r, "check")) ~= "table" or type(r.HookScript) ~= "function" then return end
        if o.key == "enUS" then en = r end
        if type(o.key) == "string" and o.key:find("^uk") then return end   -- OneForAll has its own Ukrainian now
    end
    if en then return rows, en end
end

local function Opened(owner, options, _, pick)
    local isLang = options ~= nil and options == Langs()
    if not isLang then
        open.lang, open.pick, open.en = false, nil, nil
        if entry then entry:Hide() end
        return
    end
    local m = Find(owner)
    if not m then return end
    local rows, en = Rows(m, options)
    if not rows then
        if entry then entry:Hide() end
        return
    end
    open.lang, open.pick, open.en = true, pick, en
    entry = entry or Make(m, m:GetWidth())
    local w = m:GetWidth() or 200
    local need = math.ceil((entry.label:GetStringWidth() or 0) + 22 + 10 + 8)
    if need > w then
        w = need
        m:SetWidth(w)
        for i = 1, #options do rows[i]:SetWidth(w - 8) end
    end
    entry:ClearAllPoints()
    entry:SetPoint("TOPLEFT", 4, -4 - #options * 22)
    entry:SetWidth(w - 8)
    entry:Show()
    m:SetHeight((#options + 1) * 22 + 8)
    for i = 1, #options do
        if not hooked[rows[i]] then
            hooked[rows[i]] = true
            rows[i]:HookScript("PreClick", function() U.SafeCall(Other) end)
        end
    end
    Paint()
end

-- At login (Module.lua Ready), on an English client, whatever the choice: ours must be in its list to be picked.
function Lg.Install()
    if installed then return end
    local F = OFA()
    local UI = F and rawget(F, "UI")
    if type(UI) ~= "table" or type(rawget(UI, "OpenDropDown")) ~= "function" or type(Langs()) ~= "table" then return end
    installed = true
    hooksecurefunc(UI, "OpenDropDown", function(...) U.SafeCall(Opened, ...) end)
end

-- Its pick button's label while ours is on: «Українська» and its own tail (Screen.lua's Lookup asks; the walker puts
-- our font on it and its English back at off and while held). nil: not that label.
function Lg.Label(fs, s)
    if not Lg.Wanted() or type(s) ~= "string" or s:sub(-#TAIL) ~= TAIL then return nil end
    local p = type(fs) == "table" and type(fs.GetParent) == "function" and fs:GetParent()
    if type(p) ~= "table" or type(rawget(p, "SetLabel")) ~= "function" then return nil end
    for _, l in ipairs(Langs() or {}) do
        if l.key == "enUS" and s == tostring(l.label) .. TAIL then return Lg.NAME .. TAIL end
    end
    return nil
end

function Lg.Entry() return entry end                -- for the checks
function Lg.Repaint() Paint() end
