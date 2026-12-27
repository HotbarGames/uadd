-- Where each text and widget of the real BetterBlizzFrames stands, worked out from the anchors with the letter widths of the
-- files drawn. M.P: used by the steps in flow_bbf_width.lua.
local M = HARNESS.bbfr
local P = {}
M.P = P

-- ── Where a widget stands: left, bottom, right, top; nil when an anchor is not known ─────────
local memo = {}
local undrawn, grow = {}, 1
P.undrawn = undrawn                               -- what the game does not draw: no place of its own
function P.New() memo = {} return memo end        -- before each measure: a new list of places
function P.Grow(n) grow = n end                   -- each text n times as wide
local function Frac(p)
    local x = p:find("LEFT") and 0 or p:find("RIGHT") and 1 or 0.5
    local y = p:find("BOTTOM") and 0 or p:find("TOP") and 1 or 0.5
    return x, y
end
local function Scale(w, root)
    local s = 1
    for _ = 1, 40 do
        if type(w) ~= "table" or w == root then break end
        s = s * (rawget(w, "bbfScale") or 1)
        w = w:GetParent()
    end
    return s
end
-- Sizes the game gives and the addon does not set (the harness has no templates): a settings page fills the canvas of the
-- Settings window (920 x 724, less its list and edges), and the height of a template's widget.
local PAGE = { 665, 602 }
local HIGH = { DropdownButton = 25, Button = 22, Slider = 17 }
-- The client draws a dropdown's own words between its left edge and its arrow, and cuts the rest: they never reach a
-- neighbour (too long for that is a cut). One made as big as the old menus (32 high) has empty edges of 17 and 16.
local function DropRoom(b)
    local old = rawget(b, "__h") == 32
    return (old and 17 or 0) + 8, (old and 16 or 0) + 24
end
local function DropText(w) local p = w:GetParent() return p and p:GetObjectType() == "DropdownButton" and rawget(p, "Text") == w and p end
local function IsTitle(w)                         -- the game's title bar: its words stand in the middle of the window's top
    local p = w:GetObjectType() == "FontString" and w:GetParent()
    return p and rawget(p, "TitleText") == w and p:GetParent() or false
