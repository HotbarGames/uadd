-- Steps for flow_chat_table.py (run after flow_chat_table_more.lua, before the game starts). M.followed: the font is changed
-- only on the font OBJECT a chat window follows, or on an object above it, outside a sweep. Nothing is called on the window,
-- and the words must turn in that same call (UADD/ChatTable.lua Chain). After it: the picked window, a value the addon
-- wrote itself, LiteMount's compiled rules.
local H = HARNESS
local M = H.btn
local T, Bad = M.t, M.h.Bad
local LATIN, CLIENT, Wait, Snap, Count, Diff = T.LATIN, T.CLIENT, T.Wait, T.Snap, T.Count, T.Diff
local W = H.Widget
local SETTERS = { "SetFont", "SetFontObject", "CopyFontObject" }

-- A client that runs no hook on this object: its own (hooked) setters go, the plain ones answer. For the steps of the net.
function T.Dead(o) for _, m in ipairs(SETTERS) do rawset(o, m, nil) end end

-- In the client an object with no font of its own follows its parent live (client_facts.py, the render oracle's probe);
-- the harness passes a font on to texts only. So `up` hands its font to `kids` itself, before any hook of ours runs.
local function Parent(name, kids)
    local up = CreateFont(name)
    W.SetFont(up, CLIENT, 14, "")
    rawset(up, "SetFont", function(self, ...)
        W.SetFont(self, ...)
        for _, k in ipairs(kids) do W.SetFont(k, ...) end
    end)
    return up
end

function M.followed()
    local bad, uk, main = {}, Snap(true), DEFAULT_CHAT_FRAME
    UADD.GLYPH_HAVE[LATIN:lower()] = { full = true, lack = {}, 32, 126 }
    Bad(bad, main:GetFontObject() == ChatFontNormal, "the setup: the chat is not on ChatFontNormal")
    local calls = 0
    local function Watch(o) for _, m in ipairs(SETTERS) do hooksecurefunc(o, m, function() calls = calls + 1 end) end end
    -- One setter of this step's; right after it, no wait: English in a Latin font, ours else. No call of UADD's on an object.
    local function Set(what, latin, o, m, ...)
        calls = 0
        o[m](o, ...)
        if latin then Bad(bad, Count(Snap(true)) == 0, what .. ": a line printed right after it is ours")
        else Diff(bad, Snap(true), uk, what .. ", the font back, no wait") end
        Bad(bad, calls <= 1, what .. ": " .. calls .. " calls on the font objects, 1 is this step's")
    end
    local function Both(what, o)
        Set(what, true, o, "SetFont", LATIN, 14, "")
        Set(what, false, o, "SetFont", CLIENT, 14, "")
    end

    Watch(ChatFontNormal)
    Both("the game's object", ChatFontNormal)

    -- an object given to the window later, with two above it; then its parent is another one
    local own, latin = CreateFont("FlowChatOwn"), CreateFont("FlowChatLatinOnly")
    W.SetFont(own, CLIENT, 14, "")
    W.SetFont(latin, LATIN, 14, "")
    local up = Parent("FlowChatUp", { own })
    local top = Parent("FlowChatTop", { up, own })
    local other = Parent("FlowChatUpOther", { own })
    up:SetFontObject(top)
    own:SetFontObject(up)
    for _, o in ipairs({ own, up, top, other }) do Watch(o) end
    main:SetFontObject(own)
    Both("its parent's parent", top)                     -- the farthest first: a call on a nearer one looks up again
    Both("its parent", up)
    Both("the window's new object", own)
    Set("its new parent", false, own, "SetFontObject", other)
    Both("its new parent", other)

    -- copied: by CopyFontObject's own hook (the harness's runs SetFontObject inside, the client's may not)
    rawset(own, "SetFontObject", nil)
    Set("copied", true, own, "CopyFontObject", latin)
    Set("copied", false, own, "SetFont", CLIENT, 14, "")

    -- another object on the window with no hook run: the next look finds it
    local late = CreateFont("FlowChatLate")
    W.SetFont(late, CLIENT, 14, "")
    Watch(late)
    W.SetFontObject(main, late)
    calls = 0
    Wait()
    Bad(bad, calls == 0, "a look wrote to a font object")
    Both("an object only the poll saw", late)

    main:SetFontObject(ChatFontNormal)
    Diff(bad, Snap(true), uk, "the client's object again")
    return bad
end

-- An addon that prints to the picked window (o.all): a whisper's own window is none of the ten.
function M.picked()
    local bad, uk, was = {}, Snap(true), SELECTED_CHAT_FRAME
    ChatFrame11 = CreateFrame("ScrollingMessageFrame", "ChatFrame11", UIParent)
    ChatFrame11:SetFontObject(ChatFontNormal)
    SELECTED_CHAT_FRAME = ChatFrame11
    T.Face(LATIN, ChatFrame11)
    Bad(bad, Count(Snap(true)) == 0, "the picked window is Latin: " .. Count(Snap(true)) .. " ours")
    SELECTED_CHAT_FRAME = was
    Wait()
    Diff(bad, Snap(true), uk, "another window picked")
    return bad
end

-- A made-up module that, like some of ours, puts a word in or out only over its own: what the addon wrote itself in a
-- Latin chat stays through off, on and the hold key (the same two calls).
function M.kept()
    local bad, EN, UK, OWN = {}, "Gizmo", "Хитка штучка", "Wobbly gizmo"
    local L, ns = { gizmo = EN }, { chatKeys = { gizmo = true } }
    function ns.In() if L.gizmo == EN then L.gizmo = UK end end
    function ns.Out() if L.gizmo == UK then L.gizmo = EN end end
    UADD.ChatTable(ns, { table = function() return L end, wrap = { { ns, "In", "Out" } } })
    ns.In()
    T.Face(LATIN)
    Bad(bad, L.gizmo == EN, "a Latin chat: not English")
    ns.Out() ns.In()
    Bad(bad, L.gizmo == EN, "a Latin chat, off and on: not English")
    L.gizmo = OWN
    ns.Out()
    Bad(bad, L.gizmo == OWN, "off: the addon's own value is " .. L.gizmo)
    ns.In()
    Bad(bad, L.gizmo == OWN, "on: the addon's own value is " .. L.gizmo)
    T.Face(CLIENT)
    Bad(bad, L.gizmo == OWN, "the font back: the addon's own value is " .. L.gizmo)
    ns.Out()
    return bad
end

-- LiteMount keeps its compiled rules, an error line in each: they go at a turn, so the next line is in the chat's language.
function M.rules()
    local bad, O = {}, (T.Ns().Locale.Target()).Options
    for _, file in ipairs({ LATIN, CLIENT }) do
        O.cachedRuleSets = { user1 = {}, button2 = {} }
        T.Face(file)
        Bad(bad, next(O.cachedRuleSets) == nil, "the rules compiled before the font changed are kept")
    end
    O.cachedRuleSets = { user1 = {} }
    Wait()
    Bad(bad, O.cachedRuleSets.user1, "no turn: the rules went")
    return bad
end
