-- UADD - GearQuest Forever: texts its window writes past its locale table (1.4.5), switched on the hold key, off
-- and on (lesson 15).
--   * Its simulator page's headings: set once, as they are, when the page is made. Ours by the whole text's X key
--     (Locale.lua Lc.Text), put after its EnsureSimulatorPage and again on every switch.
--   * Its context line over the list: its template with a spec label slot (sort "p"), which Locale.lua refuses
--     outside a block of spec lines, filled with its English label. After its UpdateContextStatus the whole line is
--     made again from our template, the label's word from the sources (Specs.lua, lesson 52); no word: the whole
--     line stays its English.
--   * A text of ours gets a Cyrillic face through Fonts.lua (lessons 32, 45); none: its English again. Held keeps
--     our face on its English (owner, 2026-11-27); off gives its own font back (Fonts.Sync).
--   * Its simulator's faction buttons (ours by the L key of the same English) and spec buttons (the sources' word for
--     a whole label, lesson 52): ours only when it fits the button (lesson 5) and every state of it takes a Cyrillic
--     face (lesson 46); else its English.
--   * Its profession filter rows: a game name, ours only from the sources (UADD.UALL.Text, lessons 17, 20); none: its
--     English. Each row's click area and the branch's width are measured again on what shows (lesson 5).
--   * A text goes back to its English only while it still shows what we set (lesson 23).
-- Each hook runs under a plain pcall and counts its errors (Glued.lua Guard). No English of GearQuest is stored here.

local _, ns = ...
local U = UADD
local G = ns.Glued

local W = {}
ns.Window = W

local CYR = "[\208-\211]"
local HEADS = { "simClassTitle", "simTitle", "simFactionHeader", "simSpecHeader", "simLevelHeader" }
local CONTEXT = "1c2b90df"                          -- its context line's template (a spec label slot)
local FACTION = { "simAllianceBtn", "simHordeBtn" } -- its simulator's faction buttons (a literal text each)
local mine = setmetatable({}, { __mode = "k" })     -- text -> what we set on it
local hooked, promoted, made = false, false, 0

local function Log()
    local g = ns.Loc.Addon()
    local log = g and rawget(g, "Log")
    return type(log) == "table" and log or nil
end

local function Frame(log)
    local f = log and rawget(log, "frame")
    return type(f) == "table" and f or nil
end

-- A heading's other side: ours by its whole text's key, or the English we learned for ours.
local function HeadOther(t, on)
    if on then return ns.Loc.Text(t) end
    return ns.Loc.Back()[t]
end

-- Its context template, learned by its own lookup (Locale.lua keeps it apart): Screen.lua may match it from now on.
local function Promote()
    if promoted then return end
    for en in pairs(ns.Loc.SpecKeys()) do
        if U.Hash(en) == CONTEXT then
            ns.Loc.Spec(en)
            promoted = true
        end
    end
end

local function LineOther(t, on)
    if on then Promote() end
    return ns.Screen.Other(t, not on)
end

-- A Cyrillic face on the text, and on every state of its button when it is a button's label (lesson 46).
local function CyrFace(fs)
    if type(U.CyrHolds) == "function" then
        local ok, yes = pcall(U.CyrHolds, fs)
        return ok and yes and true or false
    end
    local ok, face = pcall(fs.GetFont, fs)
    return ok and type(face) == "string" and U.IsCyrFont(face)
end

local StrWidth, Fits, FitLost = ns.Room.StrWidth, ns.Room.Fits, ns.Room.Lost

-- One text to the side of now (on: ours; off or held: its English). box: the button it must fit in.
local function Switch(fs, on, Other, box)
    if type(fs) ~= "table" then return end
    local t = G.GetText(fs)
    if not t or t == "" then return end
    if mine[fs] and mine[fs] ~= t then mine[fs] = nil end      -- it drew something else since: not ours
    if on then
        if mine[fs] then
            pcall(ns.Fonts.Put, fs)
            if CyrFace(fs) then return end
            local en = Other(t, false)                         -- no face for it: its English
            if en and G.SetRaw(fs, en) then mine[fs] = nil end
            return
        end
        if t:find(CYR) then
            -- A button's label it drew ours already (its spec label switched at load, Locale.lua; or the walk's):
            -- our face on it, every state, and a fit; else its English (lessons 45, 46).
            if not box then return end
            mine[fs] = t
            pcall(ns.Fonts.Put, fs)
            local face = CyrFace(fs)
            local fit = nil
            if face then fit = Fits(fs, box, nil) end
            if fit then return end
            local en = Other(t, false)
            if face and en and en ~= t and G.SetRaw(fs, en) then
                -- its English as drawn here is the bound ours may take (never worse than the English)
                local enW = StrWidth(fs)
                if G.SetRaw(fs, t) then
                    fit = Fits(fs, box, enW)
                    if fit then return end
                    G.SetRaw(fs, en)
                end
                mine[fs] = nil
                FitLost(fs, en, fit)
                return
            end
            if en and en ~= t and G.SetRaw(fs, en) then mine[fs] = nil end
            FitLost(fs, en or t, fit)
            return
        end
        local uk = Other(t, true)
        if not uk or uk == t then return end
        local enW = box and StrWidth(fs) or nil                -- the English as drawn now, before ours
        if not G.SetRaw(fs, uk) then return end
        mine[fs] = uk
        pcall(ns.Fonts.Put, fs)
        local face = CyrFace(fs)
        local fit = nil
        if face then fit = Fits(fs, box, enW) end
        if fit then
            made = made + 1
        else
            if G.SetRaw(fs, t) then mine[fs] = nil end
            FitLost(fs, t, fit)
        end
    elseif mine[fs] then
        local en = Other(t, false)
        if en and en ~= t and G.SetRaw(fs, en) then mine[fs] = nil end
    end
