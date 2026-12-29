-- UADD - BetterBlizzFrames: its popups (decision 9). They are frames of a small library of its author's, shared with
-- his other addon, not the game's dialogs: BBF.BBG.ShowPopup(config) fills one from a pool and lays it out.
--   * A post-hook on ShowPopup, only for a popup whose owner is this addon's copy (popup.owner). A newer copy of the
--     library may put its own function there later: the field is looked at on each Install, and hooked again.
--   * The text, the text under it and each button's label are named fields: a walker with no roots hooks just those
--     (U.Walk's Hook), so the hold key and off work as for the windows, in a fight too (the popup is no protected
--     frame). A button that counts down is written again each second: a post-hook on its SetText.
--   * The library measured the English. After ours is in: wider buttons, the text's width, and what stands lower moves
--     by the difference (Lay). The popup is never hidden and shown again.
--   * Its news popups stay English (lesson 43), known by their key. The library's own title (NineSlice) is a name.
-- Any error leaves the English as it was.

local _, ns = ...
local U = UADD
local max, min, ceil = math.max, math.min, math.ceil

local Po = {}
ns.Popups = Po

local NEWS = { BBF_UPDATE_220 = true, BBF_UPDATE_226 = true, BBF_FOREVER_COMBO_REWORK = true,
    BBF_RACIAL_INDICATOR_RACES = true }
-- The library's own measures (shared/bbgPopup.lua): the middle's shift, side room, button gap, button side room, the
-- alert picture with its gap, and the picture alone.
local MID, SIDE, GAP, INSIDE, ALERT = 2, 22, 8, 30, 36

local function Weak() return setmetatable({}, { __mode = "k" }) end
local laid, owner, buttons = Weak(), Weak(), Weak()    -- popup -> { heights it was laid out with }; text -> popup
local hookedOn = Weak()
local W

local function Lib()
    local b = rawget(_G, "BBF")
    local lib = type(b) == "table" and rawget(b, "BBG") or nil
    return type(lib) == "table" and lib or nil
end
local function Mine(popup)
    local c = type(popup) == "table" and rawget(popup, "config")
    return type(c) == "table" and rawget(popup, "owner") == Lib() and not NEWS[c.key or ""]
end

-- Two buttons take the game's own words (its globals), which its text table does not have: the shared word base has them.
local GAME = { OKAY = "ui.ok", CANCEL = "ui.cancel" }
local function GameWord(en)
    local s = U.Plain(en)
    for k, id in pairs(GAME) do
        if s and s == rawget(_G, k) then return U.Glossary and U.Glossary.Text(id) or nil end
    end
end

