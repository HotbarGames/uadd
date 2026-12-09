-- /uadd test: a window that shows at once what an in-game check would otherwise hunt for in play.
-- Sections (T.Section; today «Символи», TestSymbols.lua) each give a grid of samples: FontStrings of this window, set
-- by the section through the core path a real addon line takes, then judged (red, a short reason below, when bad).
-- The summary on top counts every sample, on every page. Safe by design (lessons 19, 36, 39): only frames and texts
-- of its own, fonts only through core helpers (game font objects only read); Esc closes it (UISpecialFrames); it fits
-- the screen (rows per page from UIParent's height); never built in combat (opens once the fight ends); any error:
-- the window closes and UADD reports it; what the samples leave in UADD's health record (charfix, boxchars, boxlook:
-- 50 keys each) is put back as it was, so the test never crowds out what real play noted.
-- A section: { key, title, Columns() -> { { label }, ... }, Rows() -> { { label }, ... },
--   Make(parent, col) -> a FontString in the column's font, Fill(fs, row, col) -> ok, why (sets and judges) }.

local U = UADD
local T = {}
U.TestWindow = T

local NAME, PAD, ROW_H, TOP, MAX_WHY = "UADD_TestWindow", 12, 20, 112, 5
local FOOT = 34 + MAX_WHY * 14 + 18
local RED, PLAIN = { 1, 0.35, 0.35 }, { 1, 1, 1 }
local HEALTH = { "charfix", "charfixMore", "boxchars", "boxcharsMore", "boxlook" }
local sections, grids, win, cur, page, waiting = {}, {}, nil, 1, 1, false
local kept = setmetatable({}, { __mode = "k" })    -- U.CyrFix records of the window's own Ukrainian

function T.Section(spec)
    if type(spec) ~= "table" or type(spec.key) ~= "string" then return end
    for i, s in ipairs(sections) do
        if s.key == spec.key then sections[i] = spec return end
    end
    sections[#sections + 1] = spec
end
function T.Sections() return sections end
function T.Grid() return grids[sections[cur] and sections[cur].key or ""] end      -- for the checks
function T.Frame() return win end

local function InCombat() local ok, yes = pcall(InCombatLockdown) return ok and yes and true or false end

-- ── health record: kept as it was ─────────────────────────────────────────────────────────────────────────────
local function Copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = Copy(x) end
    return t
end
local function Count(t) local n = 0 for _ in pairs(type(t) == "table" and t or {}) do n = n + 1 end return n end
local function Health()
    local db = U.DB()
    if type(db.health) ~= "table" then db.health = {} end
    return db.health
end

local function Snap()
    local s, h = {}, Health()
    for _, k in ipairs(HEALTH) do s[k] = Copy(h[k]) end
    return s
end

local function Restore(s)
    local h = Health()
    local moved = Count(h.boxchars) ~= Count(s.boxchars)
    for _, k in ipairs(HEALTH) do h[k] = s[k] end
    if moved and U.BoxCharsForget then U.BoxCharsForget() end   -- its count of saved keys starts again
end

-- ── the window's own texts ────────────────────────────────────────────────────────────────────────────────────
local function Text(parent, obj)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    if not U.SetFontObject(fs, rawget(_G, obj) or rawget(_G, "GameFontNormal")) then error("no font " .. obj, 0) end
    return fs
end

-- Our Ukrainian: a Cyrillic font first, read back (lesson 45); none took: an error, so the window closes.
local function Say(fs, s)
    if not U.CyrFix(fs, kept) then error("no Cyrillic font for the window", 0) end
    fs:SetText(s)
end

-- A plain button; its label is the window's text over it (never the button's own label: lesson 46).
local function Button(label, w, fn)
    local b = CreateFrame("Button", nil, win)
    b:SetSize(w, 22)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.22, 0.22, 0.3, 0.95)
    local fs = Text(b, "GameFontNormal")
    fs:SetPoint("CENTER", b, "CENTER")
    Say(fs, label)
    b.label = fs
    b:SetScript("OnClick", function() local ok, err = pcall(fn) if not ok then T.Fail(err) end end)
    return b
end

