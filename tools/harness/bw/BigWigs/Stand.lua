-- Harness stand-in for BigWigs (not the addon): the loader part. Made-up English; only a few short real names (the
-- brand, the prefix of its prints, global frame names).
--   BigWigsLoader   RegisterMessage stores the handler's NAME and SendMessage looks it up at call time (k[v]), as the
--                   Loader does; sysprint uses a `print` it captured at load (UADD's print hook never sees it)
--   Popup           a nameless frame: message (GameFontGreenLarge), one button with a label
--   LDB tooltip     lines added to GameTooltip
-- S.T the made-up texts by role (the flow reads them). The core, plugins and options window are in the next folders
-- (BigWigs_Core, BigWigs_Plugins, BigWigs_Options); they load on demand, after login, as in the game.
local S = {}
BigWigsStandIn = S
S.SYS = "|TInterface\\AddOns\\BigWigs\\Media\\Icons\\minimap_raid:0:0|t|cFF33FF99BigWigs|r: "
S.CORE_PRE, S.CORE_POST = S.SYS .. "|cffffff00", "|r"
S.T = {
    msg = "Plonk soon: %s", plain = "Wibble splat", emph = "Dodge the wibble", bar = "Plonk: %s",
    pullBar = "Pull plonk", pullIn = "Plonk in %d sec", pullStopped = "Plonk stopped by %s",
    breakBar = "Wibble time", breakIn = "Wibble ends in %d |4minute:minutes;!", breakOver = "Wibble over",
    info = "Wobbly info", infoKey = "Gizmo count", popup = "Wibble addon is missing: %s", ok = "Okay plonk",
    tipTitle = "Active plonkers", tipHint = "Click to plonk a gizmo", say = "Gizmo plonked", late = "Wobbly late gizmo",
    missing = "Wibble nothing here", note = "my own note", sayOut = "Plonk on %s",
}
S.SPELLS = { "Quixbolt", "Wobblefire" }          -- the spells the route knows; S.NOSPELL it does not
S.NOSPELL = "Zorpnova"
S.BOSS, S.NOBOSS = "Quixrag", "Zorpgar"
S.NAME = "Quix"
S.Orig = setmetatable({}, { __mode = "k" })      -- font string -> the face the addon set
S.FACE = "Fonts\\FRIZQT__.TTF"
S.sent = {}

local print = print                              -- captured at load, as the Loader does
function S.Setup(fs, size, flags, text)         -- the addon's own font and text on a font string (made by the caller's file)
    fs:SetFont(S.FACE, size or 12, flags or "")
    S.Orig[fs] = fs:GetFont()
    if text then fs:SetText(text) end
    return fs
end
function S.FS(parent, name, size, flags, text, tpl)   -- the Loader's own (its file is the one on the stack)
    return S.Setup(parent:CreateFontString(name, "OVERLAY", tpl or "GameFontNormal"), size, flags, text)
end
function S.Fill(tpl, name) return (tpl:gsub("%%s", function() return name end)) end
function S.Link(id, name) return "|cff71d5ff|Hspell:" .. id .. "|h[" .. name .. "]|h|r" end

local function sysprint(msg) print(S.SYS .. msg) end
S.sysprint = sysprint

-- ── The message bus ───────────────────────────────────────────────────────────────────────────

local callbackMap = {}
local public = {}
function public.RegisterMessage(obj, msg, fn)
    callbackMap[msg] = callbackMap[msg] or {}
    callbackMap[msg][obj] = fn or msg                  -- the NAME (a string) when no function is given
end
function public.UnregisterMessage(obj, msg) if callbackMap[msg] then callbackMap[msg][obj] = nil end end
local function Send(event, ...)
    local list = callbackMap[event]
    if not list then return end
    for k, v in next, list do
        if type(v) == "function" then v(event, ...) else k[v](k, event, ...) end   -- looked up now, by name
    end
end
function public:SendMessage(event, ...) Send(event, ...) end
BigWigsLoader = setmetatable({}, { __index = public, __newindex = function() end, __metatable = false })
S.Send = Send

-- ── Loader's own windows ──────────────────────────────────────────────────────────────────────

function S.Popup(msg)
    if not S.popup then
        local f = CreateFrame("Frame", nil, UIParent)
        f:SetSize(400, 150) f:SetPoint("CENTER")
        S.popup = { frame = f }
        S.popup.msg = S.FS(f, nil, 14, "", nil, "GameFontGreenLarge")
        S.popup.msg:SetPoint("TOP", f, "TOP", 0, -30)
        local b = CreateFrame("Button", nil, f)
        b:SetSize(100, 24) b:SetPoint("BOTTOM", f, "BOTTOM", 0, 10)
        S.popup.btn = S.FS(b, nil, 12, "", S.T.ok, "GameFontNormal")
    end
    S.popup.msg:SetText(msg)
    S.popup.frame:Show()
    return S.popup
end

-- The minimap / LDB button's tooltip: lines added to the display's GameTooltip.
function S.LdbTip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine("BigWigs")
    GameTooltip:AddLine(S.T.tipTitle)
    GameTooltip:AddLine(S.T.tipHint)
    GameTooltip:Show()
end

-- A print by the Loader (before the core is loaded).
function S.Say(text)
    if S.core then S.core:Print(text) else sysprint(text) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() S.loggedIn = true end)
