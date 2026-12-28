-- Steps on places of the real BetterBlizzFrames (flow_bbf_real.py): where each text stands with ours and with the English
-- (held key; the places: flow_bbf_place.lua), what the module moves.
local H, M = HARNESS, HARNESS.bbfr
local R, Res, P = M.R, M.Res, M.P
local Rect, Shown, Under, Apart, InButton = P.Rect, P.Shown, P.Under, P.Apart, P.InButton

-- What is left of ours too long for its place (by a harness estimate of the letter widths): never more than this.
-- Over: 3 on Advanced (the third absorb column ends 10-13 px further right than the English; a label over it by 4), 1 on
-- General (4 px), 2 of 2 px.
-- Cut: 3 empty menus of two font windows (30-33 px, only until a value is picked), 7 reset buttons (half a pixel a side).
local KNOWN_OVER, KNOWN_CUT = 6, 10

-- { [text][other] = pixels }, { [text] = pixels over its button }, the places of one page; a widget our longer words pushed
-- onto another widget is a pair too.
local function Page(root, texts, others)
    local at = P.New()
    local over, room = {}, {}
    for i, w in ipairs(others) do
        if w:GetObjectType() ~= "FontString" then
            local a = Rect(w, root, 0)
            local box = w:GetObjectType() == "CheckButton"
            over[w] = a and {} or nil
            for j = i + 1, a and #others or 0 do
                local o = others[j]
                local b = o:GetObjectType() ~= "FontString" and not Under(w, o) and not Under(o, w) and Rect(o, root, 0)
                -- two boxes: only side by side; the addon's rows are closer than a box is high, so each covers the next row's
                local apart = b and box and o:GetObjectType() == "CheckButton" and math.abs(a[2] + a[4] - b[2] - b[4]) / 2 > 10
                if b and not apart and math.min(a[4], b[4]) - math.max(a[2], b[2]) > 4 and not Apart(w, o, a, b, root) then
                    local x = math.min(a[3], b[3]) - math.max(a[1], b[1])
                    if x > 0 then over[w][o] = x end
                end
            end
        end
    end
    for _, fs in ipairs(texts) do
        local a = Rect(fs, root, 0)
        if a then
            over[fs] = {}
            for _, o in ipairs(others) do
                local b = o ~= fs and not InButton(fs) and not InButton(o) and not Under(fs, o) and not Under(o, fs:GetParent()) and Rect(o, root, 0)
                if b and math.min(a[4], b[4]) - math.max(a[2], b[2]) > 4 and not Apart(fs, o, a, b, root) then
                    -- a checkbox's picture has an empty rim, about 3 of 23 on each side
                    local rim = o:GetObjectType() == "CheckButton" and (b[3] - b[1]) * 0.13 or 0
                    local x = math.min(a[3], b[3] - rim) - math.max(a[1], b[1] + rim)
                    if x > 0 then over[fs][o] = x end
                end
            end
            local p = fs:GetParent()
            local kind = p and p:GetObjectType()
            local w = p and rawget(p, "__w")
            if (kind == "Button" or kind == "DropdownButton") and type(w) == "number" and w > 0 then
                local a, b = 2, 2
                if kind == "DropdownButton" then a, b = P.DropRoom(p) end
                room[fs] = fs:GetStringWidth() - (w - a - b)       -- over the button, or a dropdown's arrow
            end
        end
    end
    return over, room, at
end

