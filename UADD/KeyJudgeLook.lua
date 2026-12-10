-- UADD.KeyJudge, part 1: the look before the switch (KeyJudge.lua judges and records). The module windows (the
-- roots each module's spec gave U.MissedModule or U.Walk, else the target addon's top frames by name, as the name
-- net finds them: NameNet.lua) and the tooltip when its owner is in one: their shown texts of ours (Cyrillic, in
-- UADD's font) and the selected tab of each shown root and of its direct children (lesson 67: Pawn's tab jump; tab
-- groups set `selectedTab` through PanelTemplates). A look is spread over frames: J.Look(p, units) does that many
-- units (a frame or a region) and says when it is done. Every read is under pcall (another addon's frame may throw,
-- lesson 73) and every text goes through U.Plain first (lesson 35).

local U = UADD
local F = U.WalkFrames
local J = {}
U.KeyJudgeParts = J                         -- KeyJudge.lua and the checks

local MAX_TEXTS = 400                       -- texts of ours noted per press
local MAX_UNITS = 6000                      -- frames and regions looked at per press, before the switch
local MAX_PAGES = 200                       -- direct children of a root asked for their selected tab
local ROOTS_KEEP = 30                       -- s: the roots found are used again for this long (a scan of UIParent)
local CYR = "[\208\209\210][\128-\191]"
J.MAX_UNITS = MAX_UNITS

-- ── Small reads ─────────────────────────────────────────────────────────────────────────────────────────────────
local function Call(o, m)
    local fn = o[m]
    return fn(o)
end

function J.Visible(f)
    local ok, yes = pcall(Call, f, "IsVisible")
    return ok and yes and true or false
end
local Visible = J.Visible

function J.Shown(f)
    local ok, yes = pcall(Call, f, "IsShown")
    return ok and yes and true or false
end

function J.TextOf(fs)
    local ok, t = pcall(Call, fs, "GetText")
    return ok and U.Plain(t) or nil
end
local TextOf = J.TextOf

function J.Cyr(t) return t ~= nil and t:find(CYR) ~= nil end
local Cyr = J.Cyr

function J.OursFont(fs)
    local ok, yes = pcall(U.FontOursOn, fs)
    return ok and yes and true or false
end
local OursFont = J.OursFont

function J.Now() return type(GetTime) == "function" and GetTime() or 0 end
local Now = J.Now

