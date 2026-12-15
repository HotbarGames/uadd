-- Harness stand-in for FitCraft (not the addon): its real global frame names and shapes, made-up English.
-- Like the addon it runs in a private environment (setfenv): only names that start with FitCraft or SLASH_ reach _G,
-- so the module cannot reach its tables or functions (EXERCISES, TaskText, Print are NOT globals); it can reach only
-- the named frames below, GameTooltip, DEFAULT_CHAT_FRAME, StaticPopupDialogs and the slash command.
--   FitCraftPopup        the prompt: .title, .rows[i].text, .done (button), the link row (buttons with :Fit(), "·" separators)
--   FitCraftSnoozeChip   the snoozed bar: text and the "Do now" button
--   FitCraftOptions      /fit window, built LATE by S.Open(): tabs (fixed widths, anonymous), panels; panel 2 is built when
--                        the tab is first picked (S.OpenTab(2)); StaticPopupDialogs.FITCRAFT_DELETE_WORKOUT registered then
--   FitCraftGoalBar      made late by S.Late(): its text, its tooltip (AddLine / AddDoubleLine)
--   FitCraftWelcome, FitCraftTutorialCallout   made 4 s after PLAYER_LOGIN (the tutorial)
--   StaticPopupDialogs.FITCRAFT_SHARE_OFFER   load time
--   chat to the player: DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. text); to others: SendChatMessage(text, "PARTY")
-- S.T the made-up texts by role (the flow reads them; real English is fed at run time by flow_fcr.py)
local env = setmetatable({}, { __index = _G, __newindex = function(t, k, v)
    if type(k) == "string" and (k:find("^FitCraft") or k:find("^SLASH_")) then rawset(_G, k, v) else rawset(t, k, v) end
end })
if setfenv then setfenv(1, env) end

local S = {}
FitCraftStandIn = S
S.PREFIX = "|cff33ff99FitCraft|r: "
S.T = {
    title = "Wobbly gizmo board", tab = "Plonk tab", button = "Plonk the gizmo", late = "Wobbly late gizmo",
    say = "Gizmo plonked", tip = "Click to plonk a gizmo",
    skip = "Skip it", snooze = "Snooze it", inform = "Tell the crew", cancel = "Drop it", add = "+ Add a gizmo",
    chip = "Snoozed gizmos", donow = "Do it now", test = "Probe", goalTab = "Goal wobble", goalCheck = "Plonk weekly",
    queue = "%d more waiting", reps = "%d plonks", repsOne = "%d plonk", timed = "Wobble for %d seconds",
    zone = "Plonk in: %s", custom = "Gizmo time: %s", delete = "Remove the gizmo %s for good?",
    offer = "%s sends you the gizmo %s.", yes = "View it", no = "No, thanks",
    day = "Today's plonk goal", partyMsg = "I just plonked 20 gizmos for fun!", welcome = "Welcome, gizmo friend",
    callout = "Click the wobbly gizmo to plonk it. Then plonk again, friend, and keep plonking.",
}
local T = S.T
-- the exercise tables are private (not in _G): a module that wants them gets nil
EXERCISES = { plonks = "plonks" }
TRIGGERS = { zone = T.zone }
S.sent = {}

