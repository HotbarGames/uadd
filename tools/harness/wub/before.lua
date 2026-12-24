-- flow_wub.py: what the harness client lacks, set before any addon loads.
--   * StaticPopup_Show / _Hide as the client does them: a dialog of StaticPopupDialogs on one of four frames, its text
--     and buttons set anew in the game's Latin popup font, OnShow and OnHide run.
--   * every way out recorded in HARNESS.wubSent = { { way, text } }: chat, addon messages, BNet, the chat box, a
--     button's macro text.
local H = HARNESS
local unpack = unpack or table.unpack

local sent = {}
H.wubSent = sent
local function Out(way, ...)
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        if type(v) == "string" then sent[#sent + 1] = { way, v } end
    end
end

local function Spy(t, name, way)
    local was = rawget(t, name)
    t[name] = function(...)
        Out(way or name, ...)
        if was then return was(...) end
        return 0                                       -- Enum.SendAddonMessageResult.Success
    end
end

C_ChatInfo = C_ChatInfo or {}
for _, n in ipairs({ "SendChatMessage", "SendAddonMessage", "SendAddonMessageLogged" }) do Spy(C_ChatInfo, n, "C_ChatInfo." .. n) end
for _, n in ipairs({ "SendChatMessage", "SendAddonMessage", "BNSendWhisper", "BNSendGameData", "BNSetCustomMessage",
    "ChatFrame_OpenChat", "ChatEdit_InsertLink", "ChatFrame_SendTell", "SendWho", "RunMacroText", "SendMail" }) do Spy(_G, n) end
C_BattleNet = C_BattleNet or {}
Spy(C_BattleNet, "SendWhisper", "C_BattleNet.SendWhisper")
Spy(C_BattleNet, "SendGameData", "C_BattleNet.SendGameData")
C_Club = C_Club or {}
Spy(C_Club, "SendMessage", "C_Club.SendMessage")

do                                                     -- the chat edit box
    local box = CreateFrame("EditBox", "ChatFrame1EditBox", UIParent)
    local set = box.SetText
    box.SetText = function(self, t) Out("chat box", t) return set(self, t) end
    box:Hide()
    ChatEdit_ChooseBoxForSend = function() return box end
end

local setAttr = H.Widget.SetAttribute
H.Widget.SetAttribute = function(self, k, v)
    if type(k) == "string" and k:find("macrotext") and v ~= nil and v ~= "" then Out("macro", v) end    -- an emptied button sends nothing
    if setAttr then return setAttr(self, k, v) end
end

-- ── StaticPopup ───────────────────────────────────────────────────────────────────────────────

STATICPOPUP_NUMDIALOGS = 4
local LATIN = "Fonts\\FRIZQT__.TTF"
local dialogs = {}
for i = 1, 4 do
    local name = "StaticPopup" .. i
    local d = CreateFrame("Frame", nil, UIParent)
    _G[name] = d
    dialogs[i] = d
    d.GetName = function() return name end
    d.text = d:CreateFontString(nil, "OVERLAY")
    for b = 1, 4 do
        local btn = CreateFrame("Button", nil, d)
        btn.label = btn:CreateFontString(nil, "OVERLAY")
        btn.GetFontString = function(self) return self.label end
        btn.SetText = function(self, t) self.label:SetText(t) end
        btn.GetText = function(self) return self.label:GetText() end
        d["button" .. b] = btn
    end
    d:Hide()
    d:SetScript("OnHide", function(self)
        local info = StaticPopupDialogs[self.which]
        if info and info.OnHide then info.OnHide(self) end
    end)
end

local function Fonts(d)
    d.text:SetFont(LATIN, 12, "")
    for b = 1, 4 do d["button" .. b].label:SetFont(LATIN, 12, "") end
end

function StaticPopup_FindVisible(which)
    for _, d in ipairs(dialogs) do
        if d:IsShown() and d.which == which then return d end
    end
end

function StaticPopup_Show(which, a1, a2)
    local info = StaticPopupDialogs[which]
    if not info then return nil end
    local d = StaticPopup_FindVisible(which)
    for _, x in ipairs(dialogs) do
        if not d and not x:IsShown() then d = x end
    end
    if not d then return nil end
    d.which = which
    Fonts(d)
    d.text:SetText(string.format(info.text or "", a1, a2))
    for b = 1, 4 do
        local btn = d["button" .. b]
        btn:SetText(info["button" .. b] or "")
        if info["button" .. b] then btn:Show() else btn:Hide() end
    end
    d:Show()
    if info.OnShow then info.OnShow(d) end
    return d
end

function StaticPopup_Hide(which)
    for _, d in ipairs(dialogs) do
        if d:IsShown() and d.which == which then d:Hide() end
    end
end
