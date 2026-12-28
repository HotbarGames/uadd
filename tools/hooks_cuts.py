"""For tools/test_hooks.py: the stand-ins of the core around UADD/Hooks.lua, and the mutants (each cuts one part of a
file of UADD/ and wants a case to fail)."""

STUBS = r"""
local U = UADD
GAVEUP = {}
function U.CyrOnLocked(fs)
    if fs.noObject then return false end
    fs:SetFontObject(BASE)
    return U.IsCyrFont((fs:GetFont()))
end
function U.CyrOnOwn() return false end
function U.CyrFontPath() return CYR end
function U.SetFontSelf(fs, p, s, f) fs:SetFont(p, s, f) end
function U.BoxBad(fs) return GAVEUP[fs] == true end
function U.BoxGiveUp(fs) GAVEUP[fs] = true end
BACKS, TIMERS = {}, {}
function U.FontBack(fs, was)
    BACKS[fs] = was or true
    if type(was) == "table" and was.path == ARN then fs:SetFont(ARN, was.size, was.flags) else fs:SetFont(LAT, 12, "") end
end
function U.SaveFont(fs) local p, s, f = fs:GetFont() return { path = p, size = s, flags = f } end
NOW = 1
function GetTime() return NOW end
C_Timer = { After = function(_, f) TIMERS[#TIMERS + 1] = f end }
function RunTimers() local t = TIMERS TIMERS = {} for _, f in ipairs(t) do f() end end
"""

MUTANTS = {
    "keep": ("CharFix.lua", "        elseif not Mark(Decode(c)) then\n            return Keep(c)\n", ""),
    "again": ("Hooks.lua", "        Again(fs, hand)\n", ""),
    "frame": ("Hooks.lua", "if frame[fs] ~= now then", "if false then"),
    "last": ("Hooks.lua", "    if Lacks(fs, true) then Queue(fs, \"last\") end", ""),
    "lastagain": ("Hooks.lua", "U.BoxBad(fs) then return Queue(fs, \"last\") end", "U.BoxBad(fs) then return end"),
    "same": ("Hooks.lua", "if not (hand and was and H.Same(fs, was)) then", "if true then"),
    "shared": ("Hooks.lua", "        if type(set) == \"function\" then", "        if false then"),
    "unknown": ("Hooks.lua", "U.CharFix.Decode(c)) ~= true", "U.CharFix.Decode(c)) == false"),
    "look": ("Hooks.lua", "        if what == \"look\" then OnFont(fs, true) end\n", ""),
    "given": ("Hooks.lua", "later[fs] == \"look\" then later[fs] = \"hook\" end", "false then end"),
    "cap": ("Hooks.lua", "if n > MAX then", "if false then"),
    "own": ("Hooks.lua", "if busy or own > 0 or", "if busy or"),
    "byhand": ("Hooks.lua", "not byhand and pcall(U.CyrOnLocked, fs)", "pcall(U.CyrOnLocked, fs)"),
    "half": ("Hooks.lua", "tries[fs] = (tries[fs] or 0) + 2 ", "do end "),
    "cheap": ("Hooks.lua", "(tries[fs] or 0) + 0.05", "(tries[fs] or 0) + 1"),
    "newest": ("Hooks.lua", "    if latest[fs] and U.SaveFont then latest[fs] = U.SaveFont(fs) end\n", ""),
    "newer": ("Hooks.lua", "            if latest[fs] then Newer(fs) end\n", ""),
    "newerours": ("Hooks.lua", "Norm(path) == Norm(U.CyrFontPath()) or", "false or"),
    "forgot": ("Hooks.lua", " or H.Same(fs, was) then latest[fs] = nil", " then latest[fs] = nil"),
    "wrap": ("Hooks.lua", "        local ok, yes = pcall(Later, fs)\n", "        local ok, yes = false\n"),
    "glue": ("Hooks.lua", "        local ok, yes = pcall(Later, fs)\n", "        local ok, yes = pcall(H.Watch, fs)\n"),
    "order": ("Hooks.lua", "if not (C_Timer and C_Timer.After) then", "if true then"),
    "tipline": ("Hooks.lua", " or TipLine(fs)\n", "\n"),
    "latest": ("Hooks.lua", "if U.SaveFont then latest[fs] = U.SaveFont(fs) end", ""),
    "menuback": ("MenuRow.lua", "        if was then pcall(U.FontBack, fs, was) end\n", ""),
    "tipfix": ("Hooks.lua", "        return CF.Fix(uk, path, true)\n", "        return uk\n"),
    "menufix": ("MenuRow.lua", "if U.CharFix then s, _, uses = U.CharFix.Fix(uk, (fs:GetFont()), true) end", ""),
    "english": ("Hooks.lua", "    if not c then return false end\n", "    if not c then return true end\n"),
}