-- The selected tab of a tab group (PanelTemplates keeps it in the frame's own field), or nil.
local function Field(o, k) return o[k] end

function J.Tab(f)
    local ok, tab = pcall(Field, f, "selectedTab")
    return ok and type(tab) == "number" and tab or nil
end

-- ── Roots ───────────────────────────────────────────────────────────────────────────────────────────────────────
local walks = {}                            -- module key -> the spec it gave U.Walk
do
    local walk = U.Walk
    if type(walk) == "function" then
        U.Walk = function(spec, ...)
            if type(spec) == "table" and type(spec.key) == "string" then walks[spec.key] = spec end
            return walk(spec, ...)
        end
    end
end

local function Prefix(spec)
    local a = type(spec) == "table" and spec.addon
    local p = type(a) == "string" and a:lower():gsub("[^%w]", "") or ""
    return #p >= 4 and p or nil
end

local rootList, rootSet, rootsAt = nil, nil, -1e9

function J.Roots()
    if rootList and Now() - rootsAt < ROOTS_KEEP then return rootList, rootSet end
    local list, set, want, any = {}, {}, {}, false
    local function Add(f)
        if type(f) == "table" and not set[f] and not F.Forbidden(f) then
            set[f] = true
            list[#list + 1] = f
        end
    end
    for key, spec in pairs(U.MissedSpecs and U.MissedSpecs() or {}) do
        local n = #list
        if type(spec) == "table" and spec.roots then for _, f in ipairs(F.Roots(spec)) do Add(f) end end
        if walks[key] then for _, f in ipairs(F.Roots(walks[key])) do Add(f) end end
        if #list == n then
            local p = Prefix(spec)
            if p then want[key], any = p, true end
        end
    end
    local top = any and rawget(_G, "UIParent")
    if type(top) == "table" then
        local byLen, lens = {}, {}                          -- prefix length -> { prefix = true }
        for _, p in pairs(want) do
            if not byLen[#p] then byLen[#p] = {} lens[#lens + 1] = #p end
            byLen[#p][p] = true
        end
        for _, f in ipairs(U.Children(top)) do
            local name = F.Name(f)
            local low = name and name:lower():gsub("[^%w]", "")
            if low then
                for _, n in ipairs(lens) do
                    if byLen[n][low:sub(1, n)] then Add(f) break end
                end
            end
        end
    end
    rootList, rootSet, rootsAt = list, set, Now()
    return list, set
end

-- ── The look ────────────────────────────────────────────────────────────────────────────────────────────────────
local function Note(p, fs, tip)
    if p.n >= MAX_TEXTS or not Visible(fs) then return end
    local t = TextOf(fs)
    if Cyr(t) and OursFont(fs) then
        p.n = p.n + 1
        p.fs[p.n], p.text[p.n], p.tip[p.n] = fs, t, tip or nil
    end
end

-- The tab groups of a shown root: the root and its direct children that keep a selected tab.
local function Tabs(p, root)
    local tab = J.Tab(root)
    if tab then p.tabs[#p.tabs + 1] = { f = root, tab = tab } end
    local kids = U.Children(root)
    for i = 1, math.min(#kids, MAX_PAGES) do
        tab = J.Tab(kids[i])
        if tab then p.tabs[#p.tabs + 1] = { f = kids[i], tab = tab } end
    end
end

-- One unit: a frame from the stack, its regions and its shown children. false when the look is done. A frame
-- under the tooltip carries the tooltip mark (p.tip: its owner is asked again at each look).
local function Step(p)
    local f = p.stack[p.top]
    if not f or p.units >= MAX_UNITS then return false end
    local tip = p.mark[p.top]
    p.stack[p.top], p.mark[p.top], p.top = nil, nil, p.top - 1
    p.units = p.units + 1
    if F.Forbidden(f) or not Visible(f) then return true end
    if F.Kind(f) == "FontString" then Note(p, f, tip) return true end
    for _, r in ipairs(U.Regions(f)) do
        p.units = p.units + 1
        if F.Kind(r) == "FontString" then Note(p, r, tip) end
    end
    for _, c in ipairs(U.Children(f)) do
        p.top = p.top + 1
        p.stack[p.top], p.mark[p.top] = c, tip
    end
    return true
end

function J.Look(p, budget)
    for _ = 1, budget do
        if not Step(p) then p.looked = true return true end
    end
    return false
end

local function OwnerIn(set, o)
    for _ = 1, 20 do
        if type(o) ~= "table" then return false end
        if set[o] then return true end
        local ok, parent = pcall(Call, o, "GetParent")
        o = ok and parent or nil
    end
    return false
end

-- A text from the tooltip counts only while the tooltip is shown for the same owner as before the press (the
-- mouse moved on: another owner's lines in the same FontStrings, not the key's doing). Other texts: true.
function J.TipSame(p, i)
    if not p.tip[i] then return true end
    local tip = p.tipFrame
    if not Visible(tip) then return false end
    local ok, owner = pcall(Call, tip, "GetOwner")
    return ok and owner ~= nil and owner == p.tipOwner
end

-- The tooltip shows a unit (a player's or a creature's name): its lines are never saved as text.
function J.TipUnit(p)
    local tip = p.tipFrame
    if type(tip) ~= "table" then return false end
    local ok, name, unit = pcall(Call, tip, "GetUnit")
    return ok and (name ~= nil or unit ~= nil)
end

-- A new press: its roots' tabs noted now, its texts by J.Look after.
function J.Begin()
    local roots, set = J.Roots()
    local p = { stack = {}, mark = {}, top = 0, units = 0, n = 0, fs = {}, text = {}, tip = {}, en = {}, tabs = {},
                fails = 0, phase = "before", at = Now() }
    for _, f in ipairs(roots) do
        if Visible(f) then
            Tabs(p, f)
            p.top = p.top + 1
            p.stack[p.top] = f
        end
    end
    local tip = rawget(_G, "GameTooltip")
    if type(tip) == "table" and Visible(tip) then
        local ok, owner = pcall(Call, tip, "GetOwner")
        if ok and OwnerIn(set, owner) then
            p.tipFrame, p.tipOwner = tip, owner
            p.top = p.top + 1
            p.stack[p.top], p.mark[p.top] = tip, true
        end
    end
    return p
end
