-- Lua helpers for flow_bs.py, on the BugSack stand-in (tools/harness/bugsack). Reached from Python as HARNESS.bs.
-- Run before the game starts: StaticPopup1..4 that format their text as the game does, GameTooltip lines that get
-- their text, and the font objects and game word its window uses. No English of BugSack here: the stand-in gets it
-- from BugSackStandInFeed (M.feed, built in flow_bs.py from the installed addon).
local H = HARNESS
local M = {}
H.bs = M

local MOD = "UADD_BugSack"
local CYR = "[\208-\211][\128-\191]"
local function NS() return H.ns[MOD] end
local function S() return BugSackStandIn end

-- The proof that a step has teeth: with M.cut set, one module file runs without one fix (in memory only).
-- A file of another addon is named "Addon:path" (UADD:ButtonFont.lua, the core's).
local CUTS = {}
M.cut, M.wasCut = nil, false
function M.addCut(name, file, old, new) CUTS[name] = { file, old, new } end
local runFile = H.runFile
function H.runFile(addon, path, code)
    local c = M.cut and CUTS[M.cut]
    if c and ((addon == MOD and path == c[1]) or addon .. ":" .. path == c[1]) then
        local a, b = code:find(c[2], 1, true)
        if a then code, M.wasCut = code:sub(1, a - 1) .. c[3] .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end

-- ── What its window needs from the game ──────────────────────────────────────────────────────
OPTIONS = rawget(_G, "OPTIONS") or "Options"
for name, size in pairs({ GameFontNormalLeft = 12, GameFontHighlightLeft = 12, GameFontDisable = 12 }) do
    if not rawget(_G, name) then CreateFont(name):SetFont("Fonts\\FRIZQT__.TTF", size, "") end
end

-- ── The game's popups (as flow_wql.lua) ──────────────────────────────────────────────────────
local pops = {}
for i = 1, 4 do
    local d = _G["StaticPopup" .. i]
    if not rawget(d, "button1") then
        d.text = d:CreateFontString("StaticPopup" .. i .. "Text", "ARTWORK", "GameFontHighlight")
        for b = 1, 4 do
            local btn = CreateFrame("Button", "StaticPopup" .. i .. "Button" .. b, d)
            btn:GetFontString():SetFontObject(GameFontNormal)
            d["button" .. b] = btn
        end
    end
    d:Hide()
    pops[i] = d
end
function StaticPopup_Show(which, a1, a2, data)
    local info = StaticPopupDialogs[which]
    if not info then return end
    local d = pops[1]
    for _, p in ipairs(pops) do if p.which == which or not p:IsShown() then d = p break end end
    d.which = which
    d.text:SetText(string.format(info.text, a1 or "", a2 or ""))
    for b = 1, 4 do d["button" .. b]:SetText(info["button" .. b]) end
    d:Show()
    if info.OnShow then info.OnShow(d, data) end
    return d
end
function StaticPopup_Hide(which) for _, p in ipairs(pops) do if p.which == which then p:Hide() end end end

-- ── GameTooltip's lines get their text (as flow_auc.lua) ─────────────────────────────────────
local tip = GameTooltip
for i = 1, 8 do
    _G["GameTooltipTextLeft" .. i]:SetFontObject(i == 1 and GameTooltipHeaderText or GameTooltipText)
    _G["GameTooltipTextRight" .. i]:SetFontObject(GameTooltipText)
end
local function Clear(self)
    for i = 1, 8 do _G["GameTooltipTextLeft" .. i]:SetText(nil) _G["GameTooltipTextRight" .. i]:SetText(nil) end
    self.__lines = 0
end
tip.ClearLines = Clear
tip.SetOwner = function(self, owner) self.__owner = owner Clear(self) end
tip.AddLine = function(self, l)
    self.__lines = (self.__lines or 0) + 1
    _G["GameTooltipTextLeft" .. self.__lines]:SetText(l)
end

-- ── Reading back ─────────────────────────────────────────────────────────────────────────────
-- The mouse over f and away: the tooltip's lines while it was over.
local function Hover(f)
    local out = {}
    f:GetScript("OnEnter")(f)
    for i = 1, math.min(tip:NumLines() or 0, 8) do out[i] = _G["GameTooltipTextLeft" .. i]:GetText() end
    local leave = f:GetScript("OnLeave")
    if leave then leave(f) end
    return out
end

function M.open() H.call("BugSack:OpenSack", BugSack.OpenSack, BugSack) end
function M.popup(n)
    S().HideSend()
    local d = S().Send(n)
    if not d then return nil end
    local t, b1, b2 = d.text:GetText(), d.button1:GetText(), d.button2:GetText()
    S().HideSend()
    return t, b1, b2
end
-- Its table's values of the words only its popup shows (its text, the search one, its Send button): English always.
function M.popKeys()
    local R, L = BugSackStandInFeed.role, BugSack.L
    return table.concat({ L[R.pop] or "", L[R.filtered] or "", L[R.send] or "" }, "\n")
end
function M.session(kind, word, name)
    local s = S()
    s.Session({ kind = kind, word = word, name = name })
    local t = s.W.session:GetText()
    s.Session({ kind = "today" })
    return t
end

-- Everything a player can read: S the session label, W the window's labels, WT the wipe button's tooltip, X the
-- text area, O and T each option and its tooltip, R the menu labels, F the filter box, P the send popup (PF: its
-- text for the bugs a search found).
function M.snap()
    local s = S()
    local W = s.W
    local out = {}
    s.Session({ kind = "today" })
    s.Bugs(0)
    out["S:sess"] = W.session:GetText()
    for k, b in pairs(W.buttons) do out["W:" .. k] = b:GetText() end
    for i, t in ipairs(W.tabs) do out["W:tab" .. i] = t.Text:GetText() end
    for j, t in ipairs(Hover(W.buttons.wipe)) do out["WT:" .. j] = t end
    for j, t in ipairs(Hover(W.sendIcon)) do out["ST:" .. j] = t end
    out["X:text"] = W.text:GetText()
    for i, c in ipairs(W.checks) do
        out["O:" .. i] = c.Text:GetText()
        for j, t in ipairs(Hover(c)) do out["T:" .. i .. ":" .. j] = t end
    end
    for i, r in ipairs(W.rows) do out["R:" .. i] = r:GetText() end
    out["F:filter"] = W.filter:GetText()
    out["P:text"], out["P:b1"], out["P:b2"] = M.popup()
    out["PF:text"] = (M.popup(4))
    return out
end

-- A text shows Cyrillic exactly when our font is on it: each label, the text area, the popup; and H.cyrBoxes.
-- Held (owner, 2026-11-27, docs/LESSONS5.md "Lesson 32 again, the hold key keeps our font"): a text that showed ours
-- at the last look not held keeps our font on its English; any other text as when not held.
local wasOurs = setmetatable({}, { __mode = "k" })
function M.fonts(held)
    local s = S()
    local W = s.W
    local bad, now = {}, {}
    -- shown: a popup is shown for this look and hidden after (the game's shared frames: its own font back on hide,
    -- also while held), so it never counts as ours from an earlier look
    local function one(where, fs, shown)
        local t = fs:GetText() or ""
        local c, ours = t:find(CYR) ~= nil, UADD.IsCyrFont((fs:GetFont())) and true or false
        if c and ours and not shown then now[fs] = true end
        local want = c or (held == true and wasOurs[fs] == true and t ~= "")
        if want ~= ours then bad[#bad + 1] = where .. (held and " held" or "") .. ": " .. t .. " (" .. tostring((fs:GetFont())) .. ")" end
    end
    one("session", W.session)
    for k, b in pairs(W.buttons) do one(k, b:GetFontString()) end
    for i, t in ipairs(W.tabs) do one("tab" .. i, t.Text) end
    for i, c in ipairs(W.checks) do one("O:" .. i, c.Text) end
    for i, r in ipairs(W.rows) do one("R:" .. i, r) end
    one("text", W.text)
    local d = s.Send()
    -- its popup is its own frame since 12.1.13 (not the game's shared one): held, ours stays on its English too
    if d then one("P:text", d.text) one("P:b1", d.button1:GetFontString()) one("P:b2", d.button2:GetFontString()) end
    local boxes = H.cyrBoxes(200)
    if type(boxes) == "string" then boxes = { boxes } end
    for _, l in pairs(type(boxes) == "table" and boxes or {}) do bad[#bad + 1] = "box " .. tostring(l) end
    s.HideSend()
    if not held then
        for fs in pairs(wasOurs) do wasOurs[fs] = nil end
        for fs in pairs(now) do wasOurs[fs] = true end
    end
    return bad
end

function M.press() S().Press() end
-- The mouse over each bottom tab and away, the client switching its label's font by itself (wow_button.lua), each
-- text looked at while the mouse is over it; and each tab showing ours fitted to it (nothing cut).
function M.hoverTabs(held)
    local bad = {}
    for i, t in ipairs(S().W.tabs) do
        H.hover(t)
        for _, x in ipairs(M.fonts(held)) do bad[#bad + 1] = "over tab" .. i .. ": " .. x end
        H.unhover(t)
        local now = t.Text:GetText()
        if now and now:find(CYR) and rawget(t, "__fitText") ~= now then
            bad[#bad + 1] = "tab" .. i .. " not fitted to " .. now
        end
    end
    return bad
end
function M.fontSize(name) S().FontSize(_G[name]) end
function M.bugs(n) S().Bugs(n) return S().W.text:GetText(), S().ERR end
-- The text area's font now: ours or not, and the object it draws with (lesson 47).
function M.textFont()
    local ta = S().W.text
    local o = rawget(ta, "__fontObject")
    return UADD.IsCyrFont((ta:GetFont())) and true or false, type(o) == "table" and (o:GetName() or "nameless") or tostring(o)
end
function M.crashes() return H.crashes end
-- For the chaos case (chaos_more.py): an odd font object on the text area, as an addon might set one: none, a name,
-- a nameless one, one in a chain of named ones; and what it shows now (its text, our font on it or not).
local odd = 0
function M.oddFont(kind)
    local o
    if kind == "name" then o = "GameFontNormal"
    elseif kind == "nameless" then
        o = CreateFont()
        o:SetFont("Fonts\\FRIZQT__.TTF", 11, "")
    elseif kind == "chain" then
        odd = odd + 1
        local a, b = CreateFont("UADDChaosChainA" .. odd), CreateFont("UADDChaosChainB" .. odd)
        a:SetFontObject(GameFontHighlight)
        b:SetFontObject(a)
        o = b
    end
    S().W.text:SetFontObject(o)
end
function M.area()
    local ta = S().W.text
    return ta:GetText(), UADD.IsCyrFont((ta:GetFont())) and true or false
end
function M.typed()                  -- the player types a tab's own text in the filter box
    local W = S().W
    W.filter:SetText(W.tabs[1].Text:GetText())
    return W.filter:GetText()
end

function M.shown() return NS().Shown() end
function M.saved()
    local n = 0
    for _ in pairs(NS().saved) do n = n + 1 end
    return n
end
function M.feed(code) assert((loadstring or load)(code))() end
function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.uadd(msg) return H.call("/uadd " .. msg, SlashCmdList.UADD, msg) end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)                         -- UADD/Original.lua switches once the key is held a while
end
