-- More steps for flow_chat_table.py (run after flow_chat_table.lua, before the game starts): WHEN the words turn after a
-- chat window's font changed, lines built before the change (TellMeWhen's queue), RareScanner's own logger, U.ChatCall.
-- Each M.<step>() returns a list of what went wrong (empty: passed).
local H = HARNESS
local M = H.btn
local T, Bad = M.t, M.h.Bad
local LATIN, CLIENT, Cyr, Wait, Face, Said, Snap, Count, Diff = T.LATIN, T.CLIENT, T.Cyr, T.Wait, T.Face, T.Said, T.Snap, T.Count, T.Diff

local function Known() UADD.GLYPH_HAVE[LATIN:lower()] = { full = true, lack = {}, 32, 126 } end
local function Latin() return Count(Snap(true)) == 0 end
local function Object(name, file)
    local o = _G[name] or CreateFont(name)
    o:SetFont(file, 14, "")
    return o
end
local function Window(name)
    local f = CreateFrame("ScrollingMessageFrame", name, UIParent)
    f:SetFontObject(ChatFontNormal)
    return f
end

-- 1 A window gets a font: in the same call, no wait. A font changed on the OBJECT it follows, in a client that runs no hook on
-- it (with one: M.followed): the net, a quarter of a second.
-- First in its game: a font set by hand on a window stays over any object after it (lesson 44).
function M.atOnce()
    local bad, uk = {}, Snap(true)
    local main, lines, calls = DEFAULT_CHAT_FRAME, #H.chat, 0
    Known()
    for _, m in ipairs({ "SetFont", "SetFontObject", "AddMessage", "SetText" }) do
        if type(main[m]) == "function" then hooksecurefunc(main, m, function() calls = calls + 1 end) end
    end
    main:SetFontObject(Object("FlowChatLatin", LATIN))
    Bad(bad, Latin(), "SetFontObject: a line printed right after it is ours")
    main:SetFontObject(ChatFontNormal)
    Diff(bad, Snap(true), uk, "SetFontObject back, no wait")

    T.Dead(ChatFontNormal)
    ChatFontNormal:SetFont(LATIN, 14, "")
    Wait()
    Bad(bad, Latin(), "the object's font changed: not seen in 0.6 s")
    ChatFontNormal:SetFont(CLIENT, 14, "")
    Wait()
    Diff(bad, Snap(true), uk, "the object's font back")

    Bad(bad, calls == 2 and #H.chat == lines, "something wrote to the chat window: " .. calls .. " calls, 2 are this step's")

    -- another window becomes the main one later
    local other = Window("FlowChatOther")
    DEFAULT_CHAT_FRAME = other
    Wait()
    other:SetFont(LATIN, 14, "")
    Bad(bad, Latin(), "a new main window, SetFont: a line printed right after it is ours")
    DEFAULT_CHAT_FRAME = main
    Wait()
    Diff(bad, Snap(true), uk, "the first window again")
    main:SetFont(LATIN, 14, "")
    Bad(bad, Latin(), "SetFont: a line printed right after it is ours")
    main:SetFont(CLIENT, 14, "")
    Diff(bad, Snap(true), uk, "SetFont back, no wait")
    return bad
end

-- 2 A chat window made later, for an addon that prints to any of them (o.all).
function M.lateWindow()
    local bad, uk, was = {}, Snap(true), ChatFrame7
    Known()
    ChatFrame7 = nil
    ChatFrame7 = Window("ChatFrame7")
    H.fire("UPDATE_CHAT_WINDOWS")
    ChatFrame7:SetFont(LATIN, 14, "")
    Bad(bad, Latin(), "a window made later, SetFont: a line printed right after it is ours")
    ChatFrame7:SetFont(CLIENT, 14, "")
    Diff(bad, Snap(true), uk, "its font back, no wait")
    ChatFrame7 = was
    Wait()
    return bad
end

-- 3 Made-up module: what runs at a turn sets the window's font again. One look at a time, no loop.
function M.reentry()
    local bad, turns, live = {}, 0, true
    local L, ns = { gizmo = "Gizmo" }, { chatKeys = { gizmo = true } }
    function ns.In() L.gizmo = "Хитка штучка" end
    function ns.Out() L.gizmo = "Gizmo" end
    local file = LATIN                                   -- its first turn sets the other one
    UADD.ChatTable(ns, { table = function() return L end, wrap = { { ns, "In", "Out" } }, changed = function()
        turns = turns + 1
        if not live or turns > 20 then return end
        file = file == LATIN and CLIENT or LATIN
        DEFAULT_CHAT_FRAME:SetFont(file, 14, "")
    end })
    ns.In()
    Known()
    DEFAULT_CHAT_FRAME:SetFont(LATIN, 14, "")
    Bad(bad, turns == 1, "one font change made " .. turns .. " turns")
    live = false
    Face(CLIENT)
    Bad(bad, L.gizmo == "Хитка штучка", "not ours again")
    ns.Out()
    return bad
end

-- 3b A made-up module whose table fails at every look: no error reaches the caller or the game, the others still turn.
function M.fails()
    local bad, L = {}, { gizmo = "Gizmo" }
    local broken, ns = { chatKeys = {} }, { chatKeys = { gizmo = true } }
    function ns.In() L.gizmo = "Хитка штучка" end
    function ns.Out() L.gizmo = "Gizmo" end
    UADD.ChatTable(broken, { table = function() return {} end, wrap = {} })
    UADD.ChatTable(ns, { table = function() return L end, wrap = { { ns, "In", "Out" } } })
    ns.In()
    local any, tell, told = broken.ChatTable.Any, UADD.ReportError, 0
    broken.ChatTable.Any = function() error("wobbly", 0) end
    UADD.ReportError = function() told = told + 1 end
    Known()
    local ok = pcall(DEFAULT_CHAT_FRAME.SetFont, DEFAULT_CHAT_FRAME, LATIN, 14, "")
    local n = #H.errors
    Wait()
    Bad(bad, ok, "its error reached the addon that set the font")
    Bad(bad, L.gizmo == "Gizmo", "another module's words did not turn")
    Bad(bad, #H.errors == n, "its error reached the game")
    broken.ChatTable.Any, UADD.ReportError = any, tell
    Face(CLIENT)
    ns.Out()
    return bad
end

-- 4 U.ChatCall: stopped twice (off by hand, then off again), started: on again. Under another's wrap: once.
function M.twice()
    local bad, said = {}, nil
    local t = { Say = function(s) said = s end }
    local P = UADD.ChatCall(function() return t end, "Say", function(orig, s) return orig("en:" .. s) end)
    local own = t.Say
    Face(LATIN)
    P.Start()
    t.Say("a")
    Bad(bad, said == "en:a", "on: not turned")
    P.Stop()
    Bad(bad, t.Say == own, "off: the addon's own function is not back")
    P.Stop()
    P.Start()
    t.Say("b")
    Bad(bad, said == "en:b", "stopped twice, then on: not turned")
    local ours = t.Say
    t.Say = function(s) return ours(s) end
    P.Stop()
    P.Stop()
    t.Say("c")
    Bad(bad, said == "c", "off under another addon's wrap: turned")
    P.Start()
    t.Say("d")
    Bad(bad, said == "en:d", "on again under another addon's wrap: not turned once: " .. tostring(said))
    Face(CLIENT)
    return bad
end

-- 5 An addon sets one font on every font object (EllesmereUI, ElvUI): U.ChatTableTick from Swept (FontObject.lua), so the
-- words turn in that frame, whichever object is set first, also where no hook runs on the chat's object. Every text is in a Latin font here on purpose: no box check.
function M.swept()
    local bad, uk = {}, Snap(true)
    H.boxQuiet = true
    Known()
    UADD.KeepFont(CreateFont("UADD_FlowSwept"), UADD.CyrFontPath(), 14, "")   -- a sweep is seen by an object of ours it hits
    local function Sweep(chatFirst)
        if chatFirst then ChatFontNormal:SetFont(LATIN, 14, "") end
        for _, name in ipairs(GetFonts()) do
            local o = _G[name]
            if o ~= ChatFontNormal then
                local _, size, flags = o:GetFont()
                o:SetFont(LATIN, size or 12, flags or "")
            end
        end
        if not chatFirst then ChatFontNormal:SetFont(LATIN, 14, "") end
    end
    Wait()
    T.Dead(ChatFontNormal)
    Sweep(true)
    Bad(bad, Latin(), "the chat's object first: a line printed right after the sweep is ours")
    ChatFontNormal:SetFont(CLIENT, 14, "")
    H.pump(60, function() return false end, 0.05)        -- calm again: the next one is a new sweep
    Diff(bad, Snap(true), uk, "the font back")
    Sweep(false)
    H.pump(1, function() return false end, 0.001)
    Bad(bad, Latin(), "the chat's object last: a line printed in the next frame is ours")
    ChatFontNormal:SetFont(CLIENT, 14, "")
    Wait()
    return bad
end

-- ── Real code of the addons, read from the pinned ones by the flow ─────────────────────────────

-- 6 TellMeWhen: the warnings of its setup are kept and printed later (its own Warn and DoInitialWarn, M.warnCode). Made
-- while the chat draws ours, printed when it does not: whole in English, the names in them as they were.
function M.tmwQueue()
    local bad, L, S = {}, M.table(), T.Ns().Swap
    local env = setmetatable({ TMW = TMW, tinsert = table.insert }, { __index = _G })
    TMW.NULLFUNC, TMW.Warned = function() end, nil
    function TMW.tContains(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end
    setfenv(assert(loadstring(M.warnCode, "@Interface/AddOns/TellMeWhen/Components/Core/Utils.lua")), env)()

    local icon = L.GROUPICON:format("Гізмо", 3)
    local iconEn = S.English("GROUPICON"):format("Гізмо", 3)
    local function Glued(get, name) return get("VALIDITY_META_DESC"):format(2) .. " " .. name .. "  (" .. name .. ")  " .. get("VALIDITY_ISINVALID") end
    local function Uk(k) return L[k] end
    local list = {
        { L.ERROR_INVALID_SPELLID2:format(12345), S.English("ERROR_INVALID_SPELLID2"):format(12345) },
        { L.META_STACKED_TAKEN:format(icon, icon, icon), S.English("META_STACKED_TAKEN"):format(iconEn, iconEn, iconEn) },
        { Glued(Uk, icon), Glued(S.English, iconEn) },
        { "Моя рамка 5", "Моя рамка 5" },                -- what is not TellMeWhen's word stays
    }
    for i = 1, 3 do Bad(bad, Cyr((list[i][1]:gsub("Гізмо", ""))), "line " .. i .. " is not ours to begin with") end
    for i = 1, #list do TMW:Warn(list[i][1]) end
    Face(LATIN)
    local n = #H.chat
    TMW:DoInitialWarn()
    for i = 1, #list do
        local got = tostring(H.chat[n + i])
        Bad(bad, got:sub(-#list[i][2]) == list[i][2], "line " .. i .. ", printed late in a Latin chat: " .. got)
    end
    Face(CLIENT)
    local said = Said(TMW.Print, TMW, list[1][1])
    Bad(bad, said:find(list[1][1], 1, true), "the client's chat: a line is not as it was")
    return bad
end

-- 6b RareScanner's module tells its own picks (UADD/ChatTable.lua o.known), read only at a turn: a value the addon wrote in
-- the client's chat, before any turn, is not taken for ours; off, nothing of ours is there.
function M.known()
    local bad, uk, L, mine, own = {}, Snap(true), M.table(), nil, "Хитка штучка"
    for k, v in pairs(uk) do if Cyr(v) and rawget(L, k) ~= nil then mine = k break end end
    L[mine] = own
    Face(LATIN)
    Bad(bad, L[mine] == own, "a Latin chat: the value the addon wrote was overwritten")
    Bad(bad, Count(Snap(true)) == 1, "a Latin chat: " .. Count(Snap(true)) .. " printed keys in Ukrainian, not its one")
    Face(CLIENT)
    Bad(bad, L[mine] == own, "the font back: the value the addon wrote was overwritten")
    L[mine] = uk[mine]
    Diff(bad, Snap(true), uk, "the font back")
    SlashCmdList.UADD(M.key .. " off")
    Bad(bad, not H.ns.UADD_RareScanner.ChatTable.Any(), "off: a look at the fonts at every tick")
    SlashCmdList.UADD(M.key .. " on")
    Wait()
    return bad
end

-- 7 RareScanner: every key that stands in a call of its own logger (M.logKeys, found by a plain search), printed by that
-- logger (M.logCode) to the main window and to a window of its own.
function M.rsLogger()
    local bad, L, lib = {}, M.table(), nil
    local private = { NewLib = function() lib = {} return lib end, ImportLib = function() return {} end, db = { display = {} } }
    local env = setmetatable({ LibStub = function() return {} end }, { __index = _G })
    setfenv(assert(loadstring(M.logCode, "@Interface/AddOns/RareScanner/Core/Libs/RSLogger.lua")), env)("RareScanner", private)
    local function Ours()
        local n, first = 0, nil
        for i = 1, #M.logKeys do
            local k = M.logKeys[i]
            if Cyr(Said(lib.PrintMessage, lib, L[k])) then n, first = n + 1, first or k end
        end
        return n, tostring(first)
    end
    local uk = Ours()
    Bad(bad, uk >= 40, "the client's chat: only " .. uk .. " lines are ours")
    Face(LATIN)
    local n, first = Ours()
    Bad(bad, n == 0, "a Latin chat: " .. n .. " lines are ours, first " .. first)
    Face(CLIENT)
    lib.RARESCANNER_CHAT_FRAME = ChatFrame3
    Face(LATIN, ChatFrame3)
    n, first = Ours()
    Bad(bad, n == 0, "its own window, Latin: " .. n .. " lines are ours, first " .. first)
    Face(CLIENT, ChatFrame3)
    Bad(bad, Ours() == uk, "the font back: not ours")
    return bad
end
