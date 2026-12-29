-- UADD - BetterBlizzFrames: its settings pages and windows, walked by the core walker (U.Walk): each text of theirs that
-- Words.lua knows shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours
-- still shows (lesson 23).
--   * Roots: its main page (a global), its other pages through the category it registered with the game's settings
--     (lesson 30), its windows by name, and windows with no name through the setting that opens them (Seen: a widget's
--     bbfPopups). A window made on first open starts a walk by its name's prefix.
--   * All pages are built by one call (BBF.LoadGUI): a post-hook there starts the walk, so all its own reading and
--     measuring at build time is done on its English.
--   * The addon sets a font by hand after our text (its own GUI font setting, decision 10): each text we answered gets
--     a SetFont post-hook (lesson 83). Ours goes on again while ours shows. The setting remembers the font it first
--     met on a text: when that was ours, the text's own font (kept here before ours went on) goes back at once, so
--     its English never stays in our font.
--   * Never touched: text boxes (the walker skips them), a page's frame.name (its code compares it; its name in the
--     game's list: Pages.lua), list rows with the player's spells and notes (by the row's own data, lesson 13).
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD
local find = string.find

local S = {}
ns.Screen = S

local KEY = "bbf"
local WINDOWS = { "BBFSearchFrame", "BBFIntro", "BBFMoveNamesWindow", "BBFDarkModeEliteWindow", "ClassOptionsFrame",
    "BBFClassicFramesWindow", "NoPortraitOptionsFrame", "BBFCastbarTargetTextOptionsFrame", "BBFComboSliderWindow",
    "BBFPrdResourceOptionsFrame", "BBFSecondResourceClassFrame", "BBFMinimapTweaksOptionsFrame", "IconChangeWindow",
    "BBFAuraTextWindow", "BBFActionBarCDTextWindow", "BBFActionBarRangeWindow", "BBFInterruptRangeWindow",
    "BBFIconTweaksWindow", "BBFArenaNamesWindow", "BBFOverShieldsWindow", "BBFPlayerDispelGlowWindow",
    "BBFQueueTimerWindow", "BBFFormatNumbersWindow", "BBFBigDebuffsWindow", "BBFLossOfControlWindow",
    "BBFPetHappinessOptionsFrame", "BBFRemoveNameBorderWindow", "BBFQuestXpBarWindow", "BBFCalmerCombatGlowWindow",
    "BBF_playerCastBarTimerOptionsFrame", "BBF_targetCastBarTimerOptionsFrame", "BBF_focusCastBarTimerOptionsFrame",
    "BBF_partyCastBarTimerOptionsFrame", "BBFCastOnMeWindow", "BBFDurationOnIconWindow", "BBFShortDurationWindow" }
local PREFIX = { "BBF", "ClassOptionsFrame", "NoPortraitOptionsFrame", "IconChangeWindow" }

local function Weak() return setmetatable({}, { __mode = "k" }) end
local extra, W = Weak(), nil                       -- windows with no name of their own, met on a walk

local function BBF() local b = rawget(_G, "BBF") return type(b) == "table" and b or nil end

-- ── Where its pages are ──────────────────────────────────────────────────────────────────────

local function Call(x, m, ...)
    if not U.CanRead(x) or type(x[m]) ~= "function" then return nil end
    local ok, v = pcall(x[m], x, ...)
    return ok and v or nil
end
local function PageOf(cat)
    local lay = Call(rawget(_G, "SettingsPanel"), "GetLayout", cat)
    local f = Call(lay, "GetFrame") or type(lay) == "table" and rawget(lay, "frame") or nil
    return type(f) == "table" and f or nil
end

local function Roots()
    local list, seen = {}, {}
    local function Add(f)
        if type(f) == "table" and not seen[f] then seen[f] = true list[#list + 1] = f end
    end
    Add(rawget(_G, "BetterBlizzFrames"))
    local b = BBF()
    local cat = b and rawget(b, "category")
    if type(cat) == "table" then
        Add(PageOf(cat))
        local subs = Call(cat, "GetSubcategories")
        if type(subs) == "table" then for i = 1, #subs do Add(PageOf(subs[i])) end end
    end
    if b then
        Add(rawget(b, "guiCustomCode"))
        Add(rawget(b, "guiSupport"))
    end
    for _, name in ipairs(WINDOWS) do Add(rawget(_G, name)) end
    for f in pairs(extra) do Add(f) end
    return list
end
S.Roots = Roots

-- A list row of its (a spell, a note, what a chosen spell is): by its own data, never by its words.
local function Row(f)
    return rawget(f, "npcData") ~= nil or rawget(f, "sliderText") ~= nil
        or (rawget(f, "spellID") ~= nil and rawget(f, "del") ~= nil)
end

-- A window's title it read from a setting on screen is our Ukrainian already: its English first, then the walker
-- answers it as any other (its font, the hold key and off then work for it too).
local function Title(f)
    local box = rawget(f, "TitleContainer")
    local fs = type(box) == "table" and rawget(box, "TitleText")
    if type(fs) ~= "table" or W.Ours(fs) then return end
    local t = U.Plain(fs:GetText())
    local en = t and find(t, "[\208-\210]") and ns.Turn.English(t)
    if en then fs:SetText(en) end
end

local queued, soon = {}, false
local function Found()
    soon = false
    local list = queued
    queued = {}
    if not ns.On() then return end
    for i = 1, #list do W.Walk(list[i]) end
end

-- Each frame a walk meets: its windows, its place in the search, its measured neighbours. One look a frame.
local met, buttons = Weak(), Weak()
local function Seen(f)
    if met[f] == nil then
        met[f] = true
        if type(f.GetNormalFontObject) == "function" and type(f.SetNormalFontObject) == "function" then buttons[f] = true end
        if rawget(f, "TitleContainer") then U.SafeCall(Title, f) end
        if ns.Fit then U.SafeCall(ns.Fit.Seen, f) end
    end
    local pops = rawget(f, "bbfPopups")
    if type(pops) == "table" then
        for p in pairs(pops) do
            if type(p) == "table" and not extra[p] then
                extra[p] = true
                queued[#queued + 1] = p
                if not soon and C_Timer and C_Timer.After then soon = true C_Timer.After(0, ns.Guard(Found)) end
            end
        end
    end
    if ns.Search then U.SafeCall(ns.Search.Seen, f) end
end

local function Skip(f)
    if type(f) ~= "table" then return true end
    if Row(f) then return true end
    U.SafeCall(Seen, f)
    return false
end

-- ── The font it sets by hand ─────────────────────────────────────────────────────────────────

local first, swapped, fontHooked, refixing = Weak(), Weak(), Weak(), false
local function CyrFont(fs)
    local ok, path = pcall(fs.GetFont, fs)
    return ok and U.IsCyrFont(path)
end
local function Setting()
    local db = rawget(_G, "BetterBlizzFramesDB")
    return type(db) == "table" and db.guiFontEnabled and true or false
end
-- The label's own font: its object, then its file over a file of ours the setting put on by hand (FontBack leaves that
-- one). The setting on: at the size it set.
local function Own(fs, was)
    local on, _, size = Setting(), fs:GetFont()
    if not on then size = was.size end
    if was.object then pcall(U.SetFontObject, fs, was.object) end
    if (on or was.own or not was.object or CyrFont(fs)) and was.path and size then
        pcall(U.SetFontSelf, fs, was.path, size, was.flags or "")
    end
end
local function Refont(fs, walk)
    if refixing or (U.Hooks and U.Hooks.Busy and U.Hooks.Busy()) then return end
    if walk.Ours(fs) then
        local cyr = CyrFont(fs)
        if cyr and (not swapped[fs] or not first[fs] or Setting()) then return end
        swapped[fs] = not cyr or nil
        refixing = true
        -- the setting is off and gave "back" ours: its own font (for off), and ours on it again just below
        local was = cyr and first[fs]
        if was then Own(fs, was) end
        local ok, err = pcall(walk.Apply, fs)
        refixing = false
        if not ok then error(err, 0) end
        return
    end
    -- its English, and the font it "gave back" is ours: the label's own font from before ours
    local was = first[fs]
    if not was or not CyrFont(fs) then return end
    if U.FontsKept and U.FontsKept(fs) and U.originalShown and ns.On() then return end     -- the key is held: ours stays
    local t = U.Plain(fs:GetText())
    if t and find(t, "[\208-\210]") then return end
    refixing = true
    pcall(Own, fs, was)
    refixing = false
end
-- Off, after the setting was used: a file of ours it put on by hand (at each opening of a page) is under no record.
local function LabelsBack()
    refixing = true
    for fs, was in pairs(first) do
        local t = CyrFont(fs) and U.Plain(fs:GetText())
        if t and not find(t, "[\208-\210]") then pcall(Own, fs, was) end
    end
    refixing = false
end
-- walk: whose text it is (this walker, or the named strings' in Hud.lua, or a popup's).
function S.HookFont(fs, walk)
    if fontHooked[fs] or not ns.On() or type(fs) ~= "table" or type(fs.SetFont) ~= "function" or U.Locked(fs) then return end
    if not CyrFont(fs) then
        local ok, was = pcall(U.SaveFont, fs)
        if ok and type(was) == "table" then first[fs] = was end
    end
    fontHooked[fs] = true
    hooksecurefunc(fs, "SetFont", ns.Guard(function(x) Refont(x, walk) end))
end

-- ── The walker ───────────────────────────────────────────────────────────────────────────────

local function Miss(en, fs)
    if type(U.Missed) ~= "function" or (InCombatLockdown and InCombatLockdown()) then return end
    pcall(U.Missed, KEY, en, fs)
end
S.Miss = Miss

-- What each walker of this module asks for a text of its.
function S.Lookup(en, fs, walk)
    if not U.Plain(en) then return nil end                          -- first (lesson 35)
    local uk = ns.Fit.Title(en, fs) or ns.Words.Translate(en)
    if uk then
        if type(fs) == "table" then pcall(S.HookFont, fs, walk) pcall(ns.Search.Late, fs) end
        return uk
    end
    if ns.Words.P.asked then return nil, false end                  -- a game name not known yet: asked again
    Miss(en, fs)
    return nil
end

W = U.Walk({
    key = KEY,
    title = "BetterBlizzFrames",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = Skip,
    Lookup = function(en, fs) if not ns.Menu.Sound(fs) then return S.Lookup(en, fs, W) end end,
    prefix = PREFIX,
    font = true, hints = true, Mixed = function(t) return ns.Turn.Mixed(t) end,
    depth = 30,                                    -- page, scroll frame, content, box, widget, its parts
    maxFrames = 12000,                             -- every page at once: about 465 checkboxes, 145 sliders, 73 menus
})
S.W = W

-- A text made later on a frame already walked (a list its timer fills): one walk on the next frame.
local function NewText(owner) if ns.On() and W.Known(owner) then W.Later() end end

local hooks = {}
local function Post(name, fn)                      -- a post-hook on one of its functions, once (lesson 85)
    local b = BBF()
    if not b or hooks[name] or type(rawget(b, name)) ~= "function" then return end
    hooks[name] = true
    hooksecurefunc(b, name, ns.Guard(function(...) if ns.On() then fn(...) end end))
end
S.Post = Post

-- Its GUI font setting swaps the font objects of buttons and remembers the ones it first met: by then they may be our
-- copies (lesson 46), and it "gives back" ours when the setting goes off, also with this module off. Each button's own
-- object then goes back (the core puts ours on again while our words show).
local STATES, guiUsed = { "Normal", "Highlight", "Disabled" }, false
local function ButtonsBack(off)
    for f in pairs(buttons) do
        if off then pcall(U.FontsForced, U.ButtonBack, f) end    -- the core's record too, else it puts ours on again
        for _, s in ipairs(STATES) do
            local ok, o = pcall(f["Get" .. s .. "FontObject"], f)
            local base = ok and type(o) == "table" and U.FontBase(o) or o
            if ok and base ~= o and U.FontObjectOK(nil, base) then pcall(f["Set" .. s .. "FontObject"], f, base) end
        end
    end
end
local function GuiFont()
    local on = Setting()
    if not on and not guiUsed then return end      -- it did nothing
    if on then guiUsed = true else ButtonsBack() end
    if ns.On() then W.Later() end                  -- a label does not hear its button's new font
end

local fontHook = false                             -- new texts are heard only once its pages are built (lesson 84)
local function Built() if not fontHook then fontHook = U.OnNewFontString(NewText) or true end W.Later() ns.Pages.Install() end
function S.Install()
    if not ns.On() then return end
    local main = rawget(_G, "BetterBlizzFrames")
    if type(main) == "table" and rawget(main, "guiLoaded") then Built() end
    Post("InitializeOptions", function() W.Later() end)
    for _, name in ipairs({ "LoadGUI", "CreateIntroMessageWindow", "OpenCastBarTimerOptions" }) do Post(name, Built) end
    -- its "English only" checkbox saves, then asks for a reload in a popup: the setting is looked at there (its
    -- checkboxes have a HookScript of their own, so none of ours goes on them: lesson 49)
    Post("ShowPopup", function() ns.Language() end)
    local b = BBF()
    if b and not hooks.ApplyGuiFont and type(rawget(b, "ApplyGuiFont")) == "function" then
        hooks.ApplyGuiFont = true
        hooksecurefunc(b, "ApplyGuiFont", ns.Guard(GuiFont))       -- also while the module is off
    end
    W.Install()
end
-- On: walk again; off or held: the English back where ours shows.
function S.Sync()
    W.Sync()
    if ns.Fit then U.SafeCall(ns.Fit.Later) end
end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
    for f in pairs(met) do met[f] = nil end
    if guiUsed then ButtonsBack(true) LabelsBack() end
    if ns.Fit then U.SafeCall(ns.Fit.Later) end    -- the English shows: its own places back
end
S.Later, S.Count, S.Shown = W.Later, W.Count, W.Shown
S.Skip, S.Row, S.WINDOWS, S.PREFIX, S.PageOf = Skip, Row, WINDOWS, PREFIX, PageOf     -- for the checks and the self-test
