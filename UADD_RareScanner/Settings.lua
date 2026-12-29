-- RareScanner's own settings window (RSSettingsFrame, since 1.60): our font on its texts, and our words on those it reads
-- only once.
--   * Its options are AceConfig pages drawn into columns (APPS): UADD/AceFont.lua serves them, registered before the
--     first one is drawn. RareScanner's own widget types keep their text where AceFont does not look (Widgets).
--   * The rest (its list of pages, tool bar, foot, alert's preview, side panels) is walked by Window.lua when it is
--     opened, on another page or drawn again: never game-wide. An edit box is the player's: only its grey hint is looked at.
--   * Texts read once, while it loads or as a panel is made (Window.lua PREFIXES, ONCE): by whole text, only where the
--     window itself writes (never a list's row or the preview's name: what the player typed stays), both ways.
--   * Lists of options made while it loads (VALUES): changed in place only when each entry is one of those texts, never
--     a list of names the player gave.
--   * Held, off, on: those texts go both ways here, the page is drawn again. Not while the player types in it or has a
--     text there not saved yet (a new drawing would drop it): then the page keeps its words until it is drawn next.
-- The hooks: Fonts.lua's Install, Sync and Restore call these. An error leaves the English (U.SafeCall).

local _, ns = ...
local U, F, W = UADD, ns.Fonts, ns.Window
local Win, Fight, Kind, Known, Word = W.Win, W.Fight, W.Kind, W.Known, W.Word
local loaded, mine, back, texts, buttons, lists = W.loaded, W.mine, W.back, W.texts, W.buttons, W.lists

local CYR = "[\208-\210]"
local KEY = "rarescanner"
local APPS = { "RareScanner Settings", "RareScanner Settings 2", "RareScanner Custom NPC" }
local served = {} for _, app in ipairs(APPS) do served[app] = true end
local INPUT = { EditBox = true, MultiLineEditBox = true, RSSettingsMultiLine = true }
local inputs = setmetatable({}, { __mode = "k" })    -- those widgets of its columns
local hooked, fed, menus = false, false, false

-- ── Its option columns ────────────────────────────────────────────────────────────────────────

-- RareScanner's own widget types: a text on the widget's frame, on its accept button (the game's word), in the rows of
-- the About page.
local function Widgets(w, app)
    if type(w) ~= "table" then return end
    local function Put(fs)
        local t = Kind(fs) == "FontString" and U.Plain(fs:GetText())
        if t and t:find(CYR) then UADD.AceFont.Set(fs, app, w) end
    end
    if INPUT[w.type] then inputs[w] = true end
    if w.type == "InlineGroup" then Put(w.titletext) end        -- no app name on these two: AceFont cannot know them
    if w.type == "LSM30_Marker" or type(w.type) == "string" and w.type:find("Marker") then Put(w.frame and w.frame.label) end
    if type(w.type) == "string" and w.type:find("^RSSettings") and w.frame then
        for _, g in ipairs(U.Regions(w.frame)) do Put(g) end
        Put(w.frame.Text)
        if w.type == "RSSettingsMultiLine" and w.button then ns.Explorer.Game(w.button:GetFontString(), "ACCEPT", "ui.accept") end
        for _, r in ipairs(w.type == "RSSettingsAbout" and w.frame.rows or {}) do        -- its rows: made once
            if ns.WordsWanted() then Known() Word(r.Label) end
            Put(r.Label)
        end
    end
    for _, c in ipairs(type(w.children) == "table" and w.children or {}) do Widgets(c, app) end
end

-- A list of options made while its files loaded: all of its texts known, or it is left alone. NAMES: the lists of names
-- the player gave (saved styles), by their place (group.option): never changed, whatever they say (lesson 13).
local NAMES = { ["saved.list"] = true }
local function List(values)
    for _, v in pairs(values) do if type(v) ~= "string" or not loaded[v] then return end end
    for k, v in pairs(values) do
        lists[#lists + 1] = { t = values, k = k, en = v, uk = loaded[v] }
        values[k] = loaded[v]
    end
end
local function Options(o, depth, group)
    if type(o) ~= "table" or depth > 8 then return end
    for key, sub in pairs(type(o.args) == "table" and o.args or {}) do
        local values = type(sub) == "table" and sub.values
        if type(values) == "table" and not NAMES[tostring(group) .. "." .. tostring(key)] then List(values) end
        Options(sub, depth + 1, key)
    end
end
local wraps = setmetatable({}, { __mode = "k" })
local function WrapApps()
    local reg = LibStub and LibStub("AceConfigRegistry-3.0", true)
    local new = false
    for _, app in ipairs(APPS) do
        local get = reg and type(reg.tables) == "table" and reg.tables[app]
        if type(get) == "function" and not wraps[get] then
            local function wrapped(...)
                local t = get(...)
                if ns.WordsWanted() then U.SafeCall(function() Known() Options(t, 1) end) end
                return t
            end
            wraps[wrapped], reg.tables[app], new = true, wrapped, true
        end
    end
    return new
end

-- ── Its dropdown menus ────────────────────────────────────────────────────────────────────────

local function Draw(button, en, uk) U.MenuRow(button, en, uk) end
local function Rows(root, depth)
    if depth > 4 or type(root) ~= "table" or type(root.EnumerateElementDescriptions) ~= "function" then return end
    local ok, it, st, at = pcall(root.EnumerateElementDescriptions, root)
    if not ok or type(it) ~= "function" then return end
    for _, d in it, st, at do
        local got, t = pcall(MenuUtil.GetElementText, d)
        t = got and U.Plain(t) or nil
        local uk = t and (t:find(CYR) and t or loaded[t])
        if uk and type(d.AddInitializer) == "function" then
            d:AddInitializer(U.MenuDrawer(KEY, Draw, back[uk] or mine[uk] or t, uk, ns.WordsWanted))
        end
        Rows(d, depth + 1)
    end
end
local function OnMenu(_, owner, root)
    local w, x = Win(), owner
    if not w or not ns.WordsWanted() or not w:IsVisible() then return end
    for _ = 1, 12 do
        if x == w then Known() return Rows(root, 1) end
        x = type(x) == "table" and U.CanRead(x) and x.GetParent and x:GetParent() or nil
        if not x then return end
    end
end

-- ── Hooks, hold key, off ──────────────────────────────────────────────────────────────────────

local function Typing(w)                             -- the player types in it, or typed a text not saved yet
    for i in pairs(inputs) do
        local b = i.button                           -- shown, or enabled, only while such a text waits
        if i.frame:IsVisible() and b and b:IsShown() and (i.type == "EditBox" or b:IsEnabled()) then return true end
    end
    local box = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
    while type(box) == "table" do
        if box == w then return true end
        box = U.CanRead(box) and box.GetParent and box:GetParent()
    end
end
local function Again()                               -- the shown page drawn again in the words of now
    local w = Win()
    if not w or not w:IsVisible() or Fight() or ns.On() and Typing(w) then return end   -- off: always, its font goes too
    for _, m in ipairs({ "RefreshPreview", "RefreshOptions", "UpdateStatus" }) do   -- the first: its alert too, on its pages
        if type(w[m]) == "function" then U.SafeCall(w[m], w) end
    end
    if type(w.Gallery) == "table" and w.Gallery:IsShown() then U.SafeCall(w.Gallery.RefreshPage, w.Gallery) end
end

-- After one of its functions that draw. `parts`: all it changes; nil: the whole window. RefreshPreview runs on each frame
-- of a drag, with UpdateStatus on each step of a slider (lesson 84).
local function Drawn(parts)
    if not ns.On() then return end
    if WrapApps() and ns.WordsWanted() then Again() parts = nil end
    if parts then W.Look(parts()) else W.Look() end
end
local PARTS = {
    RefreshPreview = function() local w = Win() return w.Canvas, w.SampleTooltip end,   -- RefreshAlert runs inside it
    UpdateStatus = function() return Win().Footer end,
}

local install, sync, restore = F.Install, F.Sync, F.Restore

function F.Install()
    install()
    local w = Win()
    if not w then return end
    for _, app in ipairs(APPS) do UADD.AceFont.Register(app, ns.On) end
    if not hooked then
        hooked = true
        U.HookScript(w, "OnShow", function() U.SafeCall(Drawn) end)   -- it draws its page anew each time by itself
        for _, m in ipairs({ "SelectSection", "RefreshPreview", "RefreshOptions", "UpdateStatus" }) do
            if type(w[m]) == "function" then hooksecurefunc(w, m, function() U.SafeCall(Drawn, PARTS[m]) end) end
        end
    end
    local acd = LibStub and LibStub("AceConfigDialog-3.0", true)
    if not fed and acd and type(acd.FeedGroup) == "function" then
        fed = true
        hooksecurefunc(acd, "FeedGroup", function(_, app, _, container)
            if served[app] and ns.On() then U.SafeCall(Widgets, container, app) end
        end)
    end
    if not menus and type(Menu) == "table" and type(Menu.PopulateDescription) == "function" then
        menus = true
        hooksecurefunc(Menu, "PopulateDescription", function(...) U.SafeCall(OnMenu, ...) end)
    end
end

local function ListsBack()
    for i = #lists, 1, -1 do
        local r = lists[i]
        if r.t and r.t[r.k] == r.uk then r.t[r.k] = r.en
        elseif r.f and r.f.defaultText == r.uk then r.f:SetDefaultText(r.en) end
        lists[i] = nil
    end
end

function F.Sync()
    local on = ns.WordsWanted()
    if Win() then
        if not on then
            U.SafeCall(ListsBack)
            for fs, p in pairs(texts) do
                if fs:GetText() == p[2] then fs:SetText(p[1]) end
                texts[fs] = nil
            end
        end
        wipe(loaded)
        U.SafeCall(Again)
    end
    sync()
    if on then U.SafeCall(W.Look) end
end

function F.Restore()
    restore()
    for b in pairs(buttons) do U.ButtonBack(b) buttons[b] = nil end
    for _, app in ipairs(APPS) do UADD.AceFont.Stop(app) end
end