end
local function Rect(w, root, d)
    if memo[w] ~= nil then return memo[w] or nil end
    if type(w) == "table" and not w.GetPoint then return nil end
    local bar = w ~= root and w.GetParent and IsTitle(w)
    if bar then
        local r = Rect(bar, root, d + 1)
        local half = w:GetStringWidth() * grow * Scale(bar, root) / 2
        memo[w] = r and { (r[1] + r[3]) / 2 - half, r[4] - 20, (r[1] + r[3]) / 2 + half, r[4] - 4 } or false
        return memo[w] or nil
    end
    if w == root then
        local wide, high = w:GetWidth() or 0, w:GetHeight() or 0
        if wide <= 0 and high <= 0 then wide, high = PAGE[1], PAGE[2] end
        memo[w] = { 0, -high, wide, 0 }
        return memo[w]
    end
    local drop = w.GetParent and w:GetObjectType() == "FontString" and DropText(w)
    if drop then
        local r = Rect(drop, root, d + 1)
        if not r then undrawn[w] = undrawn[drop] memo[w] = false return nil end
        local s, a, b = Scale(drop, root), DropRoom(drop)
        local mid, half = (r[2] + r[4]) / 2, w:GetStringHeight() * s / 2
        local l = r[1] + a * s
        memo[w] = { l, mid - half, math.max(l, math.min(r[3] - b * s, l + w:GetStringWidth() * grow * s)), mid + half }
        return memo[w]
    end
    if w == UIParent or not w:GetParent() then
        memo[w] = { 0, -1080, 1920, 0 }
        return memo[w]
    end
    memo[w] = false
    if d > 180 then return nil end                 -- its pages hang each setting under the one above it
    local all = rawget(w, "bbfAll")
    if all then
        local r = Rect(all, root, d + 1)
        memo[w] = r or false
        return r
    end
    local text = w:GetObjectType() == "FontString"
    local wide, high = rawget(w, "__w"), rawget(w, "__h")
    if text then
        if type(wide) ~= "number" or wide <= 0 then wide = w:GetStringWidth() * grow end
        high = w:GetStringHeight()
    elseif type(wide) == "number" and wide > 0 and (tonumber(high) or 0) <= 0 then
        high = HIGH[w:GetObjectType()]
    end
    local size = Scale(w, root)
    wide, high = (tonumber(wide) or 0) * size, (tonumber(high) or 0) * size
    local xs, ys = {}, {}
    local num = w.GetNumPoints and w:GetNumPoints() or 1
    local bare = num == 0 and (text and (w:GetParent().GetNormalFontObject and "CENTER") or not text and w:GetObjectType() == "Frame" and "TOPLEFT")
    if num == 0 and not bare then undrawn[w] = true return nil end           -- no place: the game does not draw it
    for i = 1, math.max(num, 1) do
        local p, rel, rp, x, y = w:GetPoint(i)
        if bare then p, rel, rp, x, y = bare, nil, bare, 0, 0 end    -- a button's own label; a scroll frame's content
        if type(p) ~= "string" then p, rel, rp, x, y = "TOPLEFT", nil, "TOPLEFT", 0, 0 end   -- a scroll frame's content
        if type(rel) == "string" then rel = rawget(_G, rel) end
        local on = type(rel) == "table" and rel or w:GetParent()
        local r = Rect(on, root, d + 1)
        if not r then undrawn[w] = undrawn[on] return nil end
        local fx, fy = Frac(p)
        local gx, gy = Frac(type(rp) == "string" and rp or p)
        xs[#xs + 1] = { fx, r[1] + (r[3] - r[1]) * gx + (tonumber(x) or 0) * size }
        ys[#ys + 1] = { fy, r[2] + (r[4] - r[2]) * gy + (tonumber(y) or 0) * size }
    end
    if #xs == 0 then return nil end
    local function Span(list, size)
        for i = 2, #list do
            if list[i][1] ~= list[1][1] then
                local a, b = list[1], list[i]
                if a[1] > b[1] then a, b = b, a end
                if a[1] == 0 and b[1] == 1 then return a[2], b[2] end
            end
        end
        local lo = list[1][2] - list[1][1] * size
        return lo, lo + size
    end
    local l, rr = Span(xs, wide)
    local b, t = Span(ys, high)
    memo[w] = { l, b, rr, t }
    return memo[w]
end

function P.Shown(w, root)
    for _ = 1, 40 do
        if w == root then return true end
        if type(w) ~= "table" or not w:IsShown() then return false end
        w = w:GetParent()
    end
    return false
end
P.SOLID = { CheckButton = true, Button = true, DropdownButton = true, EditBox = true, Slider = true }
function P.Typing(f)               -- a slider's typing box: hidden until a right click on it, then it covers the slider
    local p = f:GetObjectType() == "EditBox" and f:GetParent()
    return p and p:GetObjectType() == "Slider" or false
end
local function Scroll(w) for _ = 1, 40 do if type(w) ~= "table" then return nil end if w:GetObjectType() == "ScrollFrame" then return w end w = w:GetParent() end end
-- What stands in a scroll area is cut at its edge: it never reaches what stands outside that area (above or below it).
function P.Apart(fs, o, a, b, root)
    local s, z = Scroll(fs), Scroll(o)
    if s == z then return false end
    for _, x in ipairs({ { s, b }, { z, a } }) do
        local r = x[1] and Rect(x[1], root, 0)
        if r and math.min(r[4], x[2][4]) - math.max(r[2], x[2][2]) <= 4 then return true end
    end
    return false
end
function P.Under(a, b) for _ = 1, 40 do if a == b then return true end if type(a) ~= "table" then return false end a = a:GetParent() end end
-- A button's own words are drawn inside it and cut at its edges: too long for that is a cut, and the button is a neighbour.
local function InButton(fs)
    local p = fs:GetObjectType() == "FontString" and fs:GetParent()
    return p and p:GetObjectType() == "Button" and (rawget(p, "Text") == fs or p.GetFontString and p:GetFontString() == fs)
        and (rawget(p, "__w") or 0) > 0 or false
end
-- Past the edge: how far each text and widget stands outside what is seen: its scroll area, else its window (a title: 24 in
-- from each side, for the close button). Where the addon's own English reaches further, that far is seen too.
function P.Past(p, root)
    local lim, past = {}, {}
    local function Of(w) return IsTitle(w) and "title" or Scroll(w) or root end
    for _, w in ipairs(p.others) do
        local s, e = Of(w), p.enAt[w]
        local r = p.enAt[s == "title" and root or s]
        if r and not lim[s] then
            local by = s == "title" and -24 or s == root and (root:GetWidth() or 0) <= 0 and 22 or 0     -- a page: to the border
            lim[s] = { r[1] - by, r[3] + by }
        end
        if e and lim[s] then lim[s] = { math.min(lim[s][1], e[1]), math.max(lim[s][2], e[3]) } end
    end
    for _, w in ipairs(p.others) do
        local a, l = p.at[w], lim[Of(w)]
        if a and l and not InButton(w) then past[w] = math.max(a[3] - l[2], l[1] - a[1]) end
    end
    return past
end
P.Rect, P.DropRoom, P.InButton = Rect, DropRoom, InButton
