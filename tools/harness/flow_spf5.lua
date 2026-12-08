-- Step 20 of flow_spf.py: Shortest Path Forever's own UI/Broker.lua (its LibDataBroker launcher), read from the pinned
-- or installed addon at run time (flow_spf5.py hands it over as HARNESS.spf.broker) and run as the client runs it: a
-- chunk of AddOns/ShortestPathForever, its (addonName, ns) varargs, the game's tooltip helpers in a chunk of
-- Interface/ (as SharedTooltipTemplates.lua has them), a display addon (OneForAll's info bar, EllesmereUI's data bar)
-- that calls the launcher's OnTooltipShow on GameTooltip. Its L words get made-up Ukrainian here (never data); the
-- journey line is "Journey to <zone>" with a stand-in zone of the routes (lessons 9, 20). The module has no code of
-- its own for this file: Chat.lua's U.TipLines on GameTooltip (the stack says its file wrote the line) reaches it.
-- Runs after flow_spf.lua (HARNESS.spf.h) and before the game starts: GameTooltip gets the client's SetText (line 1,
-- the others cleared) before UADD hooks it. SPF is GPL-3.0-or-later: its English may be here.
local H = HARNESS
local M, R = H.spf, H.spf.R
local h = M.h

do
    local tip = GameTooltip
    local clear, add = tip.ClearLines, tip.AddLine
    rawset(tip, "SetText", function(self, t) clear(self) add(self, t) end)
end

local GAME = [[
GameTooltip_SetTitle = function(tooltip, text) tooltip:SetText(text) end
GameTooltip_AddColoredLine = function(tooltip, text, color, wrap) tooltip:AddLine(text, 1, 1, 1, wrap) end
GameTooltip_AddNormalLine = function(tooltip, text, wrap) GameTooltip_AddColoredLine(tooltip, text, nil, wrap) end
GameTooltip_AddInstructionLine = function(tooltip, text, wrap) GameTooltip_AddColoredLine(tooltip, text, nil, wrap) end
]]
local SHOW = [[
local obj = ...
GameTooltip:SetOwner(UIParent)
obj.OnTooltipShow(GameTooltip)
GameTooltip:Show()
]]
local OTHER = [[
local title, line = ...
GameTooltip:SetOwner(UIParent)
GameTooltip_SetTitle(GameTooltip, title)
GameTooltip_AddInstructionLine(GameTooltip, line)
GameTooltip:Show()
]]
local GLOBALS = { "GameTooltip_SetTitle", "GameTooltip_AddColoredLine", "GameTooltip_AddNormalLine",
    "GameTooltip_AddInstructionLine", "LibStub" }
local ZONE_EN, ZONE_UK, JOURNEY = "Wobble Vale", "Хитка Долина", "Journey to Wobble Vale"

local function Chunk(code, name)
    local f, err = loadstring(code, "@" .. name)
    if not f then H.report("compile " .. name, err) return function() end end
    return f
end

