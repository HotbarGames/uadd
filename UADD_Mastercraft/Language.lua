-- UADD - Mastercraft: «Українська» in Mastercraft's own language menu (the globe button, top right).
--
-- Mastercraft lists its languages as rows: a flag, the name, a tick on the one in use. We add one more
-- row of the same shape under them (LangRow.lua: our own two-colour flag, no image file). Picking it:
-- Mastercraft on its English (its own English row is pressed for that), and our words over it. Picking any
-- other row: the module does nothing, that language is whole, until «Українська» is picked again. The
-- button shows "UA" and our row the tick while ours is in use, also before the list was ever opened.
--
-- Our choice lives in UADD_DB.modules.mastercraft.choice, so it outlives /reload: nil (never picked: on,
-- as on a first install), "uk" or "other". "/uadd mastercraft off" and "on" keep their own switch (enabled);
-- "on" also takes back an "other". Mastercraft's saved data is only read, never written (lesson 14).
-- Since 2.4.2 Mastercraft makes the list on the button's first click, not with its window: the button is
-- known by its own shape, and our row goes in right after the click that made the list (lesson 101).
-- A list that does not look like the one we know is left as it was (lesson 19). None of it is protected,
-- so a pick in combat is Mastercraft's and ours as out of it. Which language it draws in: LangCodes.lua.

local ADDON, ns = ...
local U = UADD
local L = ns.Lang

local done = setmetatable({}, { __mode = "k" })     -- menu -> our entry
local buttons = setmetatable({}, { __mode = "k" })  -- lang button -> true: its Paint and OnClick hooked
local watched = setmetatable({}, { __mode = "k" })  -- Mastercraft's window: OnShow hooked
local pressing = false                             -- we press Mastercraft's English row ourselves