end

local function Label(btn)
    local ok, fs = pcall(btn.GetFontString, btn)
    return ok and type(fs) == "table" and fs or nil
end

-- A spec button's label: its whole English label (never a cut one) -> the sources' word (lesson 52), and back.
local function SpecOther(btn)
    return function(t, on)
        if on then return t == rawget(btn, "specLabel") and ns.Specs.Label(t, false) or nil end
        return ns.Specs.Label(t, true) or ns.Loc.Back()[t]
    end
end

local function Heads(f, on)
    for _, name in ipairs(HEADS) do Switch(rawget(f, name), on, HeadOther) end
    for _, name in ipairs(FACTION) do
        local btn = rawget(f, name)
        if type(btn) == "table" then Switch(Label(btn), on, HeadOther, btn) end
    end
    local specs = rawget(f, "simSpecButtons")
    if type(specs) == "table" then
        for i = 1, 6 do
            local btn = rawget(specs, i)
            if type(btn) == "table" then Switch(Label(btn), on, SpecOther(btn), btn) end
        end
    end
end

local function OnSim(log, frame)
    if not ns.On() or not G.InForce() then return end
    local f = type(frame) == "table" and frame or Frame(log)
    if f then Heads(f, true) end
end

-- ── Its profession filter rows: a profession is a game name, ours only from the sources (lessons 17, 20) ──
local profs, nprofs = {}, 0
local function ProfWord(en)
    if type(en) ~= "string" or en == "" or #en > 60 or en:find("[%[%(|\n]") or en:find("^%s") or en:find("%s$") then
        return nil                                                    -- lesson 25: never asked
    end
    local hit = profs[en]
    if hit ~= nil then return hit or nil end
    local R = U.UALL
    if not (R and type(R.Text) == "function") then return nil end
    local ok, uk, later = pcall(R.Text, en)
    if not ok or later then return nil, ok end                        -- "not now" (2nd: true): ask again next time
    local good = type(uk) == "string" and uk:find(CYR) and not uk:find("%a") and not uk:find("[|\n]") and uk or false
    good = good and G.Drawable(good) or false          -- a mark our file lacks (ʼ · −): core CharFix (lesson 76)
    if nprofs >= 200 then profs, nprofs = {}, 0 end
    profs[en], nprofs = good, nprofs + 1
    return good or nil
end
W.ProfWord = ProfWord                                                 -- Profs.lua: a profession glued to a count

local function ProfOther(row)
    return function(t, on)
        local en = rawget(row, "professionName")
        if type(en) ~= "string" then return nil end
        if on then return t == en and ProfWord(en) or nil end
        return en
    end
end

local function Shown(w)
    local ok, yes = pcall(w.IsShown, w)
    return ok and yes
end

-- Its rows' click area and its branch's width were measured on its English: again on what shows now (lesson 5).
local function Refit(branch)
    local rows = rawget(branch, "rows")
    if type(rows) ~= "table" then return end
    local width, n = 168, 0
    for _, row in ipairs(rows) do
        local fs = type(row) == "table" and rawget(row, "label")
        if type(fs) == "table" and rawget(row, "professionName") and Shown(row) then
            local ok, w = pcall(fs.GetStringWidth, fs)
            w = ok and tonumber(w) or 90
            pcall(row.SetHitRectInsets, row, 0, -(w + 28), -2, -2)
            if w + 68 > width then width = w + 68 end
            n = n + 1
        end
    end
    if n > 0 then pcall(branch.SetWidth, branch, width) end
end

local function Rows(menu, on)
    local branch = type(menu) == "table" and rawget(menu, "profBranch")
    local rows = type(branch) == "table" and rawget(branch, "rows")
    if type(rows) ~= "table" then return end
    for _, row in ipairs(rows) do
        if type(row) == "table" and type(rawget(row, "label")) == "table" then
            Switch(rawget(row, "label"), on, ProfOther(row))
        end
    end
    Refit(branch)
end

local function OnProf(log, menu)
    if not ns.On() or not G.InForce() then return end
    Rows(menu, true)
end

local function OnContext(log)
    if not ns.On() or not G.InForce() then return end
    local f = Frame(log)
    if f then Switch(rawget(f, "contextStatus"), true, LineOther) end
end

function W.Install()
    if hooked or not ns.On() then return end
    local log = Log()
    if not log then return end
    hooked = true
    for name, fn in pairs({ EnsureSimulatorPage = OnSim, RefreshSimulator = OnSim, UpdateContextStatus = OnContext }) do
        if type(rawget(log, name)) == "function" then hooksecurefunc(log, name, G.Guard(fn)) end
    end
    if type(rawget(log, "PopulateProfessionBranch")) == "function" then
        hooksecurefunc(log, "PopulateProfessionBranch", G.Guard(OnProf))
    end
end

function W.Sync(on)
    local f = Frame(Log())
    if not f then return end
    Heads(f, on)
    Switch(rawget(f, "contextStatus"), on, LineOther)
    Rows(rawget(f, "sourceFilterMenu"), on)
end

-- After the fonts changed (off gives each its own font after its English): fitted again on what shows (lesson 5).
function W.Refit()
    local f = Frame(Log())
    local menu = f and rawget(f, "sourceFilterMenu")
    local branch = type(menu) == "table" and rawget(menu, "profBranch")
    if type(branch) == "table" then Refit(branch) end
end

function W.Count() return made end
