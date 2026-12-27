-- UADD - BetterBlizzFrames: its few words outside the settings (decision 3), one named text at a time. No unit frame,
-- cast bar, aura, name or number is walked or hooked: a walker with no roots hooks only the texts given here, all of
-- them made by the addon itself, and reads our font back.
--   * the line over the timer on the game's "ready" windows, and its "really leave?" on the leave button;
--   * its interrupt message (made again when its setting changes);
--   * the boxes it shows to move names and icons, while its settings show them;
--   * the slider it adds to the game's Edit Mode, and the checkbox it adds to the addon list.
-- The game's own frames get no script of ours but the addon list's OnShow. Any error leaves the English as it was.

local _, ns = ...
local U = UADD

local H = {}
ns.Hud = H

local W, kick
-- The interrupt message puts a spell's name after words its code holds (not in its text table): the core's reader by
-- hash (Words.lua W.Shape), for that one text only. No name from UALL Forever or ClassicUA: it stays English.
local function Lookup(en, fs)
    local s = fs ~= nil and fs == kick and U.Plain(en) or nil
    local uk = s and ns.Words.Shape(s)
    if uk then
        pcall(ns.Screen.HookFont, fs, W)
        return uk
    end
    return ns.Screen.Lookup(en, fs, W)
end
W = U.Walk({
    key = "bbf", title = "BetterBlizzFrames",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = function() return {} end,
    Lookup = Lookup,
    font = true,
})
H.W = W

local function Field(x, k)
    local v = type(x) == "table" and rawget(x, k) or nil
    return type(v) == "table" and v or nil
end
local function BBF() return Field(_G, "BBF") end
local function Soon(sec, fn)
    if C_Timer and C_Timer.After then C_Timer.After(sec, ns.Guard(function() if ns.On() then fn() end end)) end
end

-- ── The ready windows ────────────────────────────────────────────────────────────────────────

local leaveHooked = false
local function Ready()
    for _, name in ipairs({ "PVPReadyDialog", "LFGDungeonReadyDialog" }) do
        local fs = Field(Field(_G, name), "customLabel")
        if fs then W.Hook(fs) end
    end
    local b = Field(Field(_G, "PVPReadyDialog"), "leaveButton")
    if b and not leaveHooked and rawget(b, "bbLeaveGuard") and ns.On() then
        leaveHooked = true
        hooksecurefunc(b, "SetText", ns.Guard(function(x, text)
            local fs = x:GetFontString()
            local en = ns.Words.Value("Leave_Queue_Confirm")
            -- its own question only; after it, the walker lets go of the game's word that comes back
            if fs and (W.Ours(fs) or en and U.Plain(text) == en) then W.Hook(fs) end
        end))
    end
end

-- ── The interrupt message ────────────────────────────────────────────────────────────────────

local function Kick()
    local fs = Field(Field(BBF(), "kickPopupFrame"), "label")
    if fs then kick = fs W.Hook(fs) end
end

-- ── The boxes to move names and icons ────────────────────────────────────────────────────────

local boxes, MAXKIDS = setmetatable({}, { __mode = "k" }), 3000
local function Boxes()
    if not UIParent then return end
    local n = 0
    for _, f in ipairs(U.Children(UIParent)) do
        n = n + 1
        if n > MAXKIDS then break end
        if type(f) == "table" and not boxes[f] and Field(f, "display") and Field(f, "label") and Field(f, "fill") then
            boxes[f] = true
        end
    end
    for f in pairs(boxes) do
        for _, k in ipairs({ "display", "label" }) do
            local fs = Field(f, k)
            if fs and fs.GetText and fs.SetText then W.Hook(fs) end
        end
    end
end

-- ── Edit Mode's slider, the addon list's checkbox ────────────────────────────────────────────

local function Slider()
    local s = Field(BBF(), "EditModeAlphaSlider")
    if not s then return end
    for _, r in ipairs(U.Regions(s)) do
        if type(r) == "table" and r.GetObjectType and r:GetObjectType() == "FontString" then W.Hook(r) end
    end
end

local function List()
    local list, en = Field(_G, "AddonList"), ns.Words.Value("Label_Hide_Unloaded_Dependency_Addons")
    if not list or not en then return end
    for _, f in ipairs(U.Children(list)) do
        local fs = Field(f, "Text")
        if fs and fs.GetText and not W.Ours(fs) and U.Plain(fs:GetText()) == en then
            W.Hook(fs)
            ns.Menu.Take(f)                            -- its tooltip is the addon's too (Chat.lua)
        end
    end
end

-- ── On, off, the hold key ────────────────────────────────────────────────────────────────────

local events, listHooked = nil, false
function H.Install()
    if not ns.On() then return end
    local Post = ns.Screen.Post
    Post("ToggleKickPopup", Kick)
    Post("TestKickPopup", Kick)
    Post("UpdateKickPopupFont", Kick)
    Post("UpdateKickPopupSettings", Kick)
    Post("ShowNameMoveBoxes", Boxes)
    Post("ShowIconMover", Boxes)
    Post("RefreshIconMover", Boxes)
    if not events then
        events = CreateFrame("Frame")
        for _, e in ipairs({ "UPDATE_BATTLEFIELD_STATUS", "LFG_PROPOSAL_SHOW" }) do
            pcall(events.RegisterEvent, events, e)
        end
        events:SetScript("OnEvent", ns.Guard(function() if ns.On() then Soon(0, Ready) end end))
    end
    if not listHooked and type(rawget(_G, "AddonList")) == "table" then
        listHooked = true
        U.HookScript(AddonList, "OnShow", ns.Guard(function() if ns.On() then Soon(0, List) end end))
    end
    U.SafeCall(Kick)
    U.SafeCall(Ready)
    U.SafeCall(List)
    U.SafeCall(Slider)
    Soon(3, Slider)                                 -- made a second after its load
end
function H.Sync() W.Sync() end
function H.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
end
function H.Count() return W.Count() end
H.Ready, H.Kick, H.Boxes, H.Slider, H.List = Ready, Kick, Boxes, Slider, List      -- for the checks
