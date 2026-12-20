-- Lua helpers for flow_pawn_scales.py: Pawn's tooltip lines of a scale, built the way Pawn builds them (our own
-- code, no Pawn text: every template and spec name is read from PawnLocal at run time), sent through the global
-- PawnAddTooltipLine as Pawn does, and read back from GameTooltip. Run after flow_pawn.lua, before the game starts.
--   * The player is a mage (class 8); PawnGetSpecializationInfoForClassID as Pawn has it on Forever (its spec
--     table), when the stand-in lacks it.
--   * UADD.UALL.Text is a stand-in (M.names, M.later: "not now"), set by M.setup after login.
--   * With M.cut set, one UADD_Pawn file runs without one fix (in memory only): the mutants.
local H = HARNESS
local M = {}
H.pawnsc = M

local MOD = "UADD_Pawn"
local COL, UCOL = "|cff8ec3e6", "|cffaaaaaa"
local KIND = { up = "TooltipUpgradeAnnotation", big = "TooltipBigUpgradeAnnotation",
               best = "TooltipBestAnnotation" }
local function NS() return H.ns[MOD] end

local CUTS = {}
M.cut, M.wasCut = nil, false
function M.addCut(name, file, old, new) CUTS[name] = { file, old, new } end
local runFile = H.runFile
function H.runFile(addon, path, code)
    local c = M.cut and CUTS[M.cut]
    if addon == MOD and c and path == c[1] then
        local a, b = code:find(c[2], 1, true)
        if a then code, M.wasCut = code:sub(1, a - 1) .. c[3] .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end

M.class = nil
local unitClass = UnitClass
function UnitClass(unit)
    if unit == "player" and M.class then return "Quixclass", "QUIXCLASS", M.class end
    return unitClass(unit)
end
if not rawget(_G, "PawnGetSpecializationInfoForClassID") then
    function PawnGetSpecializationInfoForClassID(class, spec)
        local s = PawnLocal.Specs[class] and PawnLocal.Specs[class][spec]
        return nil, s and s.Name, nil, nil, s and s.Role
    end
end

M.names, M.later = {}, {}
function M.setup()
    M.class = 8
    PawnCommon.AlignNumbersRight = false               -- one text per line: what reached the tooltip, whole
    PawnCommon.Scales = {}
    UADD.UALL.Text = function(en)
        if M.later[en] then return nil, true end
        return M.names[en]
    end
end
function M.say(en, uk, later) M.names[en] = uk; M.later[en] = later or nil end
function M.spec(class, i) return PawnLocal.Specs[class][i].Name end

-- A scale in Pawn's list: Pawn's own (provider, class, spec) or the player's (no provider); nil takes it out.
function M.scale(key, name, provider, class, spec, icon)
    PawnCommon.Scales[key] = name and { LocalizedName = name, Provider = provider, ClassID = class, SpecID = spec,
                                        IconTexturePath = icon } or nil
end
-- A scale entry whose every read throws: our part fails inside the wrapper.
function M.broken(on)
    PawnCommon.Scales.zzBroken = on and setmetatable({}, { __index = function() error("flow: a broken scale") end })
        or nil
end

-- The line from templates tpl(path) and the unenchanted word bw, as Pawn glues it: the scale's colour, its icon
-- and name, ":", its values; then the annotation of `kind` around it.
local function Make(tpl, bw, kind, name, value, base, pct, icon)
    local inner = format("%s%s:", COL, (icon and "|T" .. icon .. ":0|t " or "") .. name)
    if base then inner = inner .. format("  %.1f  %s(%.1f %s)", value, UCOL, base, bw)
    elseif value then inner = inner .. format("  %.1f", value) end
    local k = KIND[kind]
    if kind == "up" then return format(tpl(k), inner, pct, "") end
    if kind == "big" then return format(tpl(k), inner, "") end
    if k then return format(tpl(k), inner) end
    return inner
end
local function Now(path) return PawnLocal[path] end
local function Ours(path) return NS().AL[path] end
local function English(path) return NS().Swap.English(path) end
local function Word(which)
    if which == "en" then return English("BaseValueWord") end
    if which == "uk" then return Ours("BaseValueWord") end
    return PawnLocal.BaseValueWord
end

-- What the tooltip shows for a line Pawn builds now (bw: the unenchanted word Pawn baked: "en", "uk", nil now).
function M.show(kind, name, value, base, pct, icon, bw)
    GameTooltip:ClearLines()
    PawnAddTooltipLine(GameTooltip, Make(Now, Word(bw), kind, name, value, base, pct, icon), 1, 1, 1)
    return GameTooltipTextLeft1:GetText()
end
-- The line whole in our templates ("uk") or in Pawn's English ones ("en"), with that name.
function M.want(which, kind, name, value, base, pct, icon)
    return Make(which == "uk" and Ours or English, Word(which), kind, name, value, base, pct, icon)
end

-- The wrapper: is ours on top, is the function marked before on top, another addon's wrapper over it and gone.
function M.ours() return NS().Scales.Ours(PawnAddTooltipLine) end
function M.mark() M.marked = PawnAddTooltipLine end
function M.same() return PawnAddTooltipLine == M.marked end
function M.foreign(on)
    if on then
        local under = PawnAddTooltipLine
        M.underForeign = under
        PawnAddTooltipLine = function(...) return under(...) end
    else
        PawnAddTooltipLine = M.underForeign
    end
end
function M.lastError() return UADD.lastError end

-- The selector's scale lines now (PawnUIScaleLine1.. to the first missing): one "key\ttext\tcyrfont" per line;
-- cyrfont "1" when the label's font file is a Cyrillic one.
function M.selector()
    local out = {}
    for i = 1, 500 do
        local line = rawget(_G, "PawnUIScaleLine" .. i)
        if type(line) ~= "table" then break end
        if line.ScaleName then
            local fs = line:GetFontString()
            out[#out + 1] = line.ScaleName .. "\t" .. tostring(fs:GetText()) .. "\t"
                .. (UADD.IsCyrFont((fs:GetFont())) and "1" or "0")
        end
    end
    return table.concat(out, "\n")
end
-- lesson 5 again (2026-12-20): the width the next lines are made with (0: not laid out), every line's width now, and
-- our "lost" rows as "why|mod|en" lines.
function M.makeWidth(w) _G.PawnStandInWidth = w end
function M.lineWidth(w)
    for i = 1, 500 do
        local line = rawget(_G, "PawnUIScaleLine" .. i)
        if type(line) ~= "table" then break end
        line:SetWidth(w)
    end
end
function M.lost()
    local db = UADD.DB()
    local r = type(db.health) == "table" and db.health.lost
    local out = {}
    for _, e in pairs(r and r.list or {}) do out[#out + 1] = e.why .. "|" .. e.mod .. "|" .. e.en end
    table.sort(out)
    return table.concat(out, "\n")
end
-- The name Pawn keeps for a scale (never ours: lesson 14).
function M.stored(key) local s = PawnCommon.Scales[key]; return s and s.LocalizedName end
