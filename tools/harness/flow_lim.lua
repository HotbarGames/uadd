-- Lua helpers and steps for flow_lim.py: the REAL Liminal Passage (the pinned copy) on the harness game, plus
-- tools/harness/lim/LimApi (game calls the stubs lack), with the real UADD_LiminalPassage.
-- Python reads the addon's English at run time and hands it here: M.load(list of {english, made-up Ukrainian}) and
-- M.ref(name, {English literals of one source line}). No English of Liminal Passage is written in this file.
-- R[n]() runs step n and returns a list of {name, ok, detail}.
local H = HARNESS
local M, R = {}, {}
H.lim, M.R = M, R
M.UK, M.ISUK, M.REF = {}, {}, {}          -- UK[english] = ours; ISUK[ours] = english; REF[name] = {english...}
local PRE = "|cffb8a0ffLiminal Passage:|r "         -- the addon's own chat prefix (its name and a colour code)

-- As in the game, only a tooltip has AddLine (U.Walk leaves a frame with AddLine to U.TipLines).
local create = CreateFrame
CreateFrame = function(kind, name, ...)
    local f = create(kind, name, ...)
    if kind ~= "GameTooltip" then rawset(f, "AddLine", false) end
    return f
end

-- GameTooltip as the game has it (font strings by name), so U.TipLines works.
do
    local tip, name, n = GameTooltip, "GameTooltip", 0
    for i = 1, 8 do
        _G[name .. "TextLeft" .. i] = tip:CreateFontString(name .. "TextLeft" .. i, nil, "GameTooltipText")
        _G[name .. "TextRight" .. i] = tip:CreateFontString(name .. "TextRight" .. i, nil, "GameTooltipText")
    end
    local function Clear(self)
        for i = 1, 8 do _G[name .. "TextLeft" .. i]:SetText(nil) _G[name .. "TextRight" .. i]:SetText(nil) end
        n = 0
        local f = self:GetScript("OnTooltipCleared") if f then f(self) end
    end
    tip.SetOwner = function(self, o) self.__owner = o Clear(self) end
    tip.ClearLines = Clear
    tip.NumLines = function() return n end
    tip.AddLine = function(_, t) if n < 8 then n = n + 1 _G[name .. "TextLeft" .. n]:SetText(t) end end
    tip.SetText = function(self, t) Clear(self) n = 1 _G[name .. "TextLeft1"]:SetText(t) end
end
local function TipLine(i) return _G["GameTooltipTextLeft" .. i]:GetText() end

local U, ns
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Uadd(cmd) SlashCmdList.UADD("lim " .. cmd) M.wait(0.3) end
local function HasCyr(s) return type(s) == "string" and s:find("[\208-\210]") ~= nil end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end

-- ── data ───────────────────────────────────────────────────────────────────────────────────
function M.load(list, sorts)
    U, ns = UADD, H.ns.UADD_LiminalPassage
    M.list = list
    M.sorts = sorts or {}
end
function M.ref(name, list) M.REF[name] = list end
local function Ref(name, i) local l = M.REF[name] return l and l[i or 1] end
local function Uk(name, i) local e = Ref(name, i) return e and M.UK[e] end

