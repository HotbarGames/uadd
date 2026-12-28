-- Lua helpers for flow_font_sweep.py (docs/LESSONS18.md lesson 114): another addon's font setting puts a Latin file on
-- every font object GetFonts() lists, UADD's too. Run after flow_button.lua (its cuts and helpers), before the game
-- starts. A stand-in module with each kind of text; every text and file name is made up. Each M.<step>() returns a list
-- of what went wrong (empty: passed).
local H = HARNESS
local M = H.btn
local Bad, Name, Objects, Same, Pump, FRIZ = M.h.Bad, M.h.Name, M.h.Objects, M.h.Same, M.h.Pump, M.h.FRIZ

local LATIN = "Interface\\AddOns\\FlowSweep\\Letters.ttf"      -- the addon's pick: no Cyrillic
H.fontFiles[LATIN:lower()] = true
local LONG = ("Довгий рядок про штучку, яка хитається і їздить. "):rep(4) .. "\nІ ще один рядок."
local EN_LONG = ("A long line on a gizmo that wobbles and rides. "):rep(5) .. "\nAnd one more line."
local SIGMA = "\206\163 хитка"                                 -- Σ: our first file lacks it (CharFix's object)

local mod = { on = false, kept = {}, draws = 0 }
local function Cyr(x) return UADD.IsCyrFont((x:GetFont())) end
local function HasCyr(t) return type(t) == "string" and t:find("[\208\209][\128-\191]") ~= nil end

-- The setting itself: `file` on every font object at its own size. Same way, one object.
local function Face(o, file)
    local _, size, flags = o:GetFont()
    pcall(o.SetFont, o, file, size or 12, flags or "")
end
local function Sweep(file)
    local n = 0
    for _, name in ipairs(GetFonts()) do
        local o = rawget(_G, name)
        if type(o) == "table" and o.SetFont then Face(o, file or LATIN) if name:find("^UADD_") then n = n + 1 end end
    end
    return n
end

-- ── The stand-in module ───────────────────────────────────────────────────────────────────────────────────────
local function Words(uk)
    local U = UADD
    mod.draws = mod.draws + (uk and 1 or 0)
    for _, r in ipairs(mod.texts) do
        local fs = r.fs
        if uk then
            if U.OwnCyr(fs) or U.CyrFix(fs, mod.kept) then fs:SetText(r.uk) end    -- its own Cyrillic object stays
        else
            fs:SetText(r.en)
            U.CyrUnfix(fs, mod.kept)
        end
    end
    if uk then
        if U.ButtonCyr(mod.b) then mod.b:SetText(M.UK) end
        if mod.fix then mod.fix() end
    else
        mod.b:SetText(M.EN)
        U.ButtonBack(mod.b)
    end
end
local function Uadd(msg) return H.call("/uadd " .. msg, SlashCmdList.UADD, msg) end

local function Build()
    local U, f = UADD, CreateFrame("Frame", "FlowSweep", UIParent)
    f:SetPoint("CENTER")
    f:SetSize(300, 200)
    f:Show()
    local plain = CreateFont("FlowSweepFont")                    -- the addon's own object: Latin
    plain:SetFont(FRIZ, 15, "OUTLINE")
    local own = CreateFont("FlowSweepCyrFont")                   -- the addon's own object: Cyrillic till the sweep
    own:SetFont("Fonts\\ARIALN.TTF", 13, "")
    mod.texts = {}
    local function Text(o, uk, en, parent)
        local fs = (parent or f):CreateFontString(nil, "OVERLAY")
        fs:SetFontObject(o)
        fs:SetText(en or M.EN)
        mod.texts[#mod.texts + 1] = { fs = fs, uk = uk or M.UK, en = en or M.EN, o = o }
        return fs
    end
    mod.game, mod.plain = Text(GameFontNormal), Text(plain)
    mod.long = Text(plain, LONG, EN_LONG)
    mod.short = Text(GameFontHighlightSmall, "Їй", "It")         -- under 3 Cyrillic letters: no guard judges it
    mod.own = Text(own)
    local tip = CreateFrame("GameTooltip", "FlowSweepTip", UIParent)
    tip:SetPoint("CENTER")
    tip:Show()
    mod.tip = Text(plain, nil, nil, tip)
    mod.hand = Text(plain)
    mod.hand:SetFont(FRIZ, 13, "")                               -- its file set by hand
    U.Glue.Watch(mod.plain, "flowsweep")
    mod.b = CreateFrame("Button", "FlowSweepBtn", f, "UIPanelButtonTemplate")
    mod.b:SetPoint("CENTER")
    mod.b:SetSize(120, 22)
    mod.b:Show()
    mod.b:SetText(M.EN)
    mod.bfs, mod.states = mod.b:GetFontString(), Objects(mod.b)
    U.RegisterModule("flowsweep", { title = "FlowSweep", Command = function(arg)
        if arg == "on" then mod.on = true Words(true) elseif arg == "off" then mod.on = false Words(false) end
    end })
    U.OnOriginal(function(show) if mod.on then Words(not show) end end, "flowsweep")
end

-- Every text shown now: Ukrainian (or `en`: whole English is right too) and no box. The button in each state.
local function Look(bad, what, but, en)
    local function One(fs, name, uk)
        local t = fs:GetText()
        if fs == but then return end
        Bad(bad, not (HasCyr(t) and (not H.drawsCyr(fs) or H.boxSuspect(fs))), what .. ": boxes on " .. name .. ": "
            .. tostring((fs:GetFont())) .. " " .. Name(fs:GetFontObject()))
        if not en then Bad(bad, t == uk, what .. ": " .. name .. " is not Ukrainian: " .. tostring(t)) end
    end
    for i, r in ipairs(mod.texts) do One(r.fs, "text " .. i, r.uk) end
    for _, act in ipairs({ "hover", "unhover" }) do H[act](mod.b) One(mod.bfs, "button, " .. act, M.UK) end
    mod.b:Disable() One(mod.bfs, "button, off", M.UK)
    mod.b:Enable() One(mod.bfs, "button, on", M.UK)
end
local function Start()
    H.boxQuiet = true                    -- a frame of boxes between the sweep and the redraw is looked at here, by Look
    Build()
    Uadd("flowsweep on")
end

-- ── 1 the font changed with our texts on screen ───────────────────────────────────────────────────────────────
function M.sweepShown()
    local bad = {}
    Start()
    mod.texts[2].uk = SIGMA                                      -- CharFix's own object too
    mod.plain:SetText(SIGMA)
    Look(bad, "before")
    Bad(bad, Name(mod.plain:GetFontObject()):find("^UADD_AltFont"), "the setup: no UADD_AltFont on a text")
    local p, size, flags = mod.long:GetFont()
    local kinds = {}
    for _, n in ipairs(GetFonts()) do kinds[n:match("^UADD_%a+") or ""] = true end
    Bad(bad, kinds.UADD_CyrFont and kinds.UADD_CyrFontB and kinds.UADD_AltFont, "the setup: a kind of ours is not made")
    Bad(bad, Sweep() > 3, "the setup: GetFonts lists none of ours")
    Look(bad, "at once", mod.own)                                -- before one frame passed
    local p2, size2, flags2 = mod.long:GetFont()
    Bad(bad, p2 == p and size2 == size and flags2 == flags, "our file, size or flags changed: " .. tostring(p2)
        .. " " .. tostring(size2) .. " " .. tostring(flags2))
    Pump(0.1)
    Look(bad, "a moment later")                                  -- its own object lost its Cyrillic: ours now
    Sweep()                                                      -- the setting picked again
    Look(bad, "again, at once")
    return bad
end

-- ── 2 off after the sweep: the addon's own fonts as they are now ──────────────────────────────────────────────
function M.sweepOff()
    local bad = {}
    Start() Sweep() Pump(0.1) Uadd("flowsweep off")
    local function Back(but)
        for i, r in ipairs(mod.texts) do
            local p, o = r.fs:GetFont(), r.fs:GetFontObject()
            Bad(bad, r.fs:GetText() == r.en and (r.fs == but or o == r.o), "off: text " .. i .. " not its own: " .. Name(o))
            Bad(bad, r.fs == but or p == (r.fs == mod.hand and FRIZ or LATIN), "off: text " .. i .. " has a stale file: " .. p)
        end
    end
    Back(mod.own)       -- the core lent that one our font in the sweep's own call, so its module holds no record of it:
    Bad(bad, mod.bfs:GetText() == M.EN and Same(Objects(mod.b), mod.states), "off: the button's own objects are not back")
    Pump(1.1) Back()                                             -- back within a second (OwnFont.lua)
    Uadd("flowsweep on")
    Look(bad, "on again")
    return bad
end

-- ── 3 the setting on at login: the sweep a second after it, before our first text and after it ───────────────
function M.sweepLogin()
    local bad = {}
    Sweep()                                                      -- the core made what it makes at login; no text yet
    Start()
    Look(bad, "our first text after the sweep")
    Pump(1)
    Sweep()                                                      -- and the addon's second pass over our text
    Look(bad, "the second pass", mod.own)
    Pump(0.1)
    Look(bad, "a moment later")
    return bad
end

-- ── 4 a setter no hook of ours sees (the client's own way in): the read-back, and the look once a second ─────
local function Quietly(o, file)
    local f = rawget(o, "__font")
    rawset(o, "__font", { file, f[2], f[3] })
    for _, w in ipairs(H.widgets()) do
        if rawget(w, "__fontObject") == o and rawget(w, "__type") ~= "Font" and not rawget(w, "__hand") then
            rawset(w, "__font", { file, f[2], f[3] })
        end
    end
end
function M.sweepReadBack()
    local U, bad = UADD, {}
    Start()
    Uadd("flowsweep off")
    local function All()
        for _, n in ipairs(GetFonts()) do if n:find("^UADD_CyrFont") then Quietly(rawget(_G, n), LATIN) end end
    end
    All()
    Uadd("flowsweep on")                                         -- the kept copies are used again
    Look(bad, "a kept copy used again")
    for i, r in ipairs(mod.texts) do                             -- by our object, not by a file pinned by hand
        Bad(bad, r.fs == mod.hand or not rawget(r.fs, "__hand"), "text " .. i .. ": a file set by hand, not our copy")
    end
    return bad
end
function M.sweepTick()
    local bad = {}
    Start()
    Pump(4)                                                      -- past the box guard's first look at new texts
    for _, n in ipairs(GetFonts()) do if n:find("^UADD_CyrFont") then Quietly(rawget(_G, n), LATIN) end end
    Bad(bad, not Cyr(mod.game), "the setup: the file did not change")
    Pump(1.5)
    Look(bad, "within 1.5 s")
    return bad
end

-- ── 5 the addon sets its font again and again: one put-back for each, no recursion, few redraws ───────────────
function M.sweepFight()
    local bad = {}
    Start()
    local o = mod.game:GetFontObject()
    local raw, sets, deep, most = o.SetFont, 0, 0, 0
    o.SetFont = function(...)
        sets, deep = sets + 1, deep + 1
        if deep > most then most = deep end
        local r = raw(...)
        deep = deep - 1
        return r
    end
    local draws = mod.draws
    for _ = 1, 50 do Face(o, LATIN) end
    Bad(bad, sets == 100, "50 sets of theirs made " .. sets .. " calls, not 100")
    Bad(bad, most <= 2, "nested " .. most .. " deep")
    for _ = 1, 120 do Sweep() Pump(0.5) end                      -- a minute of it, twice a second
    Look(bad, "after a minute")
    Bad(bad, sets <= 100 + 2 * 120 + 4 * 10, "a minute: " .. sets .. " calls")
    Bad(bad, mod.draws - draws >= 1 and mod.draws - draws <= 4, "a minute: " .. (mod.draws - draws) .. " redraws")
    local n = sets
    Pump(5)
    Bad(bad, sets == n, "calls go on with nobody setting: " .. (sets - n))
    M.fight = { sets = sets, draws = mod.draws - draws, deep = most }
    return bad
end

-- ── 6 the addon guards its own font the same way: it wins, and our texts go English, never boxes ─────────────
function M.sweepLost()
    local bad = {}
    Start()
    local calls, deep, most = 0, 0, 0
    for _, n in ipairs(GetFonts()) do
        local o = rawget(_G, n)
        if n:find("^UADD_") then
            hooksecurefunc(o, "SetFont", function(self, path)
                calls, deep = calls + 1, deep + 1
                if deep > most then most = deep end
                if path ~= LATIN then Face(self, LATIN) end
                deep = deep - 1
            end)
        end
    end
    Sweep()
    Bad(bad, most <= 3, "the two guards call each other " .. most .. " deep")
    Pump(0.2)
    Look(bad, "their guard wins", nil, true)
    local n = calls
    Pump(30)
    Bad(bad, n < 400 and calls - n < 200, "no end of it: " .. n .. " calls, then " .. (calls - n))
    Look(bad, "30 s later", nil, true)
    return bad
end

-- ── 7 a module's own named object (UADD_DJFont1's kind), made with no help of the core ────────────────────────
function M.sweepAdopt()
    local bad = {}
    Start()
    local o = CreateFont("UADD_FlowSweepOwn")
    o:SetFont(UADD.CyrFontPath(), 17, "")
    local fs = FlowSweep:CreateFontString(nil, "OVERLAY")
    fs:SetFontObject(o)
    fs:SetText(M.UK)
    Sweep()
    Pump(0.1)
    local _, size = fs:GetFont()
    Bad(bad, H.drawsCyr(fs) and size == 17, "a module's own object: " .. tostring((fs:GetFont())) .. " " .. tostring(size))
    Sweep()
    Bad(bad, H.drawsCyr(fs), "the next sweep: not at once")
    return bad
end

-- ── 8 a fight: our file back at once also there; the redraw waits for its end ─────────────────────────────────
function M.sweepCombat()
    local bad = {}
    Start()
    H.combat = true H.fire("PLAYER_REGEN_DISABLED")
    local draws = mod.draws
    Sweep()
    Look(bad, "in a fight, at once", mod.own)
    Pump(2)
    Look(bad, "in a fight, a moment later")                      -- its own object lost its Cyrillic: ours (step 14)
    Bad(bad, mod.draws == draws, "a redraw in the fight")
    H.combat = false H.fire("PLAYER_REGEN_ENABLED")
    Pump(1.2)
    Bad(bad, mod.draws == draws + 1, "no redraw after the fight")
    Look(bad, "after the fight")
    return bad
end

M.s = { HasCyr = HasCyr, Sweep = Sweep, Start = Start, Face = Face, Look = Look, mod = mod, LONG = LONG }   -- for part 2
