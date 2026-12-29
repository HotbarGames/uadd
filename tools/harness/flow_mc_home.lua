-- For flow_mc_home.py: Mastercraft's real start page (its pinned Tabs/CraftersHome.lua, run as Mastercraft's own file)
-- on a small stand-in for what it lends: STUB below runs as a file of Mastercraft too. Every English text comes from
-- the flow. T.snap gives what the page shows, T.layout the faults of its layout at the widths now drawn.
local H = HARNESS
local T = {}
H.mcHome = T

local STUB = [=[
local _, ns = ...
local FONT, NOTO = "Fonts\\FRIZQT__.TTF", "Interface\\AddOns\\Mastercraft\\media\\NotoSans-Regular.ttf"
local GOLD = { 1, 0.8, 0.3 }
ns.C, ns.MEDIA = { text = GOLD, muted = GOLD, gold = GOLD }, "Interface\\AddOns\\Mastercraft\\media\\"
ns.CraftersDOT = { open = GOLD, busy = GOLD, off = GOLD, seen = GOLD }
ns.said = {}                                          -- each text the page asks its language table for
function ns.L(s) ns.said[s] = true return s end
function ns.Lang() return "en" end
function ns.IsWow() return true end
local function None() end
ns.Listen, ns.On, ns.Click, ns.SafeFocus = None, None, None, None
function ns.TipText(tip, s) tip:AddLine(ns.L(s)) end
function ns.TipLineRaw(tip, s) tip:AddLine(s) end
ns.TipTextRaw = ns.TipLineRaw
local function Slice(parent)
    local s = { parts = {} }
    for _, k in ipairs({ "l", "m", "r" }) do
        local t = parent:CreateTexture()
        t.mcCoords = { 0, 1, 0, 1 }
        s.parts[k] = t
    end
    function s:SetVertexColor() end
    function s:Show() self.shown = true end
    function s:Hide() self.shown = false end
    return s
end
ns.UI = { ThreeSlice = Slice, NineSlice = Slice }
-- the shape of its raw string: its own SetText and SetFont, another font while the text is Cyrillic
function ns.RawText(parent, size, _, flags)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, flags or "")
    local set, setFont = fs.SetText, fs.SetFont
    local base = { FONT, size, flags or "" }
    function fs:SetFont(path, s, fl)
        base = { path, s, fl }
        return setFont(self, self.mcScript or path, s, fl)
    end
    function fs:SetText(text)
        local need = type(text) == "string" and text:find("[\208-\210]") and NOTO or nil
        if need then
            if self.mcScript ~= need then setFont(self, need, base[2], base[3]) end
            self.mcScript = need
        elseif self.mcScript then
            self.mcScript = nil
            setFont(self, base[1], base[2], base[3])
        end
        return set(self, text)
    end
    fs:SetWordWrap(false)
    return fs
end

-- The tab (Tabs/Crafters.lua): the older page's strings the new one reads with GetText, then its data (FillHub).
function ns.MakeTab(D)
    local c = CreateFrame("Frame", nil, MastercraftFrame)
    c:SetSize(700, 540)
    c:SetPoint("TOPLEFT")
    local content = CreateFrame("Frame", nil, CreateFrame("Frame", nil, c))
    local hub = CreateFrame("Frame", nil, content)
    hub:Hide()
    local hp = CreateFrame("Frame", nil, hub)
    hp.cls = hp:CreateTexture()
    hp.name, hp.profs, hp.note = ns.RawText(hp, 14), ns.RawText(hp, 11), ns.RawText(hp, 10)
    hp.st = MastercraftStandIn.Text(hp, "home:st", 10)
    local tile = CreateFrame("Frame", nil, hub)
    tile.num, tile.l1, tile.l2, tile.emptyText = ns.RawText(tile, 22), ns.RawText(tile, 11), ns.RawText(tile, 10), D.nobody
    local tc = CreateFrame("Frame", nil, hub)
    tc.empty = MastercraftStandIn.Text(tc, "home:top", 11)
    local cells = {}
    for i = 1, 4 do cells[i] = CreateFrame("Button", nil, hub) cells[i].prof = ns.RawText(cells[i], 11) end
    c.hubProfile, c.tiles, c.topCard, c.shop, c.orders = hp, { tile }, tc, {}, {}
    local function Red(n) local f = CreateFrame("Frame", nil, hub) f:SetSize(18, 18) f.n = ns.RawText(f, 10) f.n:SetText(n) return f end
    c.bar = { count = Red("2"), ocount = Red("5") }
    c.profBar = { cells = {} }
    for i = 1, 3 do c.profBar.cells[i] = CreateFrame("Button", nil, hub) c.profBar.cells[i].n = i * 700 end
    function c:Go() end
    c.D, c.fills = D, 0
    function c:FillHub()
        local d = self.D
        self.fills = self.fills + 1
        hp.name:SetText(d.name) hp.st:SetText(d.status) hp.profs:SetText(d.line) hp.note:SetText(d.note)
        tile.l1:SetText("|cff8c8c8c" .. ns.L(d.nobody) .. "|r")
        tc.empty:SetText(d.topEmpty)
        local out = { w = 640, h = 520, server = d.server, col = GOLD, dot = GOLD, state = "open", name = hp.name:GetText(),
            status = ns.L(hp.st:GetText() or ""), line = hp.profs:GetText(), note = hp.note:GetText(),
            online = { n = d.n, avail = d.avail, busy = d.busy, zone = d.zone, empty = tile.l1:GetText() },
            orders = { n = #d.orders, rows = d.orders, empty = d.ordersEmpty }, favs = d.favs,
            asks = { n = #d.asks, rows = d.asks, empty = d.asksEmpty },
            top = { rows = d.top, empty = tc.empty:GetText() }, watch = { rows = {}, empty = d.watchEmpty } }
        for i, x in ipairs(d.watch) do
            cells[i].prof:SetText(ns.L(x.right))
            out.watch.rows[i] = { name = x.name, right = cells[i].prof:GetText(), old = cells[i], state = "open" }
        end
        self.home:Show()
        self.home:Fill(out)
    end
    c.home = ns.CraftersHome.New(c, content, { order = { "a", "b", "c" }, ICON = {}, find = CreateFrame("EditBox", nil, hub) })
    hooksecurefunc(c.home, "Fill", function() c.home.fills = (c.home.fills or 0) + 1 end)
    return c
end
]=]

local c                                                -- the tab
local function NS() return H.nsFor("Mastercraft") end

-- The page's file run, its tab made and filled once (D: the flow's Lua table, as source).
function T.build(code, data)
    H.runFile("Mastercraft", "HomeStub.lua", STUB)
    H.runFile("Mastercraft", "Tabs/CraftersHome.lua", code)
    H.runFile("Mastercraft", "HomeTab.lua", "local _, ns = ... ns.tab = ns.MakeTab(" .. data .. ") ns.tab:FillHub()")
    c = NS().tab
    return c ~= nil and c.home ~= nil
