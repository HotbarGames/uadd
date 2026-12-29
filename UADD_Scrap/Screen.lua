-- UADD - Scrap: its windows, walked by the core walker (U.Walk): its main window (also inside the merchant's window),
-- the popup that edits a tag, the welcome window's pages, its settings page, its buttons at the bank. Each text of
-- theirs that is a whole text of ours shows ours in UADD's Cyrillic font; off and the hold key give the English back.
--   * The welcome window and the settings page are built of the Sushi library's frames, pooled and lent to any
--     addon. So a text is asked only while its frame stands under one of the roots here (Owned), and no answer is kept
--     per FontString.
--   * A tag's row holds its tag (row.tag): the player's tags stay as typed (lesson 13), also one named as Scrap2's own.
--     An item's row: the item's name by UADD's item route. Text boxes: their hint only.
--   * Sushi sizes a header, a card or a checkbox by its text and places the next one under it. Where our text went in
--     after that, the same methods run again on the next frame (Refit), inner groups first; also after off and the
--     hold key. Not in combat (lesson 36).
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD
local find = string.find

local S = {}
ns.Screen = S

local KEY, TITLE, MAXUP, CYR = "scrap", "Scrap", 14, "[\208-\210]"

local function Scrap2Table() local a = rawget(_G, "Scrap2") return type(a) == "table" and a or nil end
local function Field(t, k) return type(t) == "table" and rawget(t, k) or nil end

-- ── The roots ───────────────────────────────────────────────────────────────────────────────────

local function Window()
    local c = rawget(_G, "Scrap2Container")
    return type(c) == "table" and c.Frame or Field(Scrap2Table(), "Frame")
end

local function Welcome()
    local lib = LibStub and LibStub("CustomTutorials-2.1", true)
    local w = Field(Scrap2Table(), "Welcome")
    local list = w and Field(lib, "frames")
    return type(list) == "table" and list[w] or nil
end
S.Welcome = Welcome

-- Its settings page: a canvas the game's settings hold, under a name of its own (a name with its icon, kept English).
local page
local function Page()
    if page then return page end
    local panel = rawget(_G, "SettingsPanel")
    local list = type(panel) == "table" and panel.categoryLayouts or nil
    if type(list) ~= "table" then return nil end
    for cat, layout in pairs(list) do
        local ok, name = pcall(function() return cat:GetName() end)
        if ok and type(name) == "string" and find(name, "Scrap2", 1, true) and type(layout) == "table"
            and type(layout.frame) == "table" then
            page = layout.frame
            return page
        end
    end
    return nil
end
S.Page = Page

local isRoot = setmetatable({}, { __mode = "k" })
local function Roots()
    local list = {}
    local function Put(f)
        if type(f) == "table" and type(f.GetObjectType) == "function" then isRoot[f] = true list[#list + 1] = f end
    end
    Put(Window())
    local w = Welcome()
    Put(w)
    for _, p in ipairs(type(Field(w, "data")) == "table" and w.data or {}) do Put(Field(p, "frame")) end
    Put(Page())
    local b = Field(Field(Scrap2Table(), "Buttons"), "buttons")
    for button in pairs(type(b) == "table" and b or {}) do Put(button) end
    return list
end
S.Roots = Roots

-- Is this frame one of its windows, or in one? (Tips.lua asks too, also before the first walk: none in a fight.)
function S.Owned(o)
    local win, wel = Window(), Welcome()
    for _ = 1, MAXUP do
        if type(o) ~= "table" then return false end
        if isRoot[o] or o == win or o == wel then return true end
        o = U.ParentOf(o)
    end
    return false
end

-- In the list of items?
function S.InItems(o)
    local box = Field(Window(), "ItemsBox")
    for _ = 1, MAXUP do
        if type(o) ~= "table" then return false end
        if o == box then return true end
        o = U.ParentOf(o)
    end
    return false
end

-- ── Sizes ───────────────────────────────────────────────────────────────────────────────────────

local function Run(f, name, ...)
    if type(f[name]) == "function" then pcall(f[name], f, ...) end
end

-- One of Sushi's frames by our text (or its English again), its children first.
local function Size(f, depth)
    if depth > 8 or not U.CanRead(f) then return end
    local kids = rawget(f, "Children")
    if type(kids) == "table" then
        for _, k in ipairs(kids) do if type(k) == "table" and k.GetObjectType then Size(k, depth + 1) end end
        Run(f, "Layout", true)
    elseif type(f.GetFontString) == "function" and f:GetFontString() then
        if rawget(f, "Indicator") and rawget(f, "Art") then                    -- a card
            local w, a, i = f:GetWidth(), { f.Art:GetPoint(1) }, { f.Indicator:GetPoint(1) }
            Run(f, "Layout")
            if a[1] then f.Art:SetPoint(unpack(a)) end                           -- Scrap2 set these closer to its edge
            if i[1] then f.Indicator:SetPoint(unpack(i)) end
            if type(rawget(f, "width")) == "number" and rawget(f, "width") < 1 then f:SetWidth(w) end
        elseif type(f.MinWidth) == "number" and type(f.WidthOff) == "number" and f.GetChecked then     -- a checkbox
            f:SetWidth(math.max(f.MinWidth, f:GetTextWidth() + f.WidthOff))
        elseif rawget(f, "Line") then                                         -- a header
            Run(f, "OnResize")
        end
    end
end

-- A group of Sushi's with all in it; h: how much higher it became.
local function Fit(group)
    local was = group:GetHeight()
    Size(group, 1)
    return group:GetHeight() - was
end
S.Fit = function(f) if type(f) == "table" then Fit(f) end end       -- a pop-up of its own (Module.lua), off too

local pending = false
local function Shown(f)
    local ok, yes = pcall(f.IsVisible, f)
    return ok and U.Yes(yes)
end
local Labels
local function Refit()
    if U.AfterCombat(Refit) then return end
    pending = false
    U.SafeCall(Labels)
    local w = Welcome()
    if w and Shown(w) then
        local group = Field(w, "widget")
        if type(group) == "table" then
            local more = Fit(group)
            if more ~= 0 then w:SetHeight(w:GetHeight() + more) end
        end
    end
    local p = Page()
    if p and Shown(p) then
        for _, f in ipairs(U.Children(p)) do
            if type(rawget(f, "Children")) == "table" then Size(f, 1) end
        end
    end
end
-- Once on the next frame, for however many texts changed.
local function Later()
    if pending or not (C_Timer and C_Timer.After) then return end
    pending = true
    C_Timer.After(0, function() U.SafeCall(Refit) end)
end

-- ── The words ───────────────────────────────────────────────────────────────────────────────────

local again, tries = false, 0
local W
-- A game name was not known yet (its source still loads): look again, a few times.
local function AskAgain()
    if again or tries >= 10 or not (C_Timer and C_Timer.After) then return end
    again, tries = true, tries + 1
    C_Timer.After(1, function() again = false if ns.On() then U.SafeCall(W.Later) end end)
end

local popItem = setmetatable({}, { __mode = "k" })            -- an item's name on a pop-up of its own (S.PopupItem)

local function Lookup(en, fs)
    if type(fs) ~= "table" then return (ns.Words.Translate(en)) end                -- a check asks by text alone
    local row = U.ParentOf(fs)
    if popItem[fs] then
        if not U.SushiPopups.Has(KEY, fs, MAXUP) then return nil, false end
        local uk, wait = ns.Words.Named(en)
        if wait then AskAgain() end
        return uk, false
    end
    if not S.Owned(row) then return nil, false end
    if find(en, CYR) and ns.Bindings.English(en) then Later() return nil, false end      -- Labels, below
    local tag = Field(row, "tag")
    if type(tag) == "table" then return ns.Tags.Of(tag), false end                    -- its name, whole
    local uk, wait = ns.Words.Translate(en)
    if wait then AskAgain() end
    if uk and type(row.FireCalls) == "function" then Later() end                  -- a frame of Sushi's
    return uk, false
end

W = U.Walk({
    key = KEY,
    title = TITLE,
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    Lookup = Lookup,
    -- The player's tag in Ukrainian in its English line; a key binding's name (Labels).
    Mixed = function(t) return ns.Words.Mixed(t) or ns.Bindings.English(t) ~= nil end,
    prefix = { "Scrap2", "CustomTutorials" },
    font = true,
    hints = true,                                               -- the search box's hint, never what is typed
})
S.W = W

-- The name of the item a pop-up of its own asks about: a FontString of Sushi's canvas in the pop-up.
function S.PopupItem(f)
    for _, k in ipairs(type(rawget(f, "Children")) == "table" and f.Children or {}) do
        if type(k) == "table" and not rawget(k, "Children") and type(k.GetFontString) ~= "function" then
            for _, r in ipairs(U.Regions(k)) do
                if r:GetObjectType() == "FontString" then popItem[r] = true W.Hook(r) end
            end
        end
    end
end

-- The rows of key bindings on the welcome window's last page show a name read once from a global, which is ours by
-- then (Bindings.lua): its English goes in, and the walker puts ours over it in our font. Held or off: the global's.
Labels = function()
    local w = Welcome()
    local function Down(f, depth)
        for _, k in ipairs(type(Field(f, "Children")) == "table" and f.Children or {}) do
            if type(k) == "table" then
                local action, label = Field(k, "action"), k.Label
                local name = type(action) == "string" and rawget(_G, "BINDING_NAME_" .. action)
                if type(name) == "string" and type(label) == "table" then
                    local en = ns.Bindings.English(name)
                    if en and not W.Ours(label) or not en and U.Plain(label:GetText()) ~= name then
                        label:SetText(en or name)
                    end
                elseif depth < 4 then
                    Down(k, depth + 1)
                end
            end
        end
    end
    if w and Shown(w) then Down(Field(w, "widget"), 1) end
end

-- Such a row draws the global's name the moment it is made, in the game's font: boxes for a frame (lesson 45). Its
-- class calls UpdateFont last, also when it gives the row back: our name goes out for its English in that same call,
-- and the walker puts ours in with our font. Off, the global is English and this finds nothing.
local bound
local function OnRow(row)
    local label = type(row) == "table" and row.Label
    local t = type(label) == "table" and U.Plain(label:GetText())
    local en = t and find(t, CYR) and ns.Bindings.English(t)
    if en then label:SetText(en) end
end
function S.Rows()
    local lib = LibStub and LibStub("Sushi-3.3", true)
    local class = Field(lib, "Keybinding")
    if not ns.On() or bound == class or type(class) ~= "table" or type(class.UpdateFont) ~= "function" then return end
    bound = class
    hooksecurefunc(class, "UpdateFont", ns.Guard(OnRow))
end

function S.Install()
    if not ns.On() then return end
    tries = 0
    S.Rows()
    W.Install()
end
-- On: walk again; off or held: the English back where ours shows.
function S.Sync()
    W.Sync()
    Later()
end
function S.Remove()
    W.Sync()
    W.Remove()
    U.SafeCall(U.Glue.Restore, KEY)      -- a button's font goes back past its label's setters: its own marks after it
    W.Forget()
    Later()
end
function S.Later() tries = 0 W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
