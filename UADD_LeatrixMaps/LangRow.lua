-- UADD - Leatrix: its language list and our «Українська» row in it (lesson 101), for Lang.lua. The same file in
-- UADD_LeatrixPlus, UADD_LeatrixMaps and UADD_LeatrixSounds (as Lang.lua; the harness checks they match).
-- Its list: rows with a tick and a text, each holding its value 1..12 (Plus and Maps: .entry.value, Sounds: .value).
-- Ours is one more row under them, our flag after the name, our name in our Cyrillic font (never boxes).

local _, ns = ...
local U = UADD
local P = ns.Pick or {}
ns.Pick = P

P.NAME = "Українська"
P.EN_NAME = "Ukrainian"           -- the name when no Cyrillic font takes (never boxes)
P.FLAG_TOP = { 0, 0x57 / 255, 0xB7 / 255 }
P.FLAG_BOTTOM = { 1, 0xD7 / 255, 0 }
P.N, P.ENGLISH = 12, 2             -- its rows hold the values 1..12; 2 is its English
local N = P.N

local function Plain(s) return type(s) == "string" and U.Plain(s) or nil end

function P.RowValue(r)
    local e = rawget(r, "entry")
    local v = type(e) == "table" and rawget(e, "value") or rawget(r, "value")
    return type(v) == "number" and v or nil
end

-- Its language list: rows (not ours) with a tick and a text holding the values 1..12, each once; no Ukrainian of its
-- own. Returns rows by value, or nil.
function P.Rows(list)
    local byValue, n = {}, 0
    for _, c in ipairs(U.Children(list)) do
        if type(c) == "table" and not rawget(c, "uaddLang") then
            local v = P.RowValue(c)
            local shown = type(c.IsShown) == "function" and c:IsShown()
            if v and shown then
                local check, text = rawget(c, "Check"), rawget(c, "Text")
                if type(check) ~= "table" or type(text) ~= "table" or type(text.GetText) ~= "function"
                    or type(c.GetScript) ~= "function" or type(c.HookScript) ~= "function" or byValue[v] then
                    return nil
                end
                local t = Plain(text:GetText())
                if t and t:find("Україн", 1, true) then return nil end     -- it has its own Ukrainian now
                byValue[v], n = c, n + 1
            end
        end
    end
    if n ~= N then return nil end
    for v = 1, N do if not byValue[v] then return nil end end
    return byValue
end

-- Its list for this drop-down: a shown frame under its windows whose first point is on the drop-down.
function P.FindList(drop)
    local seen, left = {}, { 3000 }
    local function On(f)
        local ok, _, rel = pcall(f.GetPoint, f, 1)
        return ok and rel == drop
    end
    local function Walk(f, depth)
        if depth > 7 or left[1] <= 0 or seen[f] then return end
        seen[f] = true
        for _, kid in ipairs(U.Children(f)) do
            left[1] = left[1] - 1
            if type(kid) == "table" and type(kid.GetPoint) == "function" and kid ~= drop then
                local okS, shown = pcall(kid.IsShown, kid)
                if okS and shown and On(kid) and P.Rows(kid) then return kid end
                local hit = Walk(kid, depth + 1)
                if hit then return hit end
            end
        end
    end
    for _, root in ipairs(ns.Screen and ns.Screen.Roots and ns.Screen.Roots() or {}) do
        local hit = Walk(root, 1)
        if hit then return hit end
        if On(root) and P.Rows(root) then return root end
    end
end