local function Safe(fn) return U.Safe and U.Safe("mastercraft", fn) or fn end
-- A hook that ends our module is not under U.Safe (lesson 19: dead after 5 errors): an error is reported and counted.
local function Guard(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if ok then return end
        U.ReportError(err)
        U.Fault("mastercraft", err)
    end
end
local function Active() return ns.On and ns.On() == true end

-- ── Finding the button and its list ───────────────────────────────────────────────────────────

-- The language button: a Button with :Paint, .code (a FontString) and .arrow; its list may not be made yet.
local function IsButton(b)
    if type(b) ~= "table" or type(rawget(b, "Paint")) ~= "function" or type(rawget(b, "arrow")) ~= "table" then
        return false
    end
    local code, menu = rawget(b, "code"), rawget(b, "menu")
    return type(code) == "table" and type(code.SetText) == "function" and (menu == nil or type(menu) == "table")
end

-- Its list, made: a frame with .rows and :Paint, an English row, no Ukrainian of its own.
local function Menu(b)
    if not IsButton(b) then return end
    local menu = rawget(b, "menu")
    local rows = type(menu) == "table" and rawget(menu, "rows")
    if type(rows) ~= "table" or #rows < 2 or type(rawget(menu, "Paint")) ~= "function" then return end
    local en
    for _, r in ipairs(rows) do
        if type(r) ~= "table" or type(rawget(r, "code")) ~= "string" or type(rawget(r, "label")) ~= "table"
            or type(r.GetPoint) ~= "function" or type(r.HookScript) ~= "function" then return end
        if r.code == "en" then en = r end
        if r.code == "uk" then return end                       -- Mastercraft has its own Ukrainian now
    end
    if not en then return end
    return menu, rows, en
end

local function Find(root, depth, left)
    if depth > 4 or left[1] <= 0 then return end
    for _, kid in ipairs(U.Children(root)) do
        left[1] = left[1] - 1
        if IsButton(kid) then return kid end
        local hit = Find(kid, depth + 1, left)
        if hit then return hit end
    end
end

-- ── Our row ───────────────────────────────────────────────────────────────────────────────────

local function Paint(menu, hover)
    local e = done[menu]
    if not e or not U.Yes(e:IsShown()) then return end         -- a secret answer: not shown (lesson 98)
    local on = Active()
    local rows = rawget(menu, "rows")
    local onC, offC
    for _, r in ipairs(rows) do                     -- the colours Mastercraft just used
        local tick = rawget(r, "tick")
        local shown = type(tick) == "table" and tick.IsShown and U.Yes(tick:IsShown())
        if shown then onC = { r.label:GetTextColor() } elseif r ~= hover then offC = offC or { r.label:GetTextColor() } end
    end
    if on then
        for _, r in ipairs(rows) do
            local tick = rawget(r, "tick")
            if r.code == "en" and type(tick) == "table" and tick.Hide then
                tick:Hide()
                if offC and r ~= hover then r.label:SetTextColor(unpack(offC)) end
            end
        end
    end
    local c = (on or hover == e) and onC or offC
    if c then e.label:SetTextColor(unpack(c)) end
    if e.tick then e.tick:SetShown(on) end
    e.hl:SetShown(hover == e)
end

-- "UA" while ours is in use; a list made that we did not take (not the shape we know) keeps its own code.
local function ButtonPaint(b)
    local menu = rawget(b, "menu")
    if menu ~= nil and not done[menu] then return end
    if Active() then b.code:SetText("UA") end
end

-- Seen Mastercraft in another language (its menu, its language command, its setup): that is the player's
-- pick. Any of our words still left on its strings go (ns.End: each drawn again by Mastercraft itself).
-- Only when sure: a code it does not know is no pick of another language (it draws English then).
function L.Check()
    local db = ns.db
    local lang, sure = L.MastercraftLang()
    if db and db.choice ~= "other" and sure and lang ~= "en" then
        db.choice = "other"
        if ns.End then ns.End() end
    end
end

local function Pick(menu, en)
    local db = ns.db
    if not db then return end
    menu:Hide()
    db.enabled = true
    db.choice = "uk"
    if not L.MastercraftEnglish() then              -- Mastercraft's own English row does the switch
        local fn = en:GetScript("OnClick")
        if type(fn) == "function" then
            pressing = true
            local ok = pcall(fn, en, "LeftButton", false)
            pressing = false
            if not ok then return end
        end
    end
    if ns.Begin then ns.Begin() end
    L.Redraw()
end

local function Other(row)
    if pressing or not ns.db then return end
    ns.db.choice = "other"                          -- before Mastercraft switches, so our words are gone
    if ns.End then ns.End() end                     -- and its new language is whole
    L.Redraw()
end

local function Add(menu, rows, en)
    local e
    local step
    e, step = L.Row(menu, rows, { OnEnter = Safe(function() menu:Paint(e) end),
        OnLeave = Safe(function() menu:Paint() end), OnClick = Safe(function() Pick(menu, en) end) })
    if not e then return end
    local h = menu:GetHeight()
    if type(h) ~= "number" or U.Secret(h) then e:Hide() return end    -- a secret height: no row of ours (lesson 98)
    menu:SetHeight(h + step)
    done[menu] = e
    hooksecurefunc(menu, "Paint", Safe(Paint))
    for _, r in ipairs(rows) do r:HookScript("PreClick", Guard(Other)) end
    return e
end

-- The button's list, made now or before: our row in it, once per list.
local function Adopt(b)
    local menu, rows, en = Menu(b)
    if not menu then                                -- a list made that we do not know: its own code back
        if rawget(b, "menu") ~= nil then pcall(b.Paint, b) end
        return
    end
    if done[menu] then return end
    L.Learn(rows)
    if Add(menu, rows, en) then L.Redraw() end
    L.Check()
end

-- Mastercraft's window now: its language button, once per button (a new window style builds a new one).
-- Mastercraft sets the window's own OnShow after it made it, and SetScript drops a hook put on before:
-- so ours goes on again after each such SetScript.
local OnShow = Safe(function() L.Install() end)
local rehooking = false
local function Watch(root)
    if type(root) ~= "table" or type(root.HookScript) ~= "function" or watched[root] then return end
    watched[root] = true
    root:HookScript("OnShow", OnShow)
    if type(root.SetScript) == "function" then
        hooksecurefunc(root, "SetScript", function(self, kind)
            if kind ~= "OnShow" or rehooking then return end
            rehooking = true
            pcall(self.HookScript, self, "OnShow", OnShow)
            rehooking = false
        end)
    end
end

function L.Install()
    if not ns.db or not ns.Ready or not ns.Ready() then return end
    local before = Active()
    L.Check()
    local root = rawget(_G, "MastercraftFrame")
    if type(root) ~= "table" then return end
    Watch(root)
    local b = Find(root, 1, { 400 })
    if not b or buttons[b] then return end
    buttons[b] = true
    hooksecurefunc(b, "Paint", Safe(function(x) L.Drawn(x.code:GetText()) L.Check() ButtonPaint(x) end))
    b:HookScript("OnClick", Safe(function() Adopt(b) end))   -- the click that makes the list (2.4.2)
    Adopt(b)                                                  -- a list made with the window (before 2.4.2)
    pcall(b.Paint, b)
    -- its codes now known: a saved code it does not know turned out to be English (ours on), or another
    -- language it really draws (the player's pick)
    L.Check()
    if not before and Active() and ns.Begin then ns.Begin() L.Redraw() end
end

-- The button and the list painted again (after on, off, or a pick).
function L.Redraw()
    for b in pairs(buttons) do
        pcall(b.Paint, b)
        local menu = rawget(b, "menu")
        if menu ~= nil and done[menu] then pcall(menu.Paint, menu) end
    end
end

-- Mastercraft makes its window the first time it opens, after login: we learn of it by its name, one
-- compare per new frame of the game (the core hook, under U.SafeCall: lesson 35).
U.OnNewFrame(function(_, name)
    if name ~= "MastercraftFrame" then return end
    Watch(rawget(_G, "MastercraftFrame"))
end)

function L.Entry()                                 -- for the harness: our row, if it is there
    for b in pairs(buttons) do
        local menu = rawget(b, "menu")
        if menu ~= nil and done[menu] then return done[menu] end
    end
end