local function Label(parent, text, y, name)
    local fs = parent:CreateFontString(name, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    fs:SetText(text)
    return fs
end
local function Btn(parent, name, text, w, tmpl)
    local b = CreateFrame("Button", name, parent, tmpl)
    b:SetSize(w, 22)
    b:SetText(text)
    return b
end

function TaskText(n, key)               -- "25 plonks", "1 plonk" (singular by the key), "Wobble for 45 seconds"
    if key == "wobble" then return T.timed:format(n) end
    return (n == 1 and T.repsOne or T.reps):format(n)
end

-- ── the prompt ───────────────────────────────────────────────────────────────────────────────
local LINKS = { "skip", "snooze", "inform", "cancel", "add" }
local function Fit(self)                 -- LinkButton:Fit: width from the text, as the addon does when it sets a text
    self:SetWidth(self:GetFontString():GetStringWidth() + 6)
end
function LayoutButtons() end             -- private: sizes the row from the widths (the module cannot call it)

local function BuildPopup()
    local p = CreateFrame("Frame", "FitCraftPopup", UIParent)
    p:SetSize(380, 170)
    p:SetPoint("CENTER")
    p.title = p:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    p.title:SetPoint("TOP", p, "TOP", 0, -10)
    p.title:SetText(T.title)
    p.rows = {}
    for i = 1, 3 do
        local row = CreateFrame("Frame", nil, p)
        row:SetSize(300, 20)
        row:SetPoint("TOPLEFT", p, "TOPLEFT", 20, -30 - i * 22)
        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.text:SetPoint("LEFT", row, "LEFT", 24, 0)
        p.rows[i] = row
    end
    p.rows[1].text:SetText(TaskText(25, "plonks"))
    p.queue = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    p.queue:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 10, 6)
    p.queue:SetText(T.queue:format(2))
    p.done = Btn(p, nil, T.button, 120, "UIPanelButtonTemplate")
    p.done:SetPoint("BOTTOM", p, "BOTTOM", 0, 34)
    p.link = {}
    p.sep = {}
    local prev
    for i, k in ipairs(LINKS) do
        local b = Btn(p, nil, T[k], 60)
        b.Fit = Fit
        b:Fit()
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 8, 0) else b:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 10, 10) end
        p.link[k] = b
        prev = b
        if i < #LINKS then
            local sep = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            sep:SetText("·")
            sep:SetPoint("LEFT", b, "RIGHT", 0, 0)
            p.sep[i] = sep
        end
    end
    p.link.inform:SetScript("OnEnter", function(self)         -- the Inform tooltip shows the party line: stays English
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(T.tip)
        GameTooltip:AddLine(T.partyMsg)
        GameTooltip:Show()
    end)
    p:Show()
    return p
end

-- ── the snoozed bar ──────────────────────────────────────────────────────────────────────────
local function BuildChip()
    local c = CreateFrame("Frame", "FitCraftSnoozeChip", UIParent)
    c:SetSize(260, 30)
    c:SetPoint("TOP", UIParent, "TOP", 0, -60)
    c.text = Label(c, "|cff33ff99[FitCraft]|r " .. T.chip, -8)
    c.doNow = Btn(c, nil, T.donow, 70)
    c.doNow:SetPoint("RIGHT", c, "RIGHT", -4, 0)
    c.timer = Label(c, "4:07", -8)
    c:Hide()
    return c
end

function S.Build()
    if S.popup then return end
    S.popup = BuildPopup()
    S.chip = BuildChip()
    S.title, S.button = S.popup.title, S.popup.done
    S.row1 = S.popup.rows[1].text
    -- the walk's three texts of the shared flow: title, a tab (the options one, built late: stand-in here) and button
    S.tab = { fs = S.popup.queue }
    StaticPopupDialogs["FITCRAFT_SHARE_OFFER"] = { text = T.offer, button1 = T.yes, button2 = T.no, timeout = 0,
        whileDead = true, hideOnEscape = true, OnAccept = function() end }
end

-- ── the options window, late ──────────────────────────────────────────────────────────────────
local TAB_W = { 56, 76 }
function S.Open()
    if S.options then S.options:Show() return S.options end
    local f = CreateFrame("Frame", "FitCraftOptions", UIParent)
    f:SetSize(520, 400)
    f:SetPoint("CENTER")
    S.options = f
    f.tabs, f.panels = {}, {}
    for i, name in ipairs({ T.tab, T.goalTab }) do
        local b = Btn(f, nil, name, TAB_W[i])
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 10 + (i - 1) * 80, -4)
        f.tabs[i] = b
    end
    local p1 = CreateFrame("Frame", nil, f)
    p1:SetSize(500, 300)
    p1:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -30)
    f.panels[1] = p1
    S.status = Label(p1, T.say, -4)
    S.test = Btn(p1, nil, T.test, 56)            -- a fixed-width button (lesson 5)
    S.test:SetPoint("TOPLEFT", p1, "TOPLEFT", 10, -30)
    S.hint = p1:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    S.hint:SetPoint("TOPLEFT", p1, "TOPLEFT", 10, -60)
    S.hint:SetText(T.tip)
    S.name = CreateFrame("EditBox", nil, p1)     -- the player's own text: never ours
    S.name:SetAutoFocus(false)                   -- as every EditBox of the addon (else it takes the hold key)
    S.name:SetText("Zumbo")
    StaticPopupDialogs["FITCRAFT_DELETE_WORKOUT"] = { text = T.delete, button1 = YES or "Yes", button2 = NO or "No",
        timeout = 0, whileDead = true, hideOnEscape = true, OnAccept = function() end }
    f:Show()
    return f