local function Make()
    win = CreateFrame("Frame", NAME, UIParent)
    win:Hide()
    win:SetFrameStrata("DIALOG")
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    win:SetPoint("CENTER", UIParent, "CENTER")
    local bg = win:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.04, 0.04, 0.07, 0.93)
    win.title = Text(win, "GameFontNormal")
    win.title:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -PAD)
    Say(win.title, "Перевірка UADD")
    win.x = Button("X", 24, function() win:Hide() end)
    win.x:SetPoint("TOPRIGHT", win, "TOPRIGHT", -6, -6)
    win.tabs = {}
    for i, s in ipairs(sections) do
        local b = Button(s.title, 110, function() T.Open(i) end)
        b:SetPoint("TOPLEFT", win, "TOPLEFT", PAD + (i - 1) * 116, -32)
        win.tabs[i] = b
    end
    win.summary = Text(win, "GameFontHighlight")
    win.summary:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -62)
    win.hint = Text(win, "GameFontHighlightSmall")
    win.hint:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -78)
    Say(win.hint, "Червоне — проблема, яку вікно знайшло само. Решту перегляньте оком: квадратиків бути не має.")
    win.why = {}
    for i = 1, MAX_WHY do
        local fs = Text(win, "GameFontHighlightSmall")
        fs:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", PAD, 34 + (MAX_WHY - i) * 14)
        fs:SetTextColor(RED[1], RED[2], RED[3])
        win.why[i] = fs
    end
    win.page = Text(win, "GameFontHighlightSmall")
    win.page:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", PAD, 14)
    win.prev = Button("Назад", 80, function() T.Page(-1) end)
    win.next = Button("Далі", 80, function() T.Page(1) end)
    win.close = Button("Закрити", 90, function() win:Hide() end)
    win.close:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -PAD, 8)
    win.next:SetPoint("RIGHT", win.close, "LEFT", -12, 0)
    win.prev:SetPoint("RIGHT", win.next, "LEFT", -6, 0)
    local sf = rawget(_G, "UISpecialFrames")                     -- Esc closes it, as any addon window
    if type(sf) == "table" then
        local there = false
        for _, n in ipairs(sf) do there = there or n == NAME end
        if not there then table.insert(sf, NAME) end
    end
    win.done = true
end

-- ── a section's grid ──────────────────────────────────────────────────────────────────────────────────────────
local function Build(s)
    local g = { s = s, cols = s.Columns(), rows = s.Rows(), cells = {}, heads = {}, labels = {}, res = {} }
    for c, col in ipairs(g.cols) do
        g.heads[c] = Text(win, "GameFontHighlightSmall")
        g.heads[c]:SetText(col.label)                            -- font names: Latin
    end
    for r, row in ipairs(g.rows) do
        g.labels[r] = Text(win, "GameFontHighlightSmall")
        g.labels[r]:SetText(row.label)                           -- "U+2620": Latin
        g.cells[r], g.res[r] = {}, {}
        for c, col in ipairs(g.cols) do g.cells[r][c] = s.Make(win, col) end
    end
    return g
end

local function Each(g, fn)
    for r = 1, #g.rows do
        fn(g.labels[r])
        for c = 1, #g.cols do fn(g.cells[r][c]) end
    end
    for c = 1, #g.cols do fn(g.heads[c]) end
end

