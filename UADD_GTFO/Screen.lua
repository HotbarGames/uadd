-- UADD - GTFO: its two settings pages, walked by the core walker (U.Walk): each text of theirs that is a whole text
-- of ours shows our Ukrainian, in UADD's Cyrillic font; off and the hold key give the English back where ours still
-- shows (lesson 23).
--   * Its pages are named frames it makes at login (GTFO_MainFrame and, under it, GTFO_IgnoreOptionsFrame): both are
--     roots; texts it sets later (the volume step, the delay, a check box's label after its spell data comes) are
--     redone by the walker's SetText hooks (lesson 15).
--   * Its second page's name in the game's settings list is found through the category id GTFO keeps for it
--     (GTFO.SettingsSpecialAlertsCategoryId), never by a name (lesson 30), and renamed both ways only while it holds
--     our word or its English. The frame's own .name field is never written.
--   * Its sound channel names are the game's own globals (MASTER_VOLUME and the others): left as the game shows them.
--   * No player text shows on its pages (lesson 13): spell names on the Special Alerts boxes are game names, which are
--     no keys of ours, so they stay as they are.
-- Any error leaves the English as it was (U.Walk runs each hook under a pcall that reports and counts).

local _, ns = ...
local U = UADD

local S = {}
ns.Screen = S

local ROOTS = { "GTFO_MainFrame", "GTFO_IgnoreOptionsFrame" }
local SKIP = {}

local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end
function S.RootSet()
    local set = {}
    for _, f in ipairs(Roots()) do set[f] = true end
    return set
end

local W = U.Walk({
    key = "gtfo",
    title = "GTFO",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = Roots,
    skip = SKIP,
    Lookup = function(en) return ns.Words.Translate(en) end,
    prefix = "GTFO_",
    font = true,
})
S.W = W

-- ── Its page's name in the settings list ─────────────────────────────────────────────────────

local named = nil                                 -- { cat, en, uk } once renamed

local function Category()
    local G, St = rawget(_G, "GTFO"), rawget(_G, "Settings")
    local id = type(G) == "table" and rawget(G, "SettingsSpecialAlertsCategoryId") or nil
    if id == nil or type(St) ~= "table" or type(St.GetCategory) ~= "function" then return nil end
    local ok, cat = pcall(St.GetCategory, id)
    return ok and type(cat) == "table" and cat or nil
end

local function NameOf(cat)
    if type(cat.GetName) == "function" then
        local ok, name = pcall(cat.GetName, cat)
        if ok then return U.Plain(name) end
    end
    return U.Plain(rawget(cat, "name"))
end

local function SetName(cat, name)
    if type(cat.SetName) == "function" then pcall(cat.SetName, cat, name) else cat.name = name end
end

-- want: our word (when the name is its English); else its English (only where ours still shows).
local function Rename(want)
    local cat = named and named.cat or Category()
    if not cat then return end
    local now = NameOf(cat)
    if type(now) ~= "string" or now == "" then return end
    if want then
        local en = (named and now == named.uk) and named.en or now
        if now ~= en then return end
        local uk = ns.Words.Translate(en)
        if not uk then return end
        SetName(cat, uk)
        named = { cat = cat, en = en, uk = uk }
        U.TreeRows.Name("gtfo", cat, en, uk)       -- its row on screen
    elseif named and now == named.uk then
        SetName(cat, named.en)
    end
    U.TreeRows.Show("gtfo", want)
end
S.Rename = Rename

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

function S.Install()
    if not ns.On() then return end
    W.Install()
    U.SafeCall(Rename, ns.WordsWanted())
end
-- On: walk again; off or held: the English back where ours shows.
function S.Sync()
    W.Sync()
    U.SafeCall(Rename, ns.WordsWanted())
end
function S.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
    U.SafeCall(Rename, false)
end
function S.Later() W.Later() end
function S.Count() return W.Count() end
function S.Shown() return W.Shown() end