end

function S.OpenTab(i)                    -- panel 2 is built the first time its tab is picked
    local f = S.Open()
    if i == 2 and not f.panels[2] then
        local p = CreateFrame("Frame", nil, f)
        p:SetSize(500, 300)
        p:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -30)
        local cb = CreateFrame("CheckButton", nil, p)
        cb:SetSize(24, 24)
        cb:SetPoint("TOPLEFT", p, "TOPLEFT", 10, -10)
        cb.text = Label(cb, T.goalCheck, 0)
        p.cb = cb
        f.panels[2] = p
        S.goalCheck = cb.text
    end
    if f.panels[2] then f.panels[2]:Show() end
    return f.panels[2]
end

-- ── the goal bar, late ───────────────────────────────────────────────────────────────────────
function S.Late()
    if not S.bar then
        local f = CreateFrame("Frame", "FitCraftGoalBar", UIParent)
        f:SetSize(200, 20)
        f:SetPoint("TOP")
        f.text = Label(f, T.late, -2)
        f:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(T.day)
            GameTooltip:AddDoubleLine(T.reps:format(25), "25 / 40")
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave", function() GameTooltip:Hide() end)
        S.bar = f
    end
    S.bar:Show()
    return S.bar.text
end

-- ── the tutorial: 4 s after login ────────────────────────────────────────────────────────────
function S.Tutorial()
    if S.welcome then return end
    local w = CreateFrame("Frame", "FitCraftWelcome", UIParent)
    w:SetSize(460, 300)
    w:SetPoint("CENTER")
    S.welcomeText = Label(w, T.welcome, -10)
    S.welcome = w
    local c = CreateFrame("Frame", "FitCraftTutorialCallout", UIParent)
    c:SetSize(270, 80)
    c:SetPoint("LEFT")
    c.body = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    c.body:SetPoint("TOPLEFT", c, "TOPLEFT", 8, -8)
    c.body:SetWidth(250)
    -- as the client: a wrapped text's height grows with its length (the harness default is one 12-px line)
    c.body.GetStringHeight = function(self) return 12 * math.max(1, math.ceil(self:GetStringWidth() / self:GetWidth())) end
    c.body:SetText(T.callout)
    S.callout = c
    S.calloutHeight = c.body:GetStringHeight()
    c:SetHeight(S.calloutHeight + 40)           -- computed once, at tour time (Tutorial_Go)
end

-- ── chat ─────────────────────────────────────────────────────────────────────────────────────
function S.Say(text) DEFAULT_CHAT_FRAME:AddMessage(S.PREFIX .. tostring(text)) end
function S.Announce(text)                   -- to other players: C_ChatInfo.SendChatMessage or SendChatMessage
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    send(text, "PARTY")
end
SLASH_FITCRAFT1 = "/fit"
SlashCmdList.FITCRAFT = function() S.Open() end

-- ── the shared shape of the flow ─────────────────────────────────────────────────────────────
function S.Fire(kind, detail)               -- a title from a trigger, "<template>: <detail>"
    S.popup.title:SetText((kind == "custom" and T.custom or T.zone):format(detail))
end
function S.Row(n, key) S.popup.rows[1].text:SetText(TaskText(n, key)) return S.popup.rows[1].text end
function S.Tip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(T.tip)
    GameTooltip:Show()
end
function S.Redraw()
    S.popup.title:SetText(T.title)
    S.popup.queue:SetText(T.queue:format(2))
    S.popup.done:SetText(T.button)
    S.popup.rows[1].text:SetText(TaskText(25, "plonks"))
    for _, k in ipairs(LINKS) do S.popup.link[k]:SetText(T[k]) S.popup.link[k]:Fit() end
    if S.options then
        S.options.tabs[1]:SetText(T.tab)
        S.options.tabs[2]:SetText(T.goalTab)
        S.test:SetText(T.test)
        S.hint:SetText(T.tip)
        if S.goalCheck then S.goalCheck:SetText(T.goalCheck) end
    end
    if S.bar then S.bar.text:SetText(T.late) end
    if S.welcome then S.welcomeText:SetText(T.welcome) S.callout.body:SetText(T.callout) end
    S.chip.text:SetText("|cff33ff99[FitCraft]|r " .. T.chip)
    S.chip.doNow:SetText(T.donow)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    S.Build()
    C_Timer.After(4, S.Tutorial)
end)