local function Judge(g)
    local snap = Snap()
    local ok, err = pcall(function()
        g.n, g.bad, g.whys = 0, 0, {}
        for r, row in ipairs(g.rows) do
            for c, col in ipairs(g.cols) do
                local fs = g.cells[r][c]
                local good, why = g.s.Fill(fs, row, col)
                g.n = g.n + 1
                g.res[r][c] = { ok = good and true or false, why = why }
                local k = good and PLAIN or RED
                fs:SetTextColor(k[1], k[2], k[3])
                if not good then
                    g.bad = g.bad + 1
                    g.whys[#g.whys + 1] = ("%s, %s: %s"):format(row.label, col.label, tostring(why or "?"))
                end
            end
        end
    end)
    Restore(snap)
    if not ok then error(err, 0) end
end

local function PerPage(n)
    local ok, h = pcall(function() return UIParent:GetHeight() end)
    h = ok and type(h) == "number" and h > 200 and h or 768
    return math.max(5, math.min(n, math.floor((h * 0.9 - TOP - FOOT) / ROW_H)))
end

local function Layout(g)
    local per = PerPage(#g.rows)
    g.pages = math.max(1, math.ceil(#g.rows / per))
    page = math.max(1, math.min(page, g.pages))
    local first, last = (page - 1) * per + 1, math.min(#g.rows, page * per)
    local x = PAD
    for r = 1, #g.rows do x = math.max(x, PAD + g.labels[r]:GetStringWidth() + 14) end
    for c = 1, #g.cols do
        local w = g.heads[c]:GetStringWidth()
        for r = 1, #g.rows do w = math.max(w, g.cells[r][c]:GetStringWidth()) end
        g.heads[c]:ClearAllPoints()
        g.heads[c]:SetPoint("TOPLEFT", win, "TOPLEFT", x, -(TOP - 18))
        g.heads[c]:Show()
        for r = 1, #g.rows do
            local fs = g.cells[r][c]
            fs:ClearAllPoints()
            fs:SetPoint("TOPLEFT", win, "TOPLEFT", x, -(TOP + (r - first) * ROW_H))
            if r >= first and r <= last then fs:Show() else fs:Hide() end
        end
        x = x + math.max(60, w) + 16
    end
    for r = 1, #g.rows do
        local l = g.labels[r]
        l:ClearAllPoints()
        l:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -(TOP + (r - first) * ROW_H + 2))
        if r >= first and r <= last then l:Show() else l:Hide() end
    end
    win:SetSize(math.max(x + PAD - 16, 560), TOP + per * ROW_H + FOOT)
    Say(win.page, ("Сторінка %d з %d"):format(page, g.pages))
    if g.pages > 1 then win.prev:Show() win.next:Show() else win.prev:Hide() win.next:Hide() end
end

local function Summary(g)
    if g.bad == 0 then
        Say(win.summary, U.Plural(("Усе гаразд: %d {зразок|зразки|зразків}"):format(g.n), true))
        win.summary:SetTextColor(0.4, 1, 0.4)
    else
        Say(win.summary, ("Проблем: %d з %d"):format(g.bad, g.n))
        win.summary:SetTextColor(RED[1], RED[2], RED[3])
    end
    for i = 1, MAX_WHY do
        local w = g.whys[i]
        if i == MAX_WHY and #g.whys > MAX_WHY then w = ("... і ще %d"):format(#g.whys - MAX_WHY + 1) end
        if w then Say(win.why[i], w) win.why[i]:Show() else win.why[i]:SetText("") win.why[i]:Hide() end
    end
end

local function Open(i)
    if not (win and win.done) then Make() end
    cur = sections[i or cur] and (i or cur) or 1
    local s = sections[cur]
    if not s then error("no test section", 0) end
    for key, g in pairs(grids) do
        if key ~= s.key then Each(g, function(fs) fs:Hide() end) end
    end
    if not grids[s.key] then grids[s.key] = Build(s) end
    local g = grids[s.key]
    Judge(g)
    Summary(g)
    Layout(g)
    win:Show()
end

-- Any error inside: the window closes and is built again next time; UADD reports it (never the game's handler).
function T.Fail(err)
    for _, g in pairs(grids) do pcall(Each, g, function(fs) fs:Hide() end) end
    grids = {}
    if win then pcall(win.Hide, win) end
    pcall(U.ReportError, "/uadd test: " .. tostring(err))
end

function T.Open(i)
    local ok, err = pcall(Open, i)
    if not ok then T.Fail(err) end
    return ok
end

function T.Page(d)
    local g = T.Grid()
    if not g or not win:IsShown() then return end
    page = page + d
    Layout(g)
end

local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    if waiting then waiting = false T.Open() end
end)

-- /uadd test: opens the window (again: judged anew); in a fight it opens once the fight ends.
function U.TestCommand()
    if InCombat() then
        if not waiting then waiting = true ev:RegisterEvent("PLAYER_REGEN_ENABLED") end
        U.Print("Вікно перевірки відкриється після бою.")
        return
    end
    T.Open()
end