end
function T.fill(data)                                  -- a refresh with other data, by Mastercraft's own code
    H.runFile("Mastercraft", "HomeTab.lua", "local _, ns = ... ns.tab.D = " .. data .. " ns.tab:FillHub()")
end
function T.fills() return c.home.fills or 0 end
-- The tab shown or hidden: the client runs the page's own OnShow then, the harness only the tab's.
function T.show(v) if v then c:Show() c.home:Show() else c:Hide() end end
function T.orders(right)                               -- an offer comes between two fills (its H:Orders)
    c.home:Orders({ n = 1, rows = { { name = "Wobbly Gizmo", right = right, gold = true } } })
end

-- Every font string of the page by its place ("bar.req.label"), shown ones only.
local SKIP = { icon = true, skin = true, lit = true, old = true, band = true, hl = true, rim = true, parts = true }
local function Strings()
    local out, seen = {}, {}
    local function In(t, path, depth)
        if seen[t] or depth > 6 then return end
        seen[t] = true
        for k, v in pairs(t) do
            if type(v) == "table" and not SKIP[k] and not (type(k) == "string" and k:find("^__")) and k ~= 0 then
                local at = path == "" and tostring(k) or path .. "." .. tostring(k)
                if rawget(v, "__type") == "FontString" then
                    if v:IsVisible() and (v:GetText() or "") ~= "" then out[at] = v end
                else In(v, at, depth + 1) end
            end
        end
    end
    for _, k in ipairs({ "bar", "me", "find", "online", "orders", "asks", "favs", "profs", "top", "watch" }) do
        if c.home[k] then In(c.home[k], k, 1) end
    end
    return out
