-- Lua helpers for flow_font_sweep.py, part 2 (docs/LESSONS18.md lesson 114): the fix with its hook dead, the redraw's
-- gap, a lost object tried again, the cost with nobody setting a font, a real module. Run after flow_font_sweep.lua and
-- menu_compositor.lua, before the game starts (the real module's step: after it). Every text and file name is made up.
-- Each M.<step>() returns a list of what went wrong (empty: passed).
local H = HARNESS
local M = H.btn
local Bad, Name, Pump = M.h.Bad, M.h.Name, M.h.Pump
local S = M.s
local HasCyr, Sweep, Start, Face, Look, mod = S.HasCyr, S.Sweep, S.Start, S.Face, S.Look, S.mod

-- M.hookDead (set before the game starts): a client whose hooksecurefunc on a font object does nothing. M.ownDead: only
-- on an addon's own object (OwnFont.lua's hook), so the look after a sweep and once a second does that hook's work.
local hook = hooksecurefunc
function hooksecurefunc(o, ...)
    if (M.hookDead or M.ownDead) and type(o) == "table" and rawget(o, "__type") == "Font"
        and (M.hookDead or not Name(o):find("^UADD_")) then return end
    return hook(o, ...)
end

-- ── 9 the hook dead: every kind of text on screen is ours again by the look once a second ─────────────────────
local function Boxes(fs) return HasCyr(fs:GetText()) and (not H.drawsCyr(fs) or H.boxSuspect(fs)) and true or false end

