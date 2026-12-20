-- UADD - Mastercraft: our «Українська» row in Mastercraft's language list, drawn in the shape of its own rows,
-- for Language.lua (which wires its clicks and ticks).
--
-- The flag is ours, no image file: two coloured textures, blue (#0057B7) over yellow (#FFD700), at the size and
-- place of Mastercraft's flags. The name is in our Cyrillic font, read back (else "Ukrainian", see Name). The
-- highlight and the tick copy Mastercraft's own textures (its file, coords, colour), so the row looks like its.

local _, ns = ...
local L = ns.Lang

L.NAME = "Українська"
L.EN_NAME = "Ukrainian"          -- the row's name when no Cyrillic font takes (never boxes)
L.FLAG_TOP = { 0, 0x57 / 255, 0xB7 / 255 }
L.FLAG_BOTTOM = { 1, 0xD7 / 255, 0 }

-- The row's name as U.MenuRow does it (UADD/Hooks.lua): our Cyrillic font first, read back; the text through CharFix
-- (a letter our file lacks); no font took, a letter it cannot draw, or not ours as read back: "Ukrainian".
function L.Name(fs)
    local U = UADD
    local ok, took = pcall(U.CyrOnLocked, fs)
    if ok and took and U.IsCyrFont((fs:GetFont())) then
        local s, uses, good = L.NAME, nil, true
        if U.CharFix then s, _, uses = U.CharFix.Fix(L.NAME, (fs:GetFont()), true) end
        for _, u in ipairs(uses or {}) do
            if u[2] == "keep" then good = false end
        end
        if good then
            fs:SetText(s)
            if U.Plain(fs:GetText()) == s then return true end
        end
    end
    fs:SetText(L.EN_NAME)
    return false
end

-- A number read from a frame, or nil when it is none or secret (lesson 98 again: a sum or compare on it throws).
local function Num(v)
    if type(v) ~= "number" or UADD.Secret(v) then return nil end
    return v
end

-- A region's first point offsets (x, y): the last two numbers GetPoint gives, so the short form
-- SetPoint("LEFT", 7, 0) reads the same as the long one.
local function Offs(r)
    if type(r) ~= "table" or type(r.GetPoint) ~= "function" then return end
    local function Last(...)
        local n = select("#", ...)
        local x, y = select(n - 1 > 0 and n - 1 or 1, ...)
        x, y = Num(x), Num(y)
        if n >= 2 and x and y then return x, y end
    end
    return Last(r:GetPoint(1))
end
local function X(r) return (Offs(r)) end
local function Y(r) return select(2, Offs(r)) end

local function Copy(dst, src)                       -- a texture like one of Mastercraft's
    if type(src) ~= "table" or not src.GetObjectType or src:GetObjectType() ~= "Texture" then return false end
    local tex = src:GetTexture()
    if tex == nil then return false end
    dst:SetTexture(tex)
    dst:SetTexCoord(src:GetTexCoord())
    dst:SetVertexColor(src:GetVertexColor())
    dst:SetAlpha(src:GetAlpha())
    local w, h = src:GetSize()
    w, h = Num(w), Num(h)
    if w and h and w > 0 then dst:SetSize(w, h) end
    return true
end

-- Our row under its last one: (the row, the row step), or nil when its rows give no place to put it.
-- scripts: { OnEnter = fn, ... }, set here on the row this file makes (never on a frame of Mastercraft's).
function L.Row(menu, rows, scripts)
    local first, last = rows[1], rows[#rows]
    local y1, y2, yl = Y(rows[1]), Y(rows[2]), Y(last)
    local w, h = first:GetSize()
    w, h = Num(w), Num(h)
    if not (y1 and y2 and yl and w and h and h > 0) then return end
    local step = y1 - y2
    if step <= 0 then return end
    local x = X(first) or 5

    local e = CreateFrame("Button", nil, menu)
    for kind, fn in pairs(scripts or {}) do e:SetScript(kind, fn) end
    e:SetSize(w, h)
    e:SetPoint("TOPLEFT", menu, "TOPLEFT", x, yl - step)
    e.hl = e:CreateTexture(nil, "BACKGROUND")
    if not Copy(e.hl, rawget(first, "hl")) then e.hl:SetColorTexture(1, 0.74, 0.36, 0.22) end
    e.hl:SetAllPoints()
    e.hl:Hide()
    -- the flag: two halves, the size and place of Mastercraft's flags
    local fw, fh, fx = 20, 13, 7
    local flag = rawget(first, "flag")
    if type(flag) == "table" and flag.GetSize then
        local a, b = flag:GetSize()
        a, b = Num(a), Num(b)
        if a and a > 0 and b and b > 0 then fw, fh = a, b end
        fx = X(flag) or fx
    end
    local top = e:CreateTexture(nil, "ARTWORK")
    top:SetColorTexture(L.FLAG_TOP[1], L.FLAG_TOP[2], L.FLAG_TOP[3], 1)
    top:SetSize(fw, fh / 2)
    top:SetPoint("BOTTOMLEFT", e, "LEFT", fx, 0)
    local bottom = e:CreateTexture(nil, "ARTWORK")
    bottom:SetColorTexture(L.FLAG_BOTTOM[1], L.FLAG_BOTTOM[2], L.FLAG_BOTTOM[3], 1)
    bottom:SetSize(fw, fh / 2)
    bottom:SetPoint("TOPLEFT", e, "LEFT", fx, 0)
    e.flag = { top, bottom }
    -- the name, at the place of the others
    e.label = e:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    e.label:SetPoint("LEFT", e, "LEFT", X(first.label) or 35, 0)
    L.Name(e.label)
    -- the tick: a copy of Mastercraft's; without one the colour alone says it is in use
    local tick = rawget(first, "tick")
    local t = e:CreateTexture(nil, "OVERLAY")
    if Copy(t, tick) then
        t:SetPoint("RIGHT", e, "RIGHT", X(tick) or -6, 0)
        e.tick = t
    end
    t:Hide()
    -- a thin line above it, as between Mastercraft's rows
    local sep = menu:CreateTexture(nil, "ARTWORK")
    sep:SetColorTexture(0.6, 0.5, 0.3, 0.35)
    sep:SetHeight(1)
    sep:SetPoint("LEFT", menu, "TOPLEFT", 8, yl - step + 1)
    sep:SetPoint("RIGHT", menu, "TOPRIGHT", -8, yl - step + 1)
    return e, step
end
