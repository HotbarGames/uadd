-- Lua step 14 for flow_selftest.py, after flow_selftest.lua (its HARNESS.st, setup and helpers): what /uadd audit
-- missed on the owner's Baganator run of 2026-12-20. Frames of the test's own under the map pin prefix (the module
-- leaves them alone), made-up English only:
--   * English the module has words for, left English: listed with its frame path, tagged "has words" (the walk's
--     "english" note returned before the audit looked);
--   * a button's tooltip (seen only on hover): listed with the button's path; an item's tip (the game's lines), a
--     protected button and a plain selftest: no hover; a tip with no OnLeave is hidden after;
--   * with /uadd missed on the audit's record is kept in its own slot (health.audits, per module), so a later plain
--     selftest leaves it.
local H = HARNESS
local M = H.st
local R = M.R
local O = H.ofa
local Res = O.h.Res
local U = UADD

local function Find(list, s)
    for _, e in ipairs(type(list) == "table" and list or {}) do
        if type(e) == "table" and type(e.t) == "string" and e.t:find(s, 1, true) then return e end
    end
end

local function All(list)
    local out = {}
    for _, e in ipairs(type(list) == "table" and list or {}) do
        out[#out + 1] = type(e) == "table" and (tostring(e.k) .. ":" .. tostring(e.t) .. "@" .. tostring(e.p)) or "?"
    end
    return table.concat(out, " / ")
end

local entered = {}
-- A button whose OnEnter fills GameTooltip with `text` (its lines set as the client draws them); `item`: the tip is an
-- item's; `leave`: an OnLeave that hides it.
local function Button(parent, name, text, item, leave)
    local b = CreateFrame("Button", name, parent)
    b:SetSize(20, 20)
    b:SetScript("OnEnter", function(self)
        entered[name] = (entered[name] or 0) + 1
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        for i = 1, 8 do _G["GameTooltipTextLeft" .. i]:SetText(nil) _G["GameTooltipTextRight" .. i]:SetText(nil) end
        GameTooltipTextLeft1:SetText(text)
        rawset(GameTooltip, "__item", item)
        GameTooltip:Show()
    end)
    if leave then b:SetScript("OnLeave", function() GameTooltip:Hide() end) end
    return b
end

local function Audit(arg)
    SlashCmdList.UADD("audit " .. arg)
    H.pump(6000, function() return not U.SelfTestBusy() end, 0.05)
    return U.SelfTestLast()
end

R[14] = function()
    local out = {}
    local S = OneForAllStandIn
    local p = CreateFrame("Frame", "OneForAllMapPintips", OneForAllFrame)
    p:SetSize(300, 200)
    local known = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    known:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
    known:SetText(S.T.button)                                         -- English the module has Ukrainian for
    local getItem = rawget(GameTooltip, "GetItem")
    rawset(GameTooltip, "GetItem", function(self) local n = rawget(self, "__item") return n, n and "item:1" or nil end)
    Button(p, "OneForAllMapPintipsHint", "Wobbly hover hint", nil, true)
    Button(p, "OneForAllMapPintipsItem", "Wobbly sword of plonk", "Wobbly sword of plonk", true)
    local secure = Button(p, "OneForAllMapPintipsSecure", "Wobbly secure hint", nil, true)
    rawset(secure, "__secure", true)                                  -- a protected button: never hovered
    Button(p, "OneForAllMapPintipsStay", "Wobbly sticky hint", nil, false)   -- no OnLeave: the run hides its tip
    local wasOn = U.MissedOn and U.MissedOn() or false
    local plain = M.Run("oneforall")
    local pm = plain.modules.oneforall or {}
    Res(out, "st 14 a plain selftest hovers nothing", next(entered) == nil and pm.tips == nil, tostring(pm.tips))
    if not wasOn then SlashCmdList.UADD("missed on") end
    local rec = Audit("oneforall")
    local m = rec.modules.oneforall or {}
    local k = Find(m.left, S.T.button)
    Res(out, "st 14 English it has words for: listed, tagged", k ~= nil and k.k == "has words"
        and tostring(k.p):find("OneForAllMapPintips", 1, true) ~= nil, All(m.left))
    local h = Find(m.left, "Wobbly hover hint")
    Res(out, "st 14 a tooltip: listed with its button's path", h ~= nil
        and tostring(h.p):find("OneForAllMapPintipsHint (tooltip)", 1, true) ~= nil and (m.tips or 0) >= 2, All(m.left))
    Res(out, "st 14 an item's tooltip: the game's lines, not listed", entered.OneForAllMapPintipsItem ~= nil
        and Find(m.left, "Wobbly sword") == nil, All(m.left))
    Res(out, "st 14 a protected button: never hovered", entered.OneForAllMapPintipsSecure == nil
        and Find(m.left, "Wobbly secure") == nil, tostring(entered.OneForAllMapPintipsSecure))
    Res(out, "st 14 a tip with no OnLeave: hidden after", Find(m.left, "Wobbly sticky") ~= nil
        and not GameTooltip:IsShown(), tostring(GameTooltip:IsShown()))
    local db = UADD_DB.health
    local function Kept() return type(db.audits) == "table" and type(db.audits.oneforall) == "table"
        and db.audits.oneforall.modules.oneforall == m end
    Res(out, "st 14 the audit kept in its own slot", Kept(), tostring(db.audits and db.audits.oneforall))
    M.Run("oneforall")
    Res(out, "st 14 a later plain selftest leaves the audit's slot", Kept() and db.selftest ~= rec, "")
    if not wasOn then SlashCmdList.UADD("missed off") end
    db.audits = nil
    rawset(secure, "__secure", nil)
    rawset(GameTooltip, "GetItem", getItem)
    rawset(GameTooltip, "__item", nil)
    M.gen = M.gen + 1
    p:Hide()
    H.step(0.1)
    return out
end
