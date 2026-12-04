-- Lua helpers and steps for flow_eui.py, on the EllesmereUI stand-in (tools/harness/eui) with the real UADD_EllesmereUI.
-- The stand-in is a look-alike of the addon's translation engine (EllesmereUI.L/.Lf/.EnKey, the font fallback fields),
-- a window drawn through L at draw time, a file-scope `local L` capture made before UADD, and a LoadOnDemand-like
-- options page loaded after UADD. Each step draws again (the addon's next draw), then reads what shows, as the player
-- does. HARNESS.eui: inject() puts made-up Ukrainian for the stand-in's made-up English into ns.EUI by
-- "Code."..UADD.Hash(en), as the real data is keyed; R[n]() runs step n and returns a list of {name, ok, detail}.
-- No English of EllesmereUI here: the stand-in's texts are read from EllesmereUIStandIn.T.
local H = HARNESS
local M, R = {}, {}
H.eui, M.R = M, R

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end

local UK = { title = "Хитка дошка гаджетів", tab = "Вкладка плонку", button = "Плонкнути гаджет",
    late = "Хиткий пізній гаджет", capt = "Захоплений гаджет", blizz = "Звичайний гаджет", say = "Гаджет плонкнуто",
    count = "Плонкнуто гаджетів: %d", who = "Плонкнув %s", near = "Поруч знайдено %s",
    a = "Швидкість плонку", b = "Колір гаджета", c = "Скинути всі гаджети", ow = "Власник: %s", on = "Лишилось плонків: %d" }
local SORT = { count = "v", who = "f", near = "n", ow = "f", on = "v" }     -- near: a game name, no route knows it
local S, U, ns, E, O, T, OT, PRE

local function Key(en) return "Code." .. U.Hash(en) end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Uadd(cmd) SlashCmdList.UADD("eui " .. cmd) M.wait(0.3) end
local function Forget()
    for _, f in ipairs({ ns.Words and ns.Words.Forget, ns.Forget }) do pcall(f) end
end
local function Draw()
    S.Draw() O.Redraw() if S.late then S.Late() end
    M.wait(0.1)
end

function M.inject()
    S, U, ns, E = EllesmereUIStandIn, UADD, H.ns.UADD_EllesmereUI, EllesmereUI
    O = EllesmereUIOptionsStandIn
    T, OT, PRE = S.T, O.T, S.PREFIX
    local map = { title = T.title, tab = T.tab, button = T.button, late = T.late, capt = T.capt, blizz = T.blizz,
        say = T.say, count = T.count, who = T.who, near = T.near, a = OT.a, b = OT.b, c = OT.c, ow = OT.who, on = OT.n }
    for k, en in pairs(map) do
        ns.EUI[Key(en)] = UK[k]
        if SORT[k] then ns.SORT[Key(en)] = SORT[k] end
    end
    Forget()
    O.Build()
    Draw()
end

-- What the player reads: the stand-in's strings, then the expected English and ours.
local function Snap()
    return { title = S.title:GetText(), tab = S.tab.fs:GetText(), button = S.button:GetText(), capt = S.captured:GetText(),
        blizz = S.blizz:GetText(), count = S.count:GetText(), who = S.who:GetText(), near = S.near:GetText(),
        a = O.rows[1].label:GetText(), b = O.rows[2].label:GetText(), c = O.rows[3].label:GetText(),
        ow = O.who:GetText(), on = O.left:GetText() }
end
local function English()
    return { title = T.title, tab = T.tab, button = T.button, capt = T.capt, blizz = T.blizz, count = T.count:format(7),
        who = T.who:format(S.NAME), near = T.near:format(S.PLACE), a = OT.a, b = OT.b, c = OT.c,
        ow = OT.who:format("Quix"), on = OT.n:format(3) }
end
local function Ours()
    local e = English()
    return { title = UK.title, tab = UK.tab, button = UK.button, capt = e.capt, blizz = UK.blizz,
        count = UK.count:format(7), who = UK.who:format(S.NAME), near = e.near,           -- a game name unknown: English
        a = UK.a, b = UK.b, c = UK.c, ow = UK.ow:format("Quix"), on = UK.on:format(3) }
end
-- After a walk with no redraw: the capture's English, an exact key, gets ours too (Screen.lua); its next draw: English
local function Walked() local o = Ours() o.capt = UK.capt return o end
local function Diff(got, want)
    local bad = {}
    for k, v in pairs(want) do if got[k] ~= v then bad[#bad + 1] = k .. "=" .. tostring(got[k]) end end
    table.sort(bad)
    return #bad == 0, table.concat(bad, " | ")
end

local function Strings()
    local list = { S.title, S.tab.fs, S.button, S.captured, S.blizz, S.count, S.who, S.near,
        O.rows[1].label, O.rows[2].label, O.rows[3].label, O.who, O.left }
    if S.lateText then list[#list + 1] = S.lateText end
    return list
end
-- The font of every string: "cyr" = UADD's Cyrillic file (also under English: held, owner 2026-11-27),
-- "own" = the addon's own face (Blizzard pick: the game's).
local function Fonts(want)
    local bad, cyr = {}, 0
    for i, fs in ipairs(Strings()) do
        local p = fs:GetFont()
        local isCyr = U.IsCyrFont(p)
        if isCyr then cyr = cyr + 1 end
        local ok
        if want == "cyr" then ok = isCyr else ok = p == E.OWN_FONT or p == E.BLIZZ_FONT end
        if not ok then bad[#bad + 1] = i .. "=" .. tostring(p) end
    end
    return #bad == 0, table.concat(bad, " | ") .. " cyr=" .. cyr
end
local function Boxes()
    local list = H.cyrBoxes(20)
    return #list == 0, table.concat(list, " | "):sub(1, 300)
end
local function Fields(want)       -- the engine's font fields: set (a path) or nil
    local f = E._localeFont
    if want then return U.IsCyrFont(f) and E._localeScript == "cyrillic", tostring(f) .. " " .. tostring(E._localeScript) end
    return f == nil and E._localeScript == nil, tostring(f) .. " " .. tostring(E._localeScript)
end

R[1] = function()
    M.inject()
    S.Late()
    Draw()
    local out = {}
    Res(out, "every text through L / Lf is ours (a game-name slot, the file-scope capture: English)",
        Diff(Snap(), Ours()))
    Res(out, "its late window is ours", S.lateText:GetText() == UK.late, S.lateText:GetText())
    Res(out, "each text in a font with Cyrillic, English too (the engine's fallback)", Fonts("cyr"))
    Res(out, "the engine's font fields hold our Cyrillic font", Fields(true))
    Res(out, "no Cyrillic in a font without it", Boxes())
    return out
end

R[2] = function()
    local out, w = {}, O.Find(OT.a)
    Res(out, "EnKey: a row is found by its shown (Ukrainian) label", w == O.rows[1].widget and O.rows[1].label:GetText() == UK.a)
    Res(out, "EnKey: Ukrainian gives the English key, English and unknown stay", E.EnKey(UK.b) == OT.b
        and E.EnKey(OT.b) == OT.b and E.EnKey("Wibble unknown") == "Wibble unknown", E.EnKey(UK.b))
    Res(out, "EnKey: a page hides the row it finds", O.HideRow(OT.c) and not O.rows[3].widget:IsShown())
    O.rows[3].widget:Show()
    Res(out, "EnKey: odd values come back as they are", E.EnKey(nil) == nil and E.EnKey(5) == 5 and E.EnKey("") == "")
    return out
end

R[3] = function()
    local out = {}
    M.key(true)
    Res(out, "hold key: English at once on the windows already drawn (the addon draws nothing again)", Diff(Snap(), English()))
    Draw()
    Res(out, "hold key: English everywhere on its next draw (also the options row and the capture)", Diff(Snap(), English()))
    Res(out, "hold key: the English stays in UADD's font, the fields stay", Fonts("cyr") and Fields(true))
    Res(out, "hold key: EnKey still finds the row", O.Find(OT.a) == O.rows[1].widget)
    Res(out, "hold key: no boxes", Boxes())
    M.key(false)
    Res(out, "release: ours again at once on the windows already drawn", Diff(Snap(), Walked()))
    Draw()
    Res(out, "release: ours on the next draw", Diff(Snap(), Ours()))
    Res(out, "release: Cyrillic in a font with it", Fonts("cyr") and Boxes())
    return out
end

R[4] = function()
    local out = {}
    Uadd("off")
    -- its own face comes back with its next draw: its refresh re-fonts no drawn string (EllesmereUI.lua:1056)
    Res(out, "off: at once, on the windows already drawn: English, the font fields nil, no boxes",
        Diff(Snap(), English()) and Fields(false) and Boxes())
    Draw()
    Res(out, "off: English back on a redraw, options page too", Diff(Snap(), English()))
    Res(out, "off: the addon's own font on every string", Fonts("own"))
    Res(out, "off: the round trip still finds the row", O.Find(OT.a) == O.rows[1].widget)
    local line = #H.chat
    S.Say(T.say)
    Res(out, "off: a print stays English", H.chat[line + 1] == PRE .. T.say, H.chat[line + 1])
    Uadd("on")
    Draw()
    Res(out, "on: ours again, in a Cyrillic font", Diff(Snap(), Ours()) and Fonts("cyr") and Fields(true))
    local all = true
    for i = 1, 3 do
        Uadd("off") Draw() all = all and Diff(Snap(), English()) and Fonts("own") and Fields(false)
        Uadd("on") Draw() all = all and Diff(Snap(), Ours()) and Fonts("cyr") and Fields(true)
    end
    Res(out, "off and on three more times: exact each way", all)
    Res(out, "no boxes", Boxes())
    return out
end

R[5] = function()
    local out, orig = {}, S.Orig
    local odd = { 5, 0, -1, 1e308, true, false, "", " ", "---", "%", "%d", "100%", "x\0y", string.rep("x", 5000),
        "Wibble unknown", "Привіт", "wobbly gizmo", {}, print, 0 / 0 }
    local bad = {}
    local function Same(a, b) return rawequal(a, b) or (a ~= a and b ~= b) end
    local function Cmp(name, f, g, ...)
        local ok1, r1 = pcall(f, ...)
        local ok2, r2 = pcall(g, ...)
        if ok2 and not ok1 then return end                       -- ours may not fail where the addon's own does not
        if (ok1 and not ok2) or (ok1 and not Same(r1, r2)) then bad[#bad + 1] = name .. ":" .. tostring(r2) end
    end
    Cmp("L nil", E.L, orig.L, nil)
    Cmp("EnKey nil", E.EnKey, orig.EnKey, nil)
    for i, v in ipairs(odd) do
        Cmp("L" .. i, E.L, orig.L, v)
        Cmp("EnKey" .. i, E.EnKey, orig.EnKey, v)
        Cmp("Lf" .. i, E.Lf, orig.Lf, v, 5)
    end
    H.secret["secret gizmo"] = true
    H.Secret(true)
    Cmp("L secret", E.L, orig.L, "secret gizmo")
    Cmp("Lf secret", E.Lf, orig.Lf, "secret gizmo", 5)
    Cmp("EnKey secret", E.EnKey, orig.EnKey, "secret gizmo")
    H.Secret(false)
    Cmp("Lf too few args", E.Lf, orig.Lf, T.count)
    Cmp("Lf bad number", E.Lf, orig.Lf, T.count, "wobbly gizmo")
    Cmp("Lf nil name", E.Lf, orig.Lf, T.who, nil)
    Res(out, "odd values (nil, number, secret-like, empty, letterless, table, NaN, long) pass through as the addon's own do",
        #bad == 0, table.concat(bad, " | "):sub(1, 300))
    Res(out, "L(nil) is nil and a number is a number", E.L(nil) == nil and E.L(5) == 5 and E.L("") == "")
    local half = tostring(select(2, pcall(E.Lf, T.who:gsub("%%s", "%%d"), "wobbly gizmo")))
    Res(out, "an English filler in a value slot never comes out half Ukrainian", not (half:find("wobbly") and half:find("[\208\209]")), half)
    Res(out, "a game-name slot (unknown name) keeps the whole English", E.Lf(T.near, "Wibbleford") == T.near:format("Wibbleford")
        and E.Lf(T.near, "wobbly gizmo") == T.near:format("wobbly gizmo"), E.Lf(T.near, "Wibbleford"))
    Res(out, "a free name slot is ours around any name", E.Lf(T.who, "wobbly gizmo") == UK.who:format("wobbly gizmo"),
        E.Lf(T.who, "wobbly gizmo"))
    Res(out, "no boxes", Boxes())
    return out
end

R[6] = function()
    local out, mt = {}, getmetatable(ns.EUI)
    Draw()
    setmetatable(ns.EUI, { __index = function() error("eui: planted error") end })
    Forget()
    local gave, thrown = {}, false
    local whole = true
    for i = 1, 6 do      -- texts our data lacks: the lookup meets the planted error
        local en, tpl = "Plonk wibble " .. i, "Plonk wibble %s " .. i
        local ok, a = pcall(E.L, en)
        local ok2, b = pcall(E.Lf, tpl, "Quix")
        thrown = thrown or not ok or not ok2
        whole = whole and a == en and b == tpl:format("Quix")
        gave[#gave + 1] = tostring(a) .. "/" .. tostring(b)
    end
    setmetatable(ns.EUI, mt)
    M.wait(0.3)
    Res(out, "an error inside our wrapper: L and Lf throw nothing", not thrown, gave[1])
    Res(out, "an error inside our wrapper: the answer is the addon's whole English", whole, gave[1])
    Draw()
    Res(out, "5 errors turn the module off, English and the addon's font back",
        not ns.On() and Diff(Snap(), English()) and Fonts("own") and Fields(false), tostring(ns.On()))
    Forget()
    return out
end

function M.say(msg) local n = #H.chat S.Say(msg) return H.chat[n + 1] end
R[7] = function()
    local out = {}
    Uadd("on")
    Draw()
    -- Its prints are not in the first landing (lead, 2026-12-04): its chat lines pass through as it writes them.
    local errs = #H.errors
    local mine, unknown = M.say(T.say), M.say("Wibble plonk")
    Res(out, "a print passes through untouched (its prefix and English)", mine == PRE .. T.say, mine)
    Res(out, "its prefix with an unknown text is left alone", unknown == PRE .. "Wibble plonk", unknown)
    M.key(true)
    local held = M.say(T.say)
    M.key(false)
    Res(out, "held: the print is English", held == PRE .. T.say, held)
    Res(out, "prints: no error", #H.errors == errs, (H.errors[errs + 1] or {}).msg)
    local fight = InCombatLockdown
    Uadd("off")
    InCombatLockdown = function() return true end
    Uadd("on")
    Draw()
    local ok = Diff(Snap(), Ours()) and Fonts("cyr")
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.1)
    Draw()
    Res(out, "turned on in a fight: ours at once or when the fight ends, no error", ok or Diff(Snap(), Ours()))
    Res(out, "no boxes", Boxes())
    return out
end

-- The addon's call Lf(template, values...): the answer, or nil when it throws (halves_eui.py).
function M.lf(en, ...)
    if not S then M.inject() end
    local ok, r = pcall(E.Lf, en, ...)
    if ok then return r end
end
-- What the English template gives with the same values (what "stays English" looks like after the format).
function M.fmt(en, ...)          -- as the game's string.format, positional slots too (the module's own filler)
    local fill = ns and ns.Engine and ns.Engine.Format
    if fill then return fill(en, { ... }, select("#", ...)) end
    local ok, r = pcall(string.format, en, ...)
    if ok then return r end
end

function M.real(en)              -- a real text of the addon's (read by Python at run time) put through L
    if not S then M.inject() end
    local want = ns.EUI[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    return E.L(en), want
end