-- ── the real windows ───────────────────────────────────────────────────────────────────────
local function Walk(f, out, boxes, seen)
    if type(f) ~= "table" or seen[f] then return end
    seen[f] = true
    for _, r in ipairs({ f:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "FontString" then out[#out + 1] = r end
    end
    if f.GetObjectType and f:GetObjectType() == "EditBox" then boxes[#boxes + 1] = f end
    for _, c in ipairs({ f:GetChildren() }) do Walk(c, out, boxes, seen) end
end
local function All(root)
    local out, boxes, seen = {}, {}, {}
    if root then Walk(root, out, boxes, seen)
    else
        Walk(rawget(_G, "LiminalPassageFrame"), out, boxes, seen)
        Walk(rawget(_G, "LiminalPassageTemplateFrame"), out, boxes, seen)
    end
    return out, boxes
end
local function Snap()
    local t, f = {}, {}
    for _, fs in ipairs((All())) do t[fs] = fs:GetText() or "" f[fs] = fs:GetFont() end
    return t, f
end
local function Diff(a, b)
    for fs, t in pairs(a) do if b[fs] ~= t then return tostring(t) .. " | " .. tostring(b[fs]) end end
end
local function Find(text, root)
    for _, fs in ipairs((All(root))) do if fs:GetText() == text then return fs end end
end
local function Click(fs)
    local b = fs and fs:GetParent()
    local f = b and b:GetScript("OnClick")
    if f then f(b, "LeftButton") M.wait(0.1) return true end
end
-- a made-up English left on screen (a text of the data that is still English)
local function EnglishLeft(root)
    local left = {}
    for _, fs in ipairs((All(root))) do
        local t = fs:GetText() or ""
        if M.UK[t] and not M.ISUK[t] then left[#left + 1] = t end
    end
    return left
end
local OKWORD = { Liminal = 1, Passage = 1, LIMINAL = 1, PASSAGE = 1, who = 1, lp = 1, liminal = 1 }
local function Half(t)                  -- Cyrillic and a Latin word of 3 letters in one text
    if not HasCyr(t) then return false end
    local s = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("{%w+}", "")
    for w in s:gmatch("%a%a%a+") do if not OKWORD[w] then return w end end
    return false
end

function M.setup()
    if M.ready then return end
    M.ready = true
    SlashCmdList.UADD("lim off")                  -- the module's real data may have been put in at login: English first
    M.wait(0.3)
    LiminalPassageFrame:Show()
    M.wait(0.2)
    M.EN, M.ENFONT = Snap()                       -- the English as it is (no data yet)
    M.TITLEFS = nil
    for _, p in ipairs(M.list) do
        local en, uk = p[1], p[2]
        ns.LIM["Code." .. U.Hash(en)] = uk
        M.UK[en], M.ISUK[uk] = uk, en
        local s = M.sorts[en]
        if s then ns.SORT["Code." .. U.Hash(en)] = s end
    end
    M.names = {}
    local nt = U.NameText
    M.nameText = nt
    U.NameText = function(en, ...) if M.names[en] then return M.names[en] end return nil end
    ns.Words.Forget()
    ns.Screen.W.Forget()
    SlashCmdList.UADD("lim on")
    M.wait(0.3)
    ns.Screen.Sync()
    LiminalPassageFrame:Hide() LiminalPassageFrame:Show()
    M.wait(0.5)
end
function M.late() M.setup() end

-- Box cases (seeded by tools/new_module.py): each through the module's text path; the real windows are the proof.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
M.BOX_CASES = {}
local boxfs
function M.boxcase(text)
    M.setup()
    if not boxfs or boxfs:GetParent() == nil then
        boxfs = LiminalPassageFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    end
    ns.Screen.W.Hook(boxfs)
    boxfs:SetText(text)
    return boxfs:GetText(), CyrFont(boxfs)
end
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "input", at = "UI.lua:52", text = M.BOX_LONG }
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "long", at = "UI.lua:262", text = M.BOX_LONG }
M.BOX_CASES[#M.BOX_CASES + 1] = { risk = "setfont", at = "UI.lua:54", text = M.BOX_LONG }

-- A real text of the addon's (read by Python at run time) put on a label of the main window.
function M.real(en)
    M.setup()
    if en == nil then if boxfs then boxfs:SetText("") end return false, false end
    local want = ns.LIM["Code." .. U.Hash(en)]
    if type(want) ~= "string" or (ns.SORT["Code." .. U.Hash(en)] or "") ~= "" then return false, false end
    boxfs = boxfs or LiminalPassageFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    ns.Screen.W.Hook(boxfs)
    boxfs:SetText(en)
    return boxfs:GetText(), want
end

-- ── steps ──────────────────────────────────────────────────────────────────────────────────
local A1                                          -- the snapshot of step 1 (ours)

R[1] = function()
    M.setup()
    local out, n, nocyr, half = {}, 0, {}, {}
    for _, fs in ipairs((All())) do
        local t = fs:GetText() or ""
        if M.ISUK[t] then
            n = n + 1
            if not CyrFont(fs) then nocyr[#nocyr + 1] = t end
        end
        if Half(t) then half[#half + 1] = t end
    end
    local left = EnglishLeft()
    Res(out, "the main window: its texts are ours (count)", n >= 20, n)
    Res(out, "no text of the data left English in the window", #left == 0, left[1])
    Res(out, "each of ours in a Cyrillic font", #nocyr == 0, nocyr[1])
    Res(out, "no half line (Cyrillic and English words)", #half == 0, half[1])
    A1 = Snap()
    return out
end

R[2] = function()
    local out = {}
    M.key(true)
    local held = EnglishLeft()
    local ours = 0
    for _, fs in ipairs((All())) do if M.ISUK[fs:GetText() or ""] then ours = ours + 1 end end
    M.key(false)
    local again = Snap()
    Res(out, "hold key: none of ours while held", ours == 0, ours)
    Res(out, "hold key: English shown while held (count)", true, #held)
    Res(out, "hold key: ours exactly again on release", Diff(A1, again) == nil, Diff(A1, again))
    return out
end

R[3] = function()
    local out = {}
    Uadd("off")
    local off, offfont = Snap()
    local offfs = {}
    for fs, t in pairs(M.EN) do offfs[fs] = t end
    local d = Diff(M.EN, off)
    LiminalPassageFrame:Hide() LiminalPassageFrame:Show()
    M.wait(1.3)
    local again = Snap()
    local d2 = Diff(M.EN, again)
    local fontdiff
    local _, nowfont = Snap()
    for fs, p in pairs(M.ENFONT) do if nowfont[fs] ~= p then fontdiff = tostring(p) .. " | " .. tostring(nowfont[fs]) end end
    local n = #PRE
    local line
    local before = #H.chat
    SlashCmdList.LIMINALPASSAGE("minimap")
    line = H.chat[before + 1]
    SlashCmdList.LIMINALPASSAGE("minimap")
    Uadd("on")
    Res(out, "off: every text English again, as before", d == nil, d)
    Res(out, "off: the OnUpdate redraw and a re-show stay English", d2 == nil, d2)
    Res(out, "off: the addon's own fonts back", fontdiff == nil, fontdiff)
    Res(out, "off: its chat line stays English", line ~= nil and not HasCyr(line) and line:sub(1, n) == PRE, line)
    Diff(A1, Snap())
    M.wait(1.3)
    local back = Snap()
    local missing
    for fs, t in pairs(A1) do if back[fs] ~= t then missing = tostring(t) .. " | " .. tostring(back[fs]) break end end
    Res(out, "on: ours again, exactly", missing == nil, missing)
    return out
end

R[4] = function()
    local out = {}
    local function Toggle()
        local n = #H.chat
        SlashCmdList.LIMINALPASSAGE("minimap")
        return H.chat[n + 1]
    end
    local a, b = Toggle(), Toggle()
    local function IsOurs(line)
        if not line or line:sub(1, #PRE) ~= PRE then return false end
        local rest = line:sub(#PRE + 1)
        for _, name in ipairs({ "c5", "c6", "c7" }) do
            for i = 1, 2 do if Uk(name, i) == rest then return true end end
        end
        return false
    end
    Res(out, "a chat line: its prefix kept, the rest ours (hide)", IsOurs(a), a)
    Res(out, "a chat line: its prefix kept, the rest ours (restore)", IsOurs(b), b)
    local n = #H.chat
    DEFAULT_CHAT_FRAME:AddMessage(PRE .. "Wibble plonk")
    Res(out, "its prefix with an unknown text is left alone", H.chat[n + 1] == PRE .. "Wibble plonk", H.chat[n + 1])
    local en = Ref("c5")
    n = #H.chat
    if en then print(en) end
    Res(out, "the same text without the prefix is left alone", en ~= nil and H.chat[n + 1] == en, H.chat[n + 1])
    n = #H.chat
    SlashCmdList.LIMINALPASSAGE("debug")
    local dbg = H.chat[n + 1]
    Res(out, "the debug line (glued from values): whole English or whole ours", dbg ~= nil and not Half(dbg:sub(#PRE + 1)), dbg)
    return out
end

-- Steps 5-12 are in flow_lim2.lua; it takes the helpers from here.
M.h = { Res = Res, CyrFont = CyrFont, HasCyr = HasCyr, Half = Half, All = All, Find = Find, Click = Click,
    EnglishLeft = EnglishLeft, Ref = Ref, Uk = Uk, TipLine = TipLine }