local function Lines()
    local out = {}
    for i = 1, 8 do local t = _G["GameTooltipTextLeft" .. i]:GetText() if t then out[#out + 1] = t end end
    return out
end

R[20] = function()
    local out, Res = {}, h.Res
    local code = M.broker
    if type(code) ~= "string" then
        Res(out, "its broker tooltip (UI/Broker.lua)", nil, "SKIP: the addon's UI/Broker.lua is not there (pin or game)")
        return out
    end
    local ns, W, U = h.ns, h.ns.Words, UADD
    local ua, saved = U.UALL, {}
    for _, g in ipairs(GLOBALS) do saved[g] = rawget(_G, g) end
    local oldZ, oldA = ua.Zone, ua.IsAvailable
    local errs, boxes = #H.errors, h.Boxes()
    -- its L words: made-up Ukrainian by the hash of each (as the data is keyed), the old entries kept to put back
    local L, UK, old, n = setmetatable({}, { __index = function(_, k) return k end }), {}, {}, 0
    for en in code:gmatch('L%["(.-)"%]') do
        if not UK[en] then
            n = n + 1
            local k = "Code." .. U.Hash(en)
            old[k], UK[en] = { ns.SPF[k], ns.SORT[k] }, "Рядок лаунчера " .. n
            ns.SPF[k], ns.SORT[k] = UK[en], nil
        end
    end
    UK[JOURNEY] = "Подорож до: " .. ZONE_UK
    ua.IsAvailable = function() return true end
    ua.Zone = function(en, ...) if en == ZONE_EN then return ZONE_UK end return oldZ and oldZ(en, ...) or nil end
    U.NameForget() W.Forget()
    -- the addon's namespace as Broker.lua reads it, and a LibDataBroker that keeps the launcher
    local obj, opened, printed = nil, 0, nil
    local sns = {
        L = L, Icon = "Interface\\Icons\\INV_Misc_Map_01", JourneyInfo = function() return JOURNEY end,
        RestedXPResumable = function() return true end, ResumeRestedXP = function() return false end,
        OpenSettings = function() opened = opened + 1 end, Print = function(m) printed = h.S.Say(m) or true end,
        AfterEvents = function(fn) fn() end,
    }
    local ldb = { NewDataObject = function(_, _, o) obj = o return o end }
    LibStub = function(name) if name == "LibDataBroker-1.1" then return ldb end end
    Chunk(GAME, "Interface/SharedXML/SharedTooltipTemplates.lua")()
    local load = Chunk(code, "AddOns/ShortestPathForever/UI/Broker.lua")
    local ok = H.call("load ShortestPathForever/UI/Broker.lua", load, "ShortestPathForever", sns)
    Res(out, "its UI/Broker.lua runs and makes its launcher", ok and type(obj) == "table" and obj.type == "launcher",
        tostring(ok) .. " " .. tostring(obj and obj.type))
    if type(obj) ~= "table" then return out end
    local show = Chunk(SHOW, "AddOns/HarnessBrokerDisplay/Display.lua")
    local function Hover()
        H.call("broker tooltip", show, obj)
        M.wait(0.1)                               -- boxes.lua looks at the shown lines on a step
        local l = Lines()
        GameTooltip:Hide()
        return l
    end
    local en = (function() h.Uadd("off") local l = Hover() h.Uadd("on") return l end)()
    local exp = {}
    for i, t in ipairs(en) do exp[i] = UK[t] or "?" end
    Res(out, "off: its tooltip is the addon's English (title, journey, both click lines)",
        #en == 4 and en[2] == JOURNEY and UK[en[1]] and UK[en[3]] and UK[en[4]], table.concat(en, " | "))
    local ours = Hover()
    H.call("broker tooltip", show, obj)
    local fonts = h.Cyr(GameTooltipTextLeft1, GameTooltipTextLeft2, GameTooltipTextLeft3, GameTooltipTextLeft4)
    GameTooltip:Hide()
    Res(out, "on: each line of its tooltip is ours, whole, in our Cyrillic font",
        table.concat(ours, "|") == table.concat(exp, "|") and fonts, table.concat(ours, " | "))
    M.key(true)
    local held = Hover()
    M.key(false)
    Res(out, "the original-text key held: its English, whole", table.concat(held, "|") == table.concat(en, "|"),
        table.concat(held, " | "))
    Chunk(OTHER, "AddOns/HarnessBrokerDisplay/Other.lua")(en[1], en[3])
    local other = Lines()
    GameTooltip:Hide()
    Res(out, "the same lines from another addon stay English", other[1] == en[1] and other[2] == en[3],
        table.concat(other, " | "))
    H.call("broker click", obj.OnClick, nil, "LeftButton")
    H.keys.SHIFT = true                         -- Shift-click with no step to follow: its print
    H.call("broker shift-click", obj.OnClick, nil, "LeftButton")
    H.keys.SHIFT = false
    local said = H.chat[#H.chat] or ""
    local rest = said:sub(#h.S.PREFIX + 1)
    Res(out, "a click opens its settings; Shift-click prints a whole line (ours or its English)",
        opened == 1 and printed and said:sub(1, #h.S.PREFIX) == h.S.PREFIX and (h.Whole(rest) or not rest:find("[\208\209]")),
        said)
    Res(out, "no error and no box on the way", #H.errors == errs and h.Boxes() == boxes,
        (#H.errors - errs) .. " errors, " .. (h.Boxes() - boxes) .. " boxes")
    for k, v in pairs(old) do ns.SPF[k], ns.SORT[k] = v[1], v[2] end
    for _, g in ipairs(GLOBALS) do rawset(_G, g, saved[g]) end
    ua.Zone, ua.IsAvailable = oldZ, oldA
    U.NameForget() W.Forget()
    return out
end