-- What is on screen: { name, seen() -> boxes now? }. A tooltip's lines by U.TipLines, a game menu's row by U.MenuRow.
local function Kinds()
    local U, out = UADD, {}
    local function Kind(name, fs, act) out[#out + 1] = { name, function() if act then act() end return Boxes(fs) end, fs } end
    local tip, n = FlowSweepTip, 0
    for i = 1, 2 do
        _G["FlowSweepTipTextLeft" .. i] = tip:CreateFontString("FlowSweepTipTextLeft" .. i, nil, "GameTooltipText")
    end
    tip.NumLines = function() return n end
    tip.AddLine = function(_, t) n = n + 1 _G["FlowSweepTipTextLeft" .. n]:SetText(t) end
    local UK = { [M.EN] = M.UK, ["A long gizmo line"] = S.LONG }
    U.TipLines({ tips = {}, own = { "FlowSweepTip" }, from = "FlowSweep", wanted = function() return true end,
        words = { Translate = function(s) return UK[s] end } }).Install()
    tip:AddLine(M.EN)
    tip:AddLine("A long gizmo line")
    local row
    MenuUtil.CreateContextMenu(UIParent, function(_, root)
        root:CreateButton(M.EN):AddInitializer(function(b) row = U.MenuRow(b, M.EN, M.UK) end)
    end)
    Kind("label on a game's object", mod.game)
    Kind("label on an addon's object", mod.plain)
    Kind("two lines, over 200 bytes", mod.long)
    Kind("under 3 letters", mod.short)
    Kind("tooltip line", FlowSweepTipTextLeft1)
    Kind("tooltip, long", FlowSweepTipTextLeft2)
    Kind("menu row", H.compositor.rows()[1])
    Kind("button", mod.bfs, function() H.unhover(mod.b) end)
    Kind("button, mouse on", mod.bfs, function() H.hover(mod.b) end)
    Kind("button, disabled", mod.bfs, function() H.unhover(mod.b) mod.b:Disable() end)
    Kind("on the addon's own object", mod.own, function() mod.b:Enable() end)
    return out, row
end
function M.sweepDead()
    local bad = {}
    Start()
    local kinds, row = Kinds()
    Bad(bad, row ~= nil, "the setup: no menu row of ours")
    for _, k in ipairs(kinds) do Bad(bad, HasCyr(k[3]:GetText()) and not k[2](), "before: " .. k[1]) end
    local took = {}
    for i = 1, 8 do                                              -- at 8 points of the second, the last 4 in a fight
        if i == 5 then H.combat = true H.fire("PLAYER_REGEN_DISABLED") end
        Pump(1.5 + 0.13 * i)
        Sweep()
        Bad(bad, kinds[1][2](), "the setup: no boxes with the hook dead")
        local open, t = #kinds, 0
        local fine = {}
        while open > 0 and t < 3 do
            for _, k in ipairs(kinds) do
                if not fine[k] and not k[2]() then
                    fine[k], open = true, open - 1
                    took[k[1]] = math.max(took[k[1]] or 0, t)
                end
            end
            H.step(0.05)
            t = t + 0.05
        end
        for _, k in ipairs(kinds) do Bad(bad, fine[k], "sweep " .. i .. (i > 4 and " (a fight)" or "") .. ": boxes for 3 s: " .. k[1]) end
    end
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    Pump(0.5)
    Look(bad, "at the end")
    M.dead = {}
    for _, k in ipairs(kinds) do
        M.dead[#M.dead + 1] = ("%s %.2f s"):format(k[1], took[k[1]] or -1)
        Bad(bad, (took[k[1]] or 9) <= 1.11, k[1] .. ": " .. tostring(took[k[1]]) .. " s")
    end
    return bad
end

-- ── 10 the redraw's gap grows while the sweeps go on, and is short again after a calm minute ──────────────────
function M.sweepGap()
    local bad = {}
    Start()
    local function Draws(s) local n = mod.draws Pump(s) return mod.draws - n end
    for _ = 1, 180 do Sweep() Pump(0.5) end                      -- 90 s of it: the gap is 80 s or more now
    Pump(400)                                                    -- past the last wait, and a calm minute
    Sweep()
    Bad(bad, Draws(0.2) == 1, "a sweep after the calm: no redraw at once")
    Sweep()
    Bad(bad, Draws(11) == 1, "the next one: no redraw within 11 s, so the gap is still long")
    for _ = 1, 180 do Sweep() Pump(0.5) end                      -- a last redraw, then a calm shorter than its gap
    local n, t = mod.draws, 0
    while mod.draws == n and t < 700 do Pump(1) t = t + 1 end
    Pump(math.max(0, 65 - t))
    Sweep()
    Bad(bad, Draws(0.2) == 1, "65 s after the last sweep, the gap not over: no redraw at once")
    return bad
end

-- ── 11 one object lost to the addon's own guard: the others go on, and it is tried again ─────────────────────
function M.sweepRetry()
    local bad = {}
    Start()
    local o, guard, tries = mod.game:GetFontObject(), true, 0
    local set = o.SetFont
    o.SetFont = function(self, path, ...)                        -- the addon's guard: ours never takes
        tries = tries + 1
        if guard then return set(self, "Interface\\AddOns\\FlowSweep\\Letters.ttf", ...) end
        return set(self, path, ...)
    end
    Sweep()
    Pump(1.2)
    local n = tries
    Pump(20)
    Bad(bad, tries - n <= 1, "a lost object is set " .. (tries - n) .. " times in 20 s")
    guard = false
    Pump(31)
    Bad(bad, UADD.IsCyrFont((o:GetFont())), "the lost object is not tried again")
    Look(bad, "their guard gone")
    return bad
end

-- ── 12 nobody sets a font: how many font calls the fix makes; a size read back a hair off is the same size ───
function M.sweepCost()
    local bad, n, sets, objects = {}, 0, 0, 0
    Start()
    Pump(1.2)
    for _, name in ipairs(GetFonts()) do
        local o = rawget(_G, name)
        if name:find("^UADD_CyrFont") or name:find("^UADD_AltFont") then
            objects = objects + 1
            local get, set = o.GetFont, o.SetFont
            o.GetFont = function(...)
                n = n + 1
                local p, s, f = get(...)
                return p, s + 0.0001, f
            end
            o.SetFont = function(...) sets = sets + 1 return set(...) end
        end
    end
    Pump(20)
    M.cost, M.objects = n / 20, objects
    Bad(bad, n <= 21 * objects + 10, "20 s with no sweep: " .. n .. " reads of " .. objects .. " objects")
    Bad(bad, sets == 0, "20 s with no sweep: " .. sets .. " sets")
    return bad
end

-- ── 13 a real module (GTFO's, flow_gtfo.py's stand-in with its windows): every text on its frames ─────────────
local function Theirs(w)                                         -- on GTFO's frames, a closed one too; not our measure
    while w do
        if tostring(rawget(w, "__name")):find("^GTFO") then return true end
        w = rawget(w, "__parent")
    end
end
function M.sweepLanded()
    local bad, n = {}, 0
    H.boxQuiet = true
    local function All(what)
        n = 0
        for _, w in ipairs(H.widgets()) do
            if rawget(w, "__type") == "FontString" and HasCyr(rawget(w, "__text")) and Theirs(w) then
                n = n + 1
                Bad(bad, not H.boxSuspect(w), what .. ": boxes: " .. tostring(rawget(w, "__text")):sub(1, 40) .. " "
                    .. tostring((w:GetFont())) .. " " .. Name(w:GetFontObject()))
            end
        end
        Bad(bad, n >= 5, what .. ": only " .. n .. " Ukrainian texts")
    end
    All("before")
    Bad(bad, Sweep() > 0, "the setup: none of ours")
    All("at once")
    Pump(1)
    All("a second later")
    Sweep()
    All("again, at once")
    for round = 1, 2 do                                          -- a font with our letters, 12 s later this one (step 35)
        Sweep("Fonts\\ARIALN.TTF")
        Pump(12)
        Sweep()
        All("round " .. round .. " after a font with our letters, at once")
        Pump(1)
        All("round " .. round .. " after a font with our letters, a second later")
    end
    M.landed = n
    return bad
end