end
-- One line a string: place, text, font file, size, our font?, box?
function T.snap()
    local out = {}
    for at, fs in pairs(Strings()) do
        local p, s = fs:GetFont()
        out[#out + 1] = table.concat({ at, fs:GetText(), tostring(p), tostring(s),
            UADD.IsCyrFont(p) and "cyr" or "own", tostring(H.boxGlyph(fs) or "") }, "\1")
    end
    return table.concat(out, "\2")
end
function T.old()                                       -- the older page's profile line, and its box
    local fs = c.hubProfile.profs
    return fs:GetText() .. "\1" .. tostring(H.boxGlyph(fs) or "")
end
function T.raw() return rawget(c.home.me.line, "mcRaw") or "" end    -- the English our module keeps for that line
function T.said() local out = {} for s in pairs(NS().said) do out[#out + 1] = s end return table.concat(out, "\2") end

local function NW(fs) return fs:GetUnboundedStringWidth() end
-- The sizes the page made from its words: the same as a page never touched has, once our words are gone.
function T.sizes()
    local h, out = c.home, {}
    for _, b in ipairs({ h.bar.req, h.bar.shop, h.bar.orders, h.favs.add, h.me.pill }) do
        out[#out + 1] = tostring(b:GetWidth()) .. "/" .. tostring(b.icon and select(4, b.icon:GetPoint()) or "")
    end
    return table.concat(out, " ")
end
function T.width(name) return c.home.bar[name]:GetWidth() end
-- What is cut, off its middle or on its neighbour with the words now drawn; "" when all is right.
function T.layout()
    local h, bad = c.home, {}
    local function Bad(what, ...) bad[#bad + 1] = what .. "=" .. table.concat({ ... }, "/") end
    for k, b in pairs({ req = h.bar.req, shop = h.bar.shop, orders = h.bar.orders, add = h.favs.add }) do
        if b:IsVisible() then
            local iw, tw, w = b.icon:GetWidth(), math.ceil(NW(b.label)), b:GetWidth()
            if w < iw + 7 + tw + 26 then Bad("button " .. k, w, tw) end
            if select(4, b.icon:GetPoint()) ~= math.floor((w - iw - 7 - tw) / 2) then Bad("middle " .. k, w, tw) end
        end
    end
    local pill = h.me.pill
    if pill:GetWidth() ~= 29 + math.ceil(NW(pill.t)) then Bad("pill", pill:GetWidth(), NW(pill.t)) end
    local left = 3 + NW(h.bar.title) + 18 + NW(h.bar.server)
    local right = 640 - h.bar.req:GetWidth() - 9 - h.bar.shop:GetWidth() - (h.bar.orders:IsShown() and 9 + h.bar.orders:GetWidth() or 0)
    if left > right then Bad("bar", left, right) end
    for at, fs in pairs(Strings()) do
        local w = rawget(fs, "__w")
        if type(w) == "number" and w > 0 then
            local lines = fs:CanWordWrap() and (at:find("empty$") and 3 or 2) or 1
            if NW(fs) > w * lines + 0.5 then Bad("cut " .. at, NW(fs), w, lines) end
        end
    end
    table.sort(bad)
    return table.concat(bad, "; ")
end

-- The tooltip of the profile card, line by line.
function T.tip()
    local me = c.home.me
    me:GetScript("OnEnter")(me)
    local out = {}
    for i = 1, GameTooltip:NumLines() do out[i] = _G["GameTooltipTextLeft" .. i]:GetText() or "" end
    me:GetScript("OnLeave")(me)
    return table.concat(out, "\2")
end

-- The hold key's and off's own call (S.Sync) in a fight, then the fight over: the page's fills in each.
function T.fight()
    local S, was = H.ns.UADD_Mastercraft.Screen, T.fills()
    H.combat = true
    S.Sync() S.Sync()
    local during = T.fills() - was
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    H.mc.wait(2.5)                                     -- U.AfterCombat looks once a second
    return during, T.fills() - was
end
-- Fills of the page while n strings change on frames that are not the page's.
function T.others(n)
    local was = T.fills()
    for i = 1, n do
        local f = CreateFrame("Frame", nil, MastercraftFrame)
        f.server, f.title = NS().RawText(f, 10), NS().RawText(f, 10)
        f.title:SetText("Wobbly " .. i)
    end
    H.pump(5)
    return T.fills() - was
end
