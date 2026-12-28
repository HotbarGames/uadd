-- UADD - BetterBlizzFrames: what of it shows in the game's own settings window, outside its pages:
--   * the names of its sub-pages in the settings tree (lesson 30). Found only through its main category's own links,
--     never by a name (one of them is a common word UALL Forever turns by itself). Its code opens every page by its ID and
--     compares only the pages' frames (frame.name: never touched), so a category may have another name. Renamed both
--     ways, only while it holds its English (first seen, never a Cyrillic one) or our word for it. Its main page keeps
--     its name. Names never in combat (lesson 36): once after it, as things are then.
--   * the tree's rows on screen: their words and their font are the core's work (UADD/TreeRows.lua), in a fight too.
--   * the grey hint of the game's search box, which it writes on its pages: only that label, never the box (lesson 44).
--     On another page it puts the game's hint back only when it finds its own English there: when it finds ours,
--     that step is done here. A plain label too: at once.
-- An error leaves the English as it was (ns.Guard: reported and counted).

local _, ns = ...
local U = UADD
local find = string.find

local Pg = {}
ns.Pages = Pg

local KEY = "bbf"
local CYR = "[\208-\210]"
local function Weak() return setmetatable({}, { __mode = "k" }) end
local english = Weak()                              -- category -> its English
local kept = Weak()                                 -- the hint -> its own font

local function Field(t, k)
    local v = type(t) == "table" and t[k]
    return type(v) == "table" and v or nil
end
local function Panel() return Field(_G, "SettingsPanel") end

-- Its sub-pages' categories.
local function Subs()
    local main = Field(rawget(_G, "BBF"), "category")
    local ok, list = pcall(function() return main and main:GetSubcategories() end)
    return ok and type(list) == "table" and list or {}
end
Pg.Subs = Subs

-- A category's English and our word for it; nil: not ours to turn.
local function Two(cat)
    local name = U.Plain(cat:GetName())
    if english[cat] == nil and name and name ~= "" and not find(name, CYR) then english[cat] = name end
    local en = english[cat]
    local uk = en and ns.Words.Translate(en)
    if type(uk) ~= "string" or uk == "" or uk == en then return end
    return en, uk, name
end

local function Rename(cat, want)
    local en, uk, name = Two(cat)
    if not en then return end
    local old, new = want and en or uk, want and uk or en
    if name == old and type(cat.SetName) == "function" then cat:SetName(new) end
end
local function Give(cat)
    local en, uk = Two(cat)
    if en then U.TreeRows.Name(KEY, cat, en, uk) end
end

-- The rows on screen at once, the names once no fight is on.
local function Names()
    local want = ns.WordsWanted()
    for _, cat in ipairs(Subs()) do U.SafeCall(Give, cat) end
    U.TreeRows.Show(KEY, want)
    if U.AfterCombat(Names) then return end
    for _, cat in ipairs(Subs()) do U.SafeCall(Rename, cat, want) end
end

-- ── The search hint ──────────────────────────────────────────────────────────────────────────

local function Hint()
    local fs = Field(Field(Panel(), "SearchBox"), "Instructions")
    local en = ns.Words.Value("Search_In_BBF")
    local uk = type(en) == "string" and ns.Words.Translate(en)
    if not fs or type(uk) ~= "string" or uk == en then return nil end
    return fs, en, uk
end
function Pg.HintBox()                                -- for the self-test: the search box, while the hint is this addon's
    local fs, en, uk = Hint()
    local t = fs and U.Plain(fs:GetText())
    return t and (t == en or t == uk) and fs:GetParent() or nil
end

-- moved: the window has just shown a page. The addon's own step ran first: on its pages its English is there again.
local function Search(want, moved)
    local fs, en, uk = Hint()
    if not fs then return end
    local t = U.Plain(fs:GetText())
    if t == uk and (moved or not want) then
        local back = moved and ns.Words.Value("Search") or en
        fs:SetText(back)
        t = back
    end
    if want and t == en then
        if U.CyrFix(fs, kept) then fs:SetText(uk) end
    elseif t ~= uk then
        U.CyrUnfix(fs, kept)
    end
end

-- ── When ─────────────────────────────────────────────────────────────────────────────────────

local function Look()
    U.SafeCall(Search, ns.WordsWanted())
    U.SafeCall(Names)
end

local laid = false
local function Hook()                               -- a hook on a plain frame's function: also in a fight
    local P = Panel()
    if not P then return end
    -- after the addon's own hook there, which it makes while it builds its pages: ours must run second
    local main = rawget(_G, "BetterBlizzFrames")
    if not laid and type(main) == "table" and rawget(main, "guiLoaded") and type(P.DisplayLayout) == "function" then
        laid = true
        hooksecurefunc(P, "DisplayLayout", ns.Guard(function() Search(ns.WordsWanted(), true) end))
    end
end

function Pg.Install()
    if not ns.On() then return end
    Hook()
    Look()
end
-- On: ours; off or held: its English back where ours shows.
Pg.Sync, Pg.Remove = Look, Look