W = U.Walk({
    key = "bbf", title = "BetterBlizzFrames",
    On = function() return ns.On() end,
    Wanted = function() return ns.WordsWanted() end,
    roots = function() return {} end,
    -- false: the walker keeps no answer. The pool lends the same popup to his other addon, and the same words on it
    -- (a button's) must be asked again then: whose popup it is decides.
    Lookup = function(en, fs)
        if owner[fs] and not Mine(owner[fs]) then return nil, false end
        return GameWord(en) or ns.Screen.Lookup(en, fs, W), false
    end,
    font = true,
})
Po.W = W

local function Num(v) return U.Yes(type(v) == "number") and v or 0 end
local function Height(fs)
    return type(fs) == "table" and fs:IsShown() and Num(fs:GetStringHeight()) or 0
end
local function Label(b) return b.GetFontString and b:GetFontString() or nil end

local function Down(part, by)                      -- a part anchored to the popup's top, moved down by `by`
    if type(part) ~= "table" or by == 0 or not part:IsShown() then return end
    local p, rel, rp, x, y = part:GetPoint(1)
    if not p or rp ~= "TOP" then return end
    part:ClearAllPoints()
    part:SetPoint(p, rel, rp, x, Num(y) - by)
end

-- The popup measured again for what shows now. was: the two texts' heights it stands on.
local function Lay(popup)
    local was = laid[popup]
    if not was or not popup:IsShown() then return end
    local row, n, list = 0, 0, {}
    for _, b in ipairs(popup.buttons) do
        if b:IsShown() then
            local fs = Label(b)
            local w = max(Num(b:GetWidth()), (fs and ceil(Num(fs:GetStringWidth())) or 0) + INSIDE)
            b:SetWidth(w)
            n = n + 1
            list[n] = b
            row = row + w + (n > 1 and GAP or 0)
        end
    end
    local extra = popup.config.alert and ALERT or 0
    local width = max(Num(popup:GetWidth()), ceil(row) + SIDE * 2)
    local text, under = popup.Text, popup.SubText
    local room = width - SIDE * 2 - extra
    text:SetWidth(0)
    local w = min(ceil(Num(text:GetStringWidth())) + 1, room)
    if under:IsShown() then
        under:SetWidth(0)
        w = max(w, min(ceil(Num(under:GetStringWidth())) + 1, room))
        under:SetWidth(w)
    end
    text:SetWidth(w)
    local least = extra > 0 and ALERT - 4 or 0
    local h1, h2 = Height(text), Height(under)
    local d1 = max(h1, least) - max(was[1], least)
    local d2 = h2 - was[2]
    Down(under, d1)
    Down(popup.EditBox, d1 + d2)
    Down(popup.content, d1 + d2)
    local x = MID - row / 2
    for i = 1, n do
        local b = list[i]
        local p, rel, rp, _, y = b:GetPoint(1)
        if p == "TOPLEFT" and rp == "TOP" then
            b:ClearAllPoints()
            b:SetPoint(p, rel, rp, x, Num(y) - d1 - d2)
        end
        x = x + b:GetWidth() + GAP
    end
    popup:SetSize(width, Num(popup:GetHeight()) + d1 + d2)
    was[1], was[2] = h1, h2
end

local function Take(popup)
    laid[popup] = { Height(popup.Text), Height(popup.SubText) }
    owner[popup.Text], owner[popup.SubText] = popup, popup
    W.Hook(popup.Text)
    W.Hook(popup.SubText)
    for _, b in ipairs(popup.buttons) do
        local fs = Label(b)
        if fs then
            owner[fs] = popup
            W.Hook(fs)
            if not buttons[b] and ns.On() then
                buttons[b] = true
                hooksecurefunc(b, "SetText", ns.Guard(function(x)
                    local l = Label(x)
                    if l then W.Hook(l) end        -- lent to his other addon: its words and its font back too
                end))
            end
        end
    end
    if type(popup.content) == "table" then ns.Screen.W.Walk(popup.content) end
    Lay(popup)
end

local function Shown(config)
    if not ns.On() or type(config) ~= "table" then return end
    local lib = Lib()
    local popup = lib and type(lib.IsPopupShown) == "function" and lib.IsPopupShown(config.key) or nil
    if Mine(popup) and type(popup.buttons) == "table" and popup.Text and popup.SubText then Take(popup) end
end

function Po.Install()
    local lib = Lib()
    if not ns.On() or not lib or type(rawget(lib, "ShowPopup")) ~= "function" or hookedOn[lib] == lib.ShowPopup then return end
    hooksecurefunc(lib, "ShowPopup", ns.Guard(Shown))
    hookedOn[lib] = lib.ShowPopup                   -- the hooked function: another copy's is a new one
end

-- The words flip in the walker; the measures follow on the next frame.
local function Again()
    for popup in pairs(laid) do U.SafeCall(Lay, popup) end
end
function Po.Sync()
    W.Sync()
    if next(laid) == nil then return end
    if C_Timer and C_Timer.After then C_Timer.After(0, Again) else Again() end
end
function Po.Remove()
    W.Sync()
    W.Remove()
    W.Forget()
    Again()
end
function Po.Count() return W.Count() end
Po.Shown, Po.Lay = Shown, Lay                       -- for the checks
