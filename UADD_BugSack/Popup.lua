-- UADD - BugSack: its send popup (its own frame since 12.1.13), walked and turned as its window is (Screen.lua's
-- ns.Walk, ns.Turn), found after a click of its send icon.

local _, ns = ...
local U = UADD
local Guard = ns.Guard

-- Its send popup: its own nameless frame on UIParent, made on the first click of its send icon (a local of its
-- code). Found once after that click: the shown child of UIParent whose text is the popup's (ours or its English).
local popup, popShown = nil, 0
function ns.PopShown() return popShown end
local function IsPopup(f)
    if not f:IsShown() then return false end
    for _, r in ipairs(U.Regions(f)) do
        if r.GetObjectType and r:GetObjectType() == "FontString" then
            local t = U.Plain(r:GetText())
            if t and (ns.PopUk(t) or ns.PopEn(t)) and U.Hash(t) ~= ns.H.send then return true end
        end
    end
    return false
end
local function FindPopup()
    if popup then return popup end
    local ui = rawget(_G, "UIParent")
    if type(ui) ~= "table" then return nil end
    for _, f in ipairs(U.Children(ui)) do
        local ok, yes = pcall(IsPopup, f)                 -- others' frames: one that throws is skipped (lesson 73)
        if ok and yes then popup = f return f end
    end
end
local function PopFix(want)
    local f = popup or (want and FindPopup())
    if not f then return end
    local out = { frames = {}, fs = {} }
    ns.Walk(f, 0, out, {})
    popShown = ns.Turn(out, want)
end
ns.PopFix = PopFix
local sendHooked = false
local function HookSend(f)
    if sendHooked or not f.HookScript then return end
    sendHooked = true
    f:HookScript("OnClick", Guard(function() if ns.WordsWanted() then ns.PopFix(true) end end))
end
ns.HookSend = HookSend