R.layout = function()
    local out, pages, all, hidden = {}, {}, 0, 0
    for _, root in ipairs(M.ns.Screen.Roots()) do
        local texts, others = {}, {}
        M.each(function(fs)
            if not (fs:GetText() or ""):find("%S") then return end
            all = all + 1
            if Shown(fs, root) then texts[#texts + 1] = fs others[#others + 1] = fs else hidden = hidden + 1 end
        end, { root })
        local function Go(f, d)
            if d > 40 then return end
            if P.SOLID[f:GetObjectType()] and Shown(f, root) and not P.Typing(f) then others[#others + 1] = f end
            for _, k in ipairs(M.U.Children(f)) do Go(k, d + 1) end
        end
        Go(root, 0)
        pages[#pages + 1] = { root = root, texts = texts, others = others }
    end
    for _, p in ipairs(pages) do
        p.uk = {}
        for _, fs in ipairs(p.texts) do p.uk[fs] = fs:GetText() end
        p.over, p.room, p.at = Page(p.root, p.texts, p.others)
    end
    local bare = 0
    for _, p in ipairs(pages) do for _, fs in ipairs(p.texts) do if P.undrawn[fs] then bare = bare + 1 end end end
    hidden = hidden + bare
    P.Grow(3)                                      -- the measure must see it when every text is three times as wide
    local seen3 = 0
    for _, p in ipairs(pages) do
        for fs, list in pairs((Page(p.root, p.texts, p.others))) do
            for o, x in pairs(list) do if x > (p.over[fs] and p.over[fs][o] or 0) + 2 then seen3 = seen3 + 1 end end
        end
    end
    P.Grow(1)
    Res(out, "the measure sees overlaps when each text is made 3 times as wide", seen3 > 100, seen3)
    M.key(true) M.wait(1)
    local still = 0
    for _, p in ipairs(pages) do for _, fs in ipairs(p.texts) do if M.Cyr(fs:GetText()) then still = still + 1 end end end
    Res(out, "the English it is compared with is English", still == 0 and UADD.originalShown == true, still)
    for _, p in ipairs(pages) do p.enOver, p.enRoom, p.enAt = Page(p.root, p.texts, p.others) end
    M.key(false) M.wait(1)
    local hit, cut, n, seen = {}, {}, 0, {}
    for i, p in ipairs(pages) do
        local name = (p.root.GetName and p.root:GetName()) or rawget(p.root, "name") or ("root " .. i)
        local function Name(o)
            if o == "edge" then return "the edge" end
            return p.uk[o] or o:GetObjectType() .. " " .. tostring(rawget(o, "Text") and o.Text:GetText() or "")
        end
        for w, x in pairs(P.Past(p, p.root)) do p.over[w] = p.over[w] or {} p.over[w].edge = x end
        for fs, list in pairs(p.over) do
            if p.uk[fs] then n = n + 1 end
            for o, x in pairs(list) do
                local was = p.enOver[fs] and p.enOver[fs][o] or 0
                local key = Name(fs) .. "\1" .. (o == "edge" and tostring(p.root) or tostring(o))
                local e, w = p.enAt[fs], p.at[fs]          -- from end to end on it, in English too: the addon's lines touch
                local whole = o ~= "edge" and p.uk[fs] and e and was >= e[3] - e[1] - 1 and x >= w[3] - w[1] - 1
                if x > was + 2 and not whole and not seen[key] then
                    seen[key] = true
                    local a, b = p.at[fs], p.at[o] or { 0, 0, 0, 0 }
                    hit[#hit + 1] = ("%03d px %s >< %s <%s> %.0f..%.0f / %.0f..%.0f y %.0f %.0f"):format(x - was, Name(fs), Name(o),
                        M.Bare(tostring(name)), a[1], a[3], b[1], b[3], a[2], b[2])
                end
            end
            local over, was = p.room[fs], p.enRoom[fs]
            if over and over > 0 and over > math.max(was or 0, 0) + 2 then
                cut[#cut + 1] = ("%03d px <%s> %s"):format(over, M.Bare(tostring(name)), p.uk[fs])
            end
        end
    end
    local function Down(a, b) return a > b end
    table.sort(hit, Down) table.sort(cut, Down)
    M.hits, M.cuts = hit, cut
    Res(out, "every text has a place that can be measured", n > 1000 and #pages > 50 and n > (all - hidden) * 0.9 and bare == 0,   -- never an empty measure
        n .. " of " .. (all - hidden) .. " texts that show (" .. hidden .. " more are hidden, " .. bare .. " of them have no place)")
    Res(out, "KNOWN GAP, no more than " .. KNOWN_OVER .. " texts run over a neighbour more than the English", #hit <= KNOWN_OVER, #hit .. ": " .. M.list(hit, 40))
    Res(out, "KNOWN GAP, no more than " .. KNOWN_CUT .. " buttons or dropdowns cut our words more than the English", #cut <= KNOWN_CUT, #cut .. ": " .. M.list(cut, 40))
    return out
end

-- The icon's button (37 wide) and the row of two-high columns (its first box at -5; gui.lua 13119, 11231), on, held and off.
-- rows: { a column's upper box, the next column's }; below: box -> the one right under it.
local function Moved(out, rows, below)
    local first = rows[1] and rows[1][1]
    for _, r in ipairs(rows) do if r[2] == first then first = rows[2][1] end end
    local function X() return first and select(4, first:GetPoint(1)) or 0 end
    local b = ChangeIconButton
    local word = b:GetFontString()
    local at, wide = X(), b:GetWidth()
    Res(out, "the row of columns starts further left, not over its frame", #rows == 2 and at < -5 and at >= -15, #rows .. " columns, x " .. at)
    Res(out, "the icon's button holds our word", M.Cyr(word:GetText()) and word:GetStringWidth() + 6 <= wide,
        word:GetText() .. (" %.0f in %.0f"):format(word:GetStringWidth(), wide))
    M.key(true) M.wait(1)
    Res(out, "held: the icon's button is the addon's own", not M.Cyr(word:GetText()) and b:GetWidth() == 37, b:GetWidth())
    M.key(false) M.wait(1)
    M.uadd("off") M.wait(1)
    local bad = {}
    if b:GetWidth() ~= 37 then bad[#bad + 1] = "button " .. b:GetWidth() end
    if X() ~= -5 then bad[#bad + 1] = "row at " .. X() end
    for _, r in ipairs(rows) do                            -- the addon's own gap: the longer English of the two, in its font
        local x, own = select(4, r[2]:GetPoint(1)), math.max(r[1].Text:GetStringWidth(), below[r[1]].Text:GetStringWidth())
        if math.abs(x - own) > 0.6 then bad[#bad + 1] = ("%s: gap %.1f, own %.1f"):format(r[1].Text:GetText(), x, own) end
    end
    Res(out, "off: the button and the row are as the addon made them", #bad == 0, M.list(bad))
    M.uadd("on") M.wait(3)
    Res(out, "on again: both fit ours again", b:GetWidth() == wide and math.abs(X() - at) < 0.6, b:GetWidth() .. ", x " .. X())
end

-- The measured places (gui.lua 11940, 11239/11247, 13119, 5402/5404), each found by what the addon made there.
R.measured = function()
    local out, centred, off, beside, close, rows, below = {}, 0, {}, 0, {}, {}, {}
    for _, f in ipairs(M.all()) do
        local p, rel, rp, x = f:GetPoint(1)
        if f:GetObjectType() == "CheckButton" and p == "TOPLEFT" and rp == "BOTTOMLEFT" and x == 0 then below[rel] = f end
    end
    for _, f in ipairs(M.all()) do
        if type(rawget(f, "widgets")) == "table" and rawget(f, "Add") then
            for _, box in ipairs(f.widgets) do
                local p, rel, rp, x = box:GetPoint(1)
                if box:GetObjectType() == "CheckButton" and p == "TOPLEFT" and rel == f and rp == "TOP" then
                    centred = centred + 1
                    local mid = x + (box:GetWidth() + box.Text:GetStringWidth()) / 2
                    if math.abs(mid - 2) > 1 then off[#off + 1] = box.Text:GetText() .. " " .. mid end
                end
            end
        end
        if f:GetObjectType() == "CheckButton" and rawget(f, "Text") then
            local p, rel, rp, x = f:GetPoint(1)
            if p == "LEFT" and rp == "RIGHT" and type(rel) == "table" and rel ~= f and rel.GetObjectType
                and rel:GetObjectType() == "CheckButton" and rawget(rel, "Text") and (x or 0) >= 10 then
                beside = beside + 1
                local two = below[rel] and below[f]       -- a second one under each: its words run at the box under f
                for _, box in ipairs({ rel, two and below[rel] or nil }) do
                    if box.Text:GetStringWidth() > x + (two and 3.1 or 1) then close[#close + 1] = box.Text:GetText() .. " " .. x end   -- 3: a box's empty rim
                end
                if two then
                    rows[#rows + 1] = { rel, f }          -- and no closer than it must: the row fills its frame
                    if x > math.max(rel.Text:GetStringWidth(), below[rel].Text:GetStringWidth()) - 2.9 then close[#close + 1] = "loose " .. x end
                end
            end
        end
    end
    Res(out, "checkboxes the addon centred stand centred on our words", centred > 0 and #off == 0, centred .. "; off: " .. M.list(off))
    Res(out, "a checkbox beside another one's words stands after ours", beside > 1 and #close == 0, beside .. "; under: " .. M.list(close))
    Moved(out, rows, below)
    local w = rawget(_G, "BBFIconTweaksWindow")
    local lab, tight, drop, at = 0, {}, {}, {}
    local function Find(f, d)
        if d > 4 then return end
        if type(rawget(f, "LabelText")) == "table" then drop[#drop + 1] = f end
        for _, k in ipairs(M.U.Children(f)) do Find(k, d + 1) end
    end
    if w then Find(w.levelOptions, 0) end
    P.New()
    for i, f in ipairs(drop) do
        local a = Rect(f.LabelText, w, 0)
        if a then
            lab = lab + 1
            at[#at + 1] = ("%s %.0f..%.0f"):format(f.LabelText:GetText(), a[1], a[3])
            local left = i == 1 and 4 or (Rect(drop[1], w, 0) or a)[3]      -- the window's edge, or the menu before it
            if a[1] < left then tight[#tight + 1] = f.LabelText:GetText() .. (" starts at %.0f, room from %.0f"):format(a[1], left) end
        end
    end
    Res(out, "the two level text labels stand in the window and beside each other", lab == 2 and #tight == 0,
        table.concat(at, ", ") .. "; no room: " .. M.list(tight))
    return out
end