-- Our name in our Cyrillic font, read back, through CharFix; else "Ukrainian" (as Mastercraft's LangRow.lua).
function P.Name(fs)
    local ok, took = pcall(U.CyrOnLocked, fs)
    if ok and took and U.IsCyrFont((fs:GetFont())) then
        local s, uses, good = P.NAME, nil, true
        if U.CharFix then s, _, uses = U.CharFix.Fix(P.NAME, (fs:GetFont()), true) end
        for _, u in ipairs(uses or {}) do
            if u[2] == "keep" then good = false end
        end
        if good then
            fs:SetText(s)
            if U.Plain(fs:GetText()) == s then return true end
        end
    end
    fs:SetText(P.EN_NAME)
    return false
end

-- scripts: { OnClick = fn }, set here on the row this file makes (never on a frame of Leatrix's).
function P.Row(list, first, scripts)
    local e = CreateFrame("Button", nil, list)
    e.uaddLang = true
    for kind, fn in pairs(scripts or {}) do e:SetScript(kind, fn) end
    local w, h = first:GetSize()
    e:SetSize(w or 180, (h and h > 0) and h or 20)
    local hl = type(first.GetHighlightTexture) == "function" and first:GetHighlightTexture()
    local tex = type(hl) == "table" and hl.GetTexture and hl:GetTexture()
    if tex then e:SetHighlightTexture(tex, "ADD") end
    e.check = e:CreateTexture(nil, "ARTWORK")
    local their = rawget(first, "Check")
    local ctex = type(their) == "table" and their.GetTexture and their:GetTexture()
    if ctex then e.check:SetTexture(ctex) else e.check:SetColorTexture(1, 0.82, 0, 1) end
    e.check:SetSize(16, 16)
    e.check:SetPoint("LEFT", 4, 0)
    e.check:Hide()
    e.label = e:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    e.label:SetPoint("LEFT", 22, 0)
    e.label:SetJustifyH("LEFT")
    P.Name(e.label)
    -- our flag after the name: blue over yellow, no image file
    local top = e:CreateTexture(nil, "ARTWORK")
    top:SetColorTexture(P.FLAG_TOP[1], P.FLAG_TOP[2], P.FLAG_TOP[3], 1)
    top:SetSize(16, 5)
    top:SetPoint("BOTTOMLEFT", e.label, "RIGHT", 6, 0)
    local bottom = e:CreateTexture(nil, "ARTWORK")
    bottom:SetColorTexture(P.FLAG_BOTTOM[1], P.FLAG_BOTTOM[2], P.FLAG_BOTTOM[3], 1)
    bottom:SetSize(16, 5)
    bottom:SetPoint("TOPLEFT", e.label, "RIGHT", 6, 0)
    e.flag = { top, bottom }
    return e
end

-- Our row e under its last one, the list one row taller (again after each open: Plus and Maps size it on each open);
-- the ticks: ours while ours is picked (P.Picked, Lang.lua), its own row for the same value without one.
function P.Paint(list, e)
    if not e then return end
    local rows = P.Rows(list)
    if not rows then e:Hide() return end
    local lastRow = rows[N]
    local ok, p, rel, rp, x, y = pcall(lastRow.GetPoint, lastRow, 1)
    local _, h = lastRow:GetSize()
    h = (h and h > 0) and h or 20
    if ok and type(x) == "number" and type(y) == "number" and rel == list then
        e:ClearAllPoints()
        e:SetPoint(p, list, rp, x, y - h)
    else
        e:ClearAllPoints()
        e:SetPoint("TOPLEFT", lastRow, "BOTTOMLEFT", 0, 0)
    end
    local w = lastRow:GetWidth()
    if w and w > 0 then e:SetWidth(w) end
    e:Show()
    local lh = list:GetHeight()
    if e.h ~= lh then
        list:SetHeight(lh + h)
        e.h = list:GetHeight()
    end
    local picked = P.Picked()
    local v = P.Value()
    local hi, normal = HIGHLIGHT_FONT_COLOR, NORMAL_FONT_COLOR
    if picked and rows[v] then
        rows[v].Check:Hide()
        if hi then rows[v].Text:SetTextColor(hi:GetRGB()) end
    end
    e.check:SetShown(picked)
    local c = picked and normal or hi
    if c then e.label:SetTextColor(c:GetRGB()) end
end
