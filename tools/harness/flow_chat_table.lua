-- Lua helpers for flow_chat_table.py (docs/LESSONS18.md lesson 114): what an addon prints from its OWN word table that we
-- filled, while the chat's font has no Ukrainian letters (UADD/ChatTable.lua). Run after flow_button.lua (its cuts),
-- before the game starts. No text of an addon here: keys come from the module's ChatKeys.lua, words from its table.
-- Each M.<step>() returns a list of what went wrong (empty: passed).
local H = HARNESS
local M = H.btn
local Bad = M.h.Bad

local LATIN, CLIENT = "Interface\\AddOns\\FlowChat\\Latin.ttf", "Fonts\\ARIALN.TTF"
H.fontFiles[LATIN:lower()] = true

local function Cyr(t) return type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil end
local function Wait() H.pump(12, function() return false end, 0.05) end
local function Face(file, frame)
    UADD.GLYPH_HAVE[LATIN:lower()] = { full = true, lack = {}, 32, 126 }
    ;(frame or DEFAULT_CHAT_FRAME):SetFont(file, 14, "")
    Wait()
end
local function Hold(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    H.pump(30, function() return false end, 0.05)
end
local function Said(fn, ...)
    local n = #H.chat
    fn(...)
    return table.concat(H.chat, " / ", n + 1)
end
local function Uadd(cmd) SlashCmdList.UADD(cmd) Wait() end
local function Ns() return H.ns["UADD_" .. M.module] end
local function Name(k) return UADD.Hash(k) end           -- a key can be the addon's English: only its hash is told

-- What the table answers for the printed keys (how: true) or the others, as the addon reads it.
local function Snap(printed)
    local ns, L, out = Ns(), M.table(), {}
    for k in pairs(L) do
        if type(k) == "string" then
            local how = ns.chatKeys[M.hash and UADD.Hash(k) or k]
            if (how == true) == printed and type(L[k]) == "string" then out[k] = L[k] end
        end
    end
    if printed and not M.hash then
        for k, how in pairs(ns.chatKeys) do if how == true then out[k] = L[k] end end
    end
    return out
end
local function Count(t) local n = 0 for _, v in pairs(t) do if Cyr(v) then n = n + 1 end end return n end
local function Diff(bad, got, want, what)
    local n, first = 0, nil
    for k, v in pairs(want) do if got[k] ~= v then n, first = n + 1, first or k end end
    if n > 0 then bad[#bad + 1] = ("%s: %d differ, first %s (%s)"):format(what, n, Name(first), Cyr(got[first]) and "ours" or "English") end
end

-- 1 a module's table through every turn. M.min: at least so many printed keys are ours.
function M.tableTurns()
    local bad = {}
    local uk, rest = Snap(true), Snap(false)
    M.count = Count(uk)
    Bad(bad, M.count >= M.min, "the client's chat: only " .. M.count .. " printed keys are ours")
    Uadd(M.key .. " off")
    local en, restEn = Snap(true), Snap(false)
    Bad(bad, Count(en) == 0, "off: ours left")
    Uadd(M.key .. " on")
    Diff(bad, Snap(true), uk, "on again")

    Face(LATIN)
    Diff(bad, Snap(true), en, "a Latin chat")
    Diff(bad, Snap(false), rest, "a Latin chat, a key it does not print")
    Hold(true)
    Diff(bad, Snap(true), en, "a Latin chat, held")
    Hold(false)
    Diff(bad, Snap(true), en, "a Latin chat, let go")
    Diff(bad, Snap(false), rest, "a Latin chat, let go, a key it does not print")
    Uadd(M.key .. " off")
    Diff(bad, Snap(true), en, "a Latin chat, off")
    Diff(bad, Snap(false), restEn, "a Latin chat, off, a key it does not print")
    Uadd(M.key .. " on")
    Diff(bad, Snap(true), en, "a Latin chat, on")

    H.combat = true
    Face(CLIENT)
    Diff(bad, Snap(true), uk, "the client's font again, in a fight")
    Face(LATIN)
    Diff(bad, Snap(true), en, "a Latin chat, in a fight")
    H.combat = false
    Hold(true)
    Face(CLIENT)
    Diff(bad, Snap(true), en, "the font back while held")
    Hold(false)
    Diff(bad, Snap(true), uk, "the font back, let go")

    -- off while Latin, the font back, on: ours; a value the addon wrote itself stays
    Face(LATIN)
    Uadd(M.key .. " off")
    Face(CLIENT)
    Diff(bad, Snap(true), en, "off, the font back")
    Uadd(M.key .. " on")
    Diff(bad, Snap(true), uk, "on, the font back")
    if M.min > 1 then
        Face(LATIN)
        local L, mine = M.table(), nil
        for k, v in pairs(uk) do if Cyr(v) and rawget(L, k) ~= nil then mine = k break end end
        if mine then
            L[mine] = "Wobbly gizmo"
            Face(CLIENT)
            Bad(bad, L[mine] == "Wobbly gizmo", "a value the addon wrote was overwritten")
            L[mine] = uk[mine]
        else
            Bad(bad, false, "no key to write")
        end
    end
    Face(CLIENT)
    return bad
end

-- 2 an addon that prints to another window than the main one: its font counts for it (o.all), for nobody else
function M.otherWindow()
    local bad, uk = {}, Snap(true)
    Face(LATIN, ChatFrame2)
    Bad(bad, (Count(Snap(true)) == 0) == (M.all == true), "a Latin second window: " .. Count(Snap(true)) .. " ours")
    Face(CLIENT, ChatFrame2)
    Diff(bad, Snap(true), uk, "the second window's font back")
    return bad
end

-- 2b a word of ours that comes from the table's metatable, and a module's function that throws (made-up module)
function M.made()
    local bad, uk = {}, "Хитка штучка"
    local L = setmetatable({}, { __index = function(_, k) return k == "gizmo" and M.on and uk or k end })
    local ns = { chatKeys = { gizmo = true }, In = function() M.on = true return "in", 2 end,
        Out = function(e) M.on = false if e then error(e, 0) end end }
    UADD.ChatTable(ns, { table = function() return L end, through = true, wrap = { { ns, "In", "Out" } } })
    local a, b = ns.In()
    Bad(bad, a == "in" and b == 2, "what the module's function returns is lost")
    Bad(bad, L.gizmo == uk, "the client's chat: not ours")
    Face(LATIN)
    Bad(bad, L.gizmo == "gizmo", "a Latin chat: not English")
    Face(CLIENT)
    Bad(bad, L.gizmo == uk, "the font back: not ours")
    local ok, e = pcall(ns.Out, "wobbly")
    Bad(bad, not ok and e == "wobbly", "the module's own error is lost")
    Bad(bad, L.gizmo == "gizmo" and not ns.ChatTable.Any(), "off: ours left")
    return bad
end

M.t = { LATIN = LATIN, CLIENT = CLIENT, Cyr = Cyr, Wait = Wait, Face = Face, Said = Said, Snap = Snap, Count = Count, Diff = Diff,
    Ns = Ns, Uadd = Uadd }                               -- for flow_chat_table_more.lua, _tomtom.lua

-- ── Real calls ────────────────────────────────────────────────────────────────────────────────

-- 3 a function gate: M.say(i) returns the text it prints i-th; asked at each call, with no wait
function M.gate()
    local bad, uk = {}, {}
    for i = 1, M.says do
        uk[i] = M.say(i)
        Bad(bad, Cyr(uk[i]), i .. ", the client's chat: not ours")
    end
    UADD.GLYPH_HAVE[LATIN:lower()] = { full = true, lack = {}, 32, 126 }
    DEFAULT_CHAT_FRAME:SetFont(LATIN, 14, "")
    for i = 1, M.says do
        local t = M.say(i)
        Bad(bad, type(t) == "string" and t:find("%a") and not Cyr(t), i .. ", a Latin chat: not English")
    end
    if M.other then Bad(bad, Cyr(M.other()), "a Latin chat: a text it does not print is English too") end
    DEFAULT_CHAT_FRAME:SetFont(CLIENT, 14, "")
    for i = 1, M.says do Bad(bad, M.say(i) == uk[i], i .. ", the font back: not ours") end
    return bad
end

function M.setEui(list)
    M.says = #list
    M.say = function(i) return EllesmereUI.L(list[i]) end
end
function M.setDj()
    local cmds = { "lang" }
    M.says = #cmds
    M.say = function(i) return (Said(SlashCmdList.FOREVERDUNGEONJOURNAL, cmds[i]):gsub("Українська", "")) end
    local ns, other = H.ns.UADD_DungeonJournal, nil
    for k, v in pairs(ns.uiStrings) do
        if not ns.chatKeys[k] and Cyr(v) and not v:find("%%") and ForeverDungeonJournal_NS.L(k) == v
            and (not other or k < other) then other = k end
    end
    M.other = function() return ForeverDungeonJournal_NS.L(other) end
end
function M.setWuber(texts)
    M.says = #texts
    M.say = function(i) return Said(Wuber.Print or H.ns.UADD_Wuber.W.Print, texts[i]) end
end

-- 4 TellMeWhen: a group's name inside a printed line; its windows keep ours
function M.tmwPrint()
    local bad, L = {}, M.table()
    local group, icon = L.fGROUP:format("Гізмо"), L.GROUPICON:format("Гізмо", 3)
    local TMW = TMW
    local function Print() return Said(function() TMW:Print(L.ERROR_ANCHORSELF:format(group)) end) end
    local function Print2() return Said(function() TMW:Print(icon) end) end
    Bad(bad, Cyr((Print():gsub("Гізмо", ""))), "the client's chat: not ours")
    Face(LATIN)
    local a, b = Print(), Print2()
    Bad(bad, a:find("Гізмо", 1, true) and not Cyr((a:gsub("Гізмо", ""))), "a Latin chat, a group's name in a line: " .. a)
    Bad(bad, b:find("Гізмо", 1, true) and not Cyr((b:gsub("Гізмо", ""))), "a Latin chat, a group and icon: " .. b)
    Bad(bad, Cyr((L.fGROUP:gsub("Гізмо", ""))), "the word its windows use is English")
    local mine = TMW.Print
    Uadd("tmw off")
    Bad(bad, TMW.Print ~= mine, "off: TellMeWhen's own Print is not back")
    Uadd("tmw on")
    Face(CLIENT)
    Bad(bad, Cyr((Print():gsub("Гізмо", ""))), "the font back: not ours")
    return bad
end
