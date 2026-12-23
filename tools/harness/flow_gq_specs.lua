-- Lua helpers for flow_gq_specs.py: GearQuest's spec lines on its item tooltips (UADD_GearQuestForever/Specs.lua).
-- Reached from Python as HARNESS.gqsp. Run after flow_gq.lua, before the game starts: right after the stand-in's
-- Stand.lua loads, its spec parts go in (as its Data.lua and Log.lua define them at load), shaped like the real
-- ones: the score line ("|cffffd100" .. rank text .. "|r  " .. its numbers), the grey line of the spec on screen,
-- the other specs' lines, each cached as it caches them. No English of GearQuest here: its templates come from
-- GearQuestSpecsFeed (built in flow_gq_specs.py from the installed addon). Spec labels and items are made up; their
-- source words come through UADD.UALL.Text (M.say, lesson 20).
local H = HARNESS
local M = {}
H.gqsp = M

local P = { class = "QUIXA", spec = "s1", level = 30, built = 0 }
M.P = P
local said, later = {}, {}

function M.say(en, uk, waits) said[en], later[en] = uk, waits or 0 end

local function Parts(GQ)
    local K = GearQuestSpecsFeed or {}
    local L = GQ.L
    local CS = GQ.Spec.CLASS_SPECS
    for class, labels in pairs(K.classes or {}) do
        local list = {}
        for i, en in ipairs(labels) do list[i] = { id = "s" .. i, label = L[en] } end
        CS[class] = list
    end
    function GQ.Spec:GetOptions(classFile) return self.CLASS_SPECS[classFile] end
    function GQ.Spec:IsActive() return P.level >= 10 end
    function GQ:GetEffectiveClass() return P.class end
    function GQ:GetEffectiveSpec() return P.spec end
    local function Opts() return GQ.Spec:GetOptions(GQ:GetEffectiveClass()) or {} end

    GQ.Data = GQ.Data or {}
    local D = GQ.Data
    function D:GearScoreContext()
        self._gearScoreCache = self._gearScoreCache or {}
        local c = self._gearScoreCache
        c.band = c.band or { lines = {} }
        return c.band
    end
    function D:GearScoreTooltipLine(e)
        local ctx = self:GearScoreContext()
        local hit = ctx.lines[e.id]
        if hit ~= nil then
            if hit == false then return nil end
            return hit.line, hit.note
        end
        P.built = P.built + 1
        local rankText = e.rank and string.format(L[K.rank], e.rank)
        -- a rolled suffix not the one on the item: off its level (as its OffLevelRankPhrase: e.off "offhi"/"offlo"),
        -- or ranked there with another roll ("offroll"; e.at is then the rank)
        if e.rank and e.off then rankText = string.format(L[K[e.off]], e.at, L[e.osuffix] or e.osuffix) end
        local specName
        for _, opt in ipairs(Opts()) do
            if opt.id == GQ:GetEffectiveSpec() then specName = L[opt.label] or opt.label; break end
        end
        if rankText and specName and specName ~= "" then rankText = string.format(L[K.sel], specName, rankText) end
        if rankText and e.pair then rankText = rankText .. " " .. string.format(L[K.pair], e.pair) end
        local line = rankText and ("|cffffd100" .. rankText .. "|r  |cffffffff12.5|r")
        ctx.lines[e.id] = line and { line = line } or false
        return line
    end

    GQ.Log = GQ.Log or {}
    local G = GQ.Log
    function G:CurrentSpecRankLine(_, e)
        if not GQ.Spec:IsActive() or e.ranked then return nil end
        local label
        for _, opt in ipairs(Opts()) do
            if opt.id == GQ:GetEffectiveSpec() then label = L[opt.label] or opt.label end
        end
        if not label then return nil end
        return "|cff9d9d9d" .. string.format(L[K.notr], label) .. "|r"
    end
    function G:OtherSpecRankLines(_, e)
        if not GQ.Spec:IsActive() then return nil end
        local cache = self._otherSpecRankCache
        if not cache then cache = { band = 1, lines = {} }; self._otherSpecRankCache = cache end
        local hit = cache.lines[e.id]
        if hit ~= nil then return hit or nil end
        P.built = P.built + 1
        local lines = {}
        for _, o in ipairs(Opts()) do
            local label = L[o.label] or o.label
            if o.id ~= GQ:GetEffectiveSpec() then
                local rank, rolled = e.ranks and e.ranks[o.id], e.rolled and e.rolled[o.id]
                if rank and e.suffix and rolled then
                    lines[#lines + 1] = string.format(L[K.rolled], label, rank, L[rolled] or rolled)
                elseif rank then
                    lines[#lines + 1] = string.format(L[K.other], label, rank)
                else
                    lines[#lines + 1] = "|cff9d9d9d" .. string.format(L[K.notr], label) .. "|r"
                end
            end
        end
        local result = #lines > 0 and lines or false
        cache.lines[e.id] = result
        return result
    end
    -- Its settings page preview builds a line itself, outside these three (as its TooltipsPanel does).
    function G:PreviewLine(label, rank) return string.format(L[K.other], label, rank) end
    M.fns = { D.GearScoreTooltipLine, G.CurrentSpecRankLine, G.OtherSpecRankLines }
end

local runFile = H.runFile
function H.runFile(addon, path, code)
    local r = { runFile(addon, path, code) }
    if addon == "GearQuestForever" and path:find("Stand.lua", 1, true) then Parts(GearQuest) end
    return unpack(r)
end

-- The source route, made up: a word, or "not now" `waits` times first.
function M.stub()
    local R = UADD.UALL
    local own = R.Text
    R.Text = function(en, ...)
        if said[en] ~= nil then
            if (later[en] or 0) > 0 then later[en] = later[en] - 1; return nil, true end
            return said[en]
        end
        return own(en, ...)
    end
end

-- The tooltip's spec lines for item e, as its AppendGearScoreLine and AppendOtherSpecRanks put them, in order.
function M.lines(e)
    local GQ = GearQuest
    local out = {}
    local line = GQ.Data:GearScoreTooltipLine(e)
    if line then out[#out + 1] = line end
    local cur = GQ.Log:CurrentSpecRankLine(nil, e)
    if cur then out[#out + 1] = cur end
    local ok, others = pcall(GQ.Log.OtherSpecRankLines, GQ.Log, nil, e)
    if ok and others then for _, l in ipairs(others) do out[#out + 1] = l end end
    return out
end

function M.preview(label, rank) return GearQuest.Log:PreviewLine(label, rank) end
function M.at(class, spec, level) P.class, P.spec, P.level = class, spec or "s1", level or 30 end
-- Its own three functions are in its tables (true), or some wrap is over them (false).
function M.own()
    local GQ = GearQuest
    return GQ.Data.GearScoreTooltipLine == M.fns[1] and GQ.Log.CurrentSpecRankLine == M.fns[2]
        and GQ.Log.OtherSpecRankLines == M.fns[3]
end
-- Another addon wraps its other-spec lines after ours (a later wrapper).
function M.later()
    local G = GearQuest.Log
    local under = G.OtherSpecRankLines
    G.OtherSpecRankLines = function(...) return under(...) end
    M.laterFn = G.OtherSpecRankLines
end
-- The later wrapper is on top (true), or something is over it.
function M.top() return GearQuest.Log.OtherSpecRankLines == M.laterFn end
-- Our part throws (once a block asks a spec template of ours).
function M.boom(on)
    local Loc = H.ns.UADD_GearQuestForever.Loc
    M.spec0 = M.spec0 or Loc.Spec
    Loc.Spec = on and function() error("flow: a spec template broke") end or M.spec0
end
function M.lastError() return UADD.lastError end
