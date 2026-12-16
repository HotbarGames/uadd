-- Step 24 of flow_ofa.py (a game whose glyph tables measure, lesson 5): OneForAll's small windows outside its main
-- one (UADD_OneForAll/Cards.lua; lessons 5, 9, 20, 31, 56), each label built as the pinned 6.7.1 code builds it
-- (lesson 60; 6.8.0 the same lines, about 20 lower):
--   QoL.lua:1126        CARD_W 270, ICON 46: a card 270 wide in the frame "OneForAllBuffReminder"
--   QoL.lua:1224-1226   c.title (GameFontNormalLarge) and c.sub (GameFontHighlight), no width of their own
--   QoL.lua:1460        c.spell = name; c.title:SetText(weapon(name) or name): a weapon key "<item>@mh" shows the item
--   QoL.lua:1148-1155   c.sub of a weapon card: pre .. L["run out"] .. extra, or pre .. L["Running out"] ..
--                       "  |cffffd100m:ss|r" .. extra; pre "Main hand  ", extra "  |cff9d9d9d<n charges>|r" and
--                       "  |cffff6040none in bags|r"
--   QoL.lua:3029-3033   a loot feed entry: e.text, 226 wide (FEED_W - 34), one line; QoL.lua:3127 name .. " " .. rank
--   Flights.lua:173-174 bar.dest, one line; :225 bar.dest:SetText(short(f.to)); :239 bar.dest:SetWidth(room)
--   Flights.lua:175-176, 229-235 bar.next ("Next: <stop in white>", "Landing at <stop>", the zone); :192-196 its tooltip
-- All parts known: whole Ukrainian in our font; one unknown, or ours too wide: whole English. The same name on a
-- label that is not that field stays English. Held, off: the English; on again: ours.
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local Plain, CyrFont, Res, Key, Uadd = h.Plain, h.CyrFont, h.Res, h.Key, h.Uadd

R.cards = function()
    local out = {}
    M.inject()
    local ns = H.ns.UADD_OneForAll
    local A = UADD.UALL
    local spell, item, zone = A.Spell, A.Item, A.Zone
    local LONG = string.rep("Довжелезне ", 9) .. "заклинання"
    local SPELLS = { ["Plonk Shield"] = "Щит плонку", ["Wobble Ward"] = LONG }
    A.Spell = function(n) return SPELLS[n] end
    A.Item = function(n) if n == "Sprocket Oil" then return "Олія зубчика" end return nil end
    -- a stop the sources know only as its area, "The <stop>" (the Zone route, or only UALL Forever's UI words: Text)
    local ZONES = { ["Plonk Point"] = "Мис плонку", ["Wobble Point"] = LONG, ["The Sprocket Cross"] = "Хрест зубчиків",
        ["The Wobble Wastes"] = "Хиткі пустки" }
    local text = A.Text
    A.Zone = function(n) return ZONES[n] end
    A.Text = function(n) if n == "The Gizmo Rest" then return "Привал гізмо" end return nil end
    ns.Words.Forget()
    local function O(en) return ns.OFA[Key(en)] end
    local mh = O("main hand")
    local MH = UADD.UpperUk(mh:sub(1, 2)) .. mh:sub(3)
    local OH = UADD.UpperUk(O("off hand"):sub(1, 2)) .. O("off hand"):sub(3)
    -- its weapon line as one sentence (the owner's shot, 2026-12-16: «Основна рука  сплив»): «<Рука>: <стан>», the
    -- state's first letter small (А-Я only here: our "Running out" starts with one of them)
    local run = O("Running out")
    local b2 = run:byte(2)
    run = (b2 >= 144 and b2 <= 159 and "\208" .. string.char(b2 + 32) or "\209" .. string.char(b2 - 32)) .. run:sub(3)
    local charges = ns.Words.Translate("5 charges")
    local GREY, RED, GOLD = "|cff9d9d9d", "|cffff6040", "|cffffd100"

    local holder = CreateFrame("Frame", "OneForAllBuffReminder", UIParent)
    holder:SetSize(270, 300)
    local function Card(key, title, sub)
        local c = CreateFrame("Frame", nil, holder)
        c:SetSize(270, 64)
        c.spell = key
        c.title = c:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        c.sub = c:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        c.title:SetText(title)
        c.sub:SetText(sub or "")
        return c
    end
    local cards = {
        Card("Plonk Shield", "Plonk Shield"),                                   -- 1 a spell the sources know
        Card("Wobbly Gizmo", "Wobbly Gizmo"),                                   -- 2 a spell no source has
        Card("Sprocket Oil@mh", "Sprocket Oil", "Main hand  run out"),          -- 3 a weapon, its item, run out
        Card("Sprocket Oil@oh", "Sprocket Oil",                                 -- 4 running out, its charges
            "Off hand  Running out  " .. GOLD .. "12:05|r  " .. GREY .. "5 charges|r"),
        Card("Wobble Ward", "Wobble Ward"),                                     -- 5 ours too wide for its card
        Card("Sprocket Oil@mh", "Sprocket Oil", "Main hand  wobbled out"),      -- 6 a part unknown
        Card("Sprocket Oil@mh", "Sprocket Oil", "Main hand  run out  " .. GREY .. "wobbly gizmo|r"),
        Card("Plonk Shield", "Sprocket Oil"),                                   -- 8 a title that is not its buff
        Card("Sprocket Oil@mh", "Sprocket Oil", "Main hand  run out  |cffffffff5 charges|r"),   -- 9 not its colour
        Card("Sprocket Oil@mh", "Sprocket Oil", "Main hand  run out  " .. RED .. "none in bags|r"),   -- 10
        Card("Sprocket Oil@oh", "Sprocket Oil",                                 -- 11 all its extras
            "Off hand  Running out  " .. GOLD .. "12:05|r  " .. GREY .. "5 charges|r  " .. RED .. "none in bags|r"),
        Card("Sprocket Oil@mh", "", "Main hand  run out"),                      -- 12 a narrow card: ours wider than
    }                                                                           -- its room and its English: English
    cards[12]:SetSize(150, 64)
    local loose = cards[1]:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    loose:SetText("Plonk Shield")                                               -- the same name, not the card's title

    local feed = CreateFrame("Frame", "OneForAllLootFeed", UIParent)
    feed:SetSize(260, 200)
    local function Entry(text)
        local e = CreateFrame("Frame", nil, feed)
        e:SetSize(252, 20)
        e.text = e:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        local f = e.text:GetFont() e.text:SetFont(f, 14, "OUTLINE")             -- QoL.lua feedAdd: by hand, size 14
        e.text:SetWidth(226) e.text:SetWordWrap(false)
        e.text:SetText(text)
        return e.text
    end
    local tailor = UADD.Glossary.Text("prof.tailoring")
    local feeds = { Entry("Tailoring 205"), Entry("Plonk Shield 12"), Entry("Wobbly Gizmo 5"),
        Entry("Wobble Ward 7") }                                                -- 4: ours wider than its 226: English
    local fonts = {}
    for i, fs in ipairs(feeds) do fonts[i] = { fs:GetFont() } end
    local function Font(fs, want)                   -- its font as want (path, size, flags), or ours at its own size
        local p, size, flags = fs:GetFont()
        if want then return p == want[1] and size == want[2] and flags == want[3] end
        return CyrFont(fs) and math.abs((size or 0) - 14) < 0.5 and flags == "OUTLINE"
    end

    local bar = CreateFrame("Frame", "OneForAllFlightTimer", UIParent)
    bar:SetSize(260, 40)
    local function Dest(text, parent)
        local fs = (parent or bar):CreateFontString(nil, "OVERLAY", "GameFontNormal")
        fs:SetWordWrap(false) fs:SetWidth(180)
        fs:SetText(text)
        return fs
    end
    bar.dest = Dest("Plonk Point")
    local far = CreateFrame("Frame", nil, bar)       -- its bar.dest one level down, ours wider than its 180
    far.dest = Dest("Wobble Point", far)
    local dests = { bar.dest, Dest("Plonk Point"), far.dest }                   -- 2: no bar.dest: English
    local wobbly = CreateFrame("Frame", nil, bar)
    wobbly.dest = wobbly:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    wobbly.dest:SetText("Wobbly Gizmo")
    -- Flights.lua:175-176 bar.next (GameFontHighlightSmall, one line); :229-235 its line: L["Next: %s"] with the
    -- stop's short name in white, L["Landing at %s"] with short(f.landAt), or zoneOf(f.to) alone; :239 its width
    local WHITE = "|cffffffff"
    local function Next(text)
        local f = CreateFrame("Frame", nil, bar)
        f.next = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        f.next:SetWordWrap(false) f.next:SetWidth(180)
        f.next:SetText(text)
        return f.next
    end
    local NEXT, LANDING = O("Next: %s"), O("Landing at %s")
    local function Fill(t, x) return (t:gsub("%%s", function() return x end)) end
    local nexts = {
        Next(string.format("Next: %s", WHITE .. "Sprocket Cross|r")),   -- its area's name only: "The " + it
        Next(string.format("Next: %s", WHITE .. "Plonk Point|r")),      -- the Zone route as it is
        Next(string.format("Next: %s", WHITE .. "Wobbly Gizmo|r")),     -- no source: English
        Next(string.format("Landing at %s", "Gizmo Rest")),             -- only UALL Forever's UI words, as its area
        Next("The Wobble Wastes"),                                      -- the destination's zone alone
    }
    local nextWant = { Fill(NEXT, WHITE .. "Хрест зубчиків|r"), Fill(NEXT, WHITE .. "Мис плонку|r"),
        nexts[3]:GetText(), Fill(LANDING, "Привал гізмо"), "Хиткі пустки" }
    local area = CreateFrame("Frame", nil, bar)      -- its place line (a bar.dest), a stop known as its area
    area.dest = Dest("Sprocket Cross", area)
    local stopDest = area.dest
    -- MapLandmarks.lua:495-529 its dock window "OneForAllDockTimer" (250 wide), each line GameFontHighlight from 14 to
    -- -14 (222), one line; :542 L["To %s"] with its data's "<stop>, <zone>" (Data/MapLandmarks.lua). UALL Forever alone
    -- has no "Grom'gol", only the taxi's whole "Grom'gol, Stranglethorn" (the owner's shot, 2026-12-10). Its rows (its
    -- f.lines) take the glossary's short word «Рейс: %s» (Cards.lua W.DockTo); row 1 fits only with it. Another label
    -- of that window keeps the shared «Напрямок: %s».
    ZONES["Sprocket Vale"], ZONES["Stranglethorn Vale"] = "Долина зубчиків", "Долина Стренглторну"
    ZONES["Grom'gol, Stranglethorn"] = "Ґром'ґол, Стренглторн"
    local dock = CreateFrame("Frame", "OneForAllDockTimer", UIParent)
    dock:SetSize(250, 60)
    dock.lines = {}
    local function Dock(text)
        local l = dock:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        l:SetPoint("TOPLEFT", 14, -14) l:SetPoint("RIGHT", -14, 0) l:SetWidth(222)
        l:SetJustifyH("LEFT") l:SetWordWrap(false)
        l:SetText(text)
        dock.lines[#dock.lines + 1] = l
        return l
    end
    local TOT, SHORT = O("To %s"), UADD.Glossary.Text("map.transport_to_short")
    local docks = { Dock("To Plonk Point, Sprocket Vale"),      -- a stop and its zone, each known
        Dock("To Grom'gol, Stranglethorn Vale"),                   -- the stop known only in the taxi's whole name
        Dock("To Wobbly Gizmo, Sprocket Vale"),                    -- a stop no source has: English
        Dock("To Wobble Point, Sprocket Vale"),                    -- ours wider than its 222 and its English: English
        Dock("To Sprocket Vale") }                                 -- a zone alone, as before
    local loose2 = dock:CreateFontString(nil, "OVERLAY", "GameFontHighlight")   -- not one of its rows
    loose2:SetText("To Sprocket Vale")
    docks[#docks + 1] = loose2
    local dockWant = { Fill(SHORT, "Мис плонку, Долина зубчиків"), Fill(SHORT, "Ґром'ґол, Стренглторн"),
        "To Wobbly Gizmo, Sprocket Vale", "To Wobble Point, Sprocket Vale", Fill(SHORT, "Долина зубчиків"),
        Fill(TOT, "Долина зубчиків") }

    local en = {}
    local labels = {}
    for _, c in ipairs(cards) do labels[#labels + 1] = c.title labels[#labels + 1] = c.sub end
    for _, fs in ipairs(feeds) do labels[#labels + 1] = fs end
    for _, fs in ipairs(dests) do labels[#labels + 1] = fs end
    labels[#labels + 1], labels[#labels + 2] = loose, wobbly.dest
    for _, fs in ipairs(nexts) do labels[#labels + 1] = fs end
    labels[#labels + 1] = stopDest
    for _, fs in ipairs(docks) do labels[#labels + 1] = fs end
    for i, fs in ipairs(labels) do en[i] = fs:GetText() end
    local want = {
        "Щит плонку", "", "Wobbly Gizmo", "", "Олія зубчика", MH .. ": " .. O("run out"),
        "Олія зубчика", charges and (OH .. ": " .. run .. " " .. GOLD .. "12:05|r, " .. GREY .. charges .. "|r"),
        "Wobble Ward", "", "Олія зубчика", "Main hand  wobbled out", "Олія зубчика",
        "Main hand  run out  " .. GREY .. "wobbly gizmo|r", "Sprocket Oil", "",
        "Олія зубчика", "Main hand  run out  |cffffffff5 charges|r",
        "Олія зубчика", MH .. ": " .. O("run out") .. ", " .. RED .. O("none in bags") .. "|r",
        "Олія зубчика", charges and (OH .. ": " .. run .. " " .. GOLD .. "12:05|r, " .. GREY .. charges .. "|r, " .. RED
            .. O("none in bags") .. "|r"),
        "", "Main hand  run out",
        tailor .. " 205", "Щит плонку 12", "Wobbly Gizmo 5", "Wobble Ward 7", "Мис плонку", "Plonk Point", "Wobble Point",
        "Plonk Shield", "Wobbly Gizmo",
    }
    for _, t in ipairs(nextWant) do want[#want + 1] = t end
    want[#want + 1] = "Хрест зубчиків"
    for _, t in ipairs(dockWant) do want[#want + 1] = t end
    local NAMES = { "title: a spell", "sub: empty", "title: an unknown spell", "sub: empty", "title: a weapon's item",
        "sub: main hand, run out", "title: an off-hand item", "sub: off hand, running out, its charges",
        "title: ours wider than its card", "sub: empty", "title: item", "sub: a state unknown", "title: item",
        "sub: an extra unknown", "title: not its buff", "sub: empty", "title: item", "sub: an extra not in its colour",
        "title: item", "sub: run out, none in bags", "title: item", "sub: all its extras", "title: empty",
        "sub: a narrow card, ours wider than its room and its English: English",
        "feed: a profession and its rank",
        "feed: a skill the Spell route knows", "feed: a skill no source has", "feed: ours wider than its 226: English",
        "flight: its place", "flight: the same place on another label", "flight: ours wider than its 180: English",
        "a loose label with a spell's name", "flight: an unknown place",
        "flight next: a stop the sources know as its area", "flight next: a stop of the Zone route",
        "flight next: a stop no source has", "flight next: landing at a stop only the UI words know as its area",
        "flight next: the destination's zone alone", "flight: its place, known as its area",
        "dock: to a stop and its zone", "dock: to a stop UALL Forever knows only in its taxi name",
        "dock: to a stop no source has: English", "dock: ours wider than its 222: English", "dock: to a zone alone",
        "dock: a label that is not one of its rows keeps the shared word" }
    local function Texts(list)
        local t = {}
        for i, fs in ipairs(labels) do
            local s = fs:GetText() or ""
            if s ~= list[i] then t[#t + 1] = NAMES[i] .. "=" .. Plain(s) end
        end
        return table.concat(t, " | ")
    end
    local function Shown(list) return Texts(list) == "" end
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.1)
    for i, fs in ipairs(labels) do
        Res(out, NAMES[i], want[i] ~= nil and fs:GetText() == want[i] and (want[i] == en[i] or CyrFont(fs)),
            Plain(fs:GetText() or ""))
    end
    -- its weapon lines (run out, all its extras): one sentence, never its wide gap, whole Ukrainian (no Latin letter)
    local function Sentence(fs)
        local p = (fs:GetText() or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        return not p:find("  ", 1, true) and not p:find("%a") and p:find("^[\208-\210]") ~= nil and p:find(": ", 1, true)
            ~= nil
    end
    local subs = { cards[3].sub, cards[4].sub, cards[10].sub, cards[11].sub }
    local bad = {}
    for _, fs in ipairs(subs) do if not Sentence(fs) then bad[#bad + 1] = Plain(fs:GetText() or "") end end
    Res(out, "sub: a weapon's line is one sentence, single-spaced and whole Ukrainian", #bad == 0, table.concat(bad, " | "))
    -- its feed labels set by hand at 14, "OUTLINE" (lessons 32, 45, 48): ours in the Cyrillic member at that size and
    -- flags; held, the English stays in our font (lesson 32); off, each gets its own font back exactly
    local function Fonts() local t = {} for i, fs in ipairs(feeds) do t[i] = table.concat({ tostring((fs:GetFont())),
        tostring(select(2, fs:GetFont())), tostring(select(3, fs:GetFont())) }, ",") end return table.concat(t, " | ") end
    local function Own14() return Font(feeds[1]) and Font(feeds[2]) end
    local function Back() for i, fs in ipairs(feeds) do if not Font(fs, fonts[i]) then return false end end return true end
    Res(out, "feed: ours in the Cyrillic member at its size 14, its flags kept", Own14(), Fonts())
    M.key(true)
    Res(out, "held: the English", Shown(en), Texts(en))
    Res(out, "held: the feed's English in our font at its size 14, its flags kept", Own14(), Fonts())
    M.key(false)
    Res(out, "released: ours again", Shown(want), Texts(want))
    Uadd("off")
    Res(out, "off: the English back", Shown(en), Texts(en))
    Res(out, "off: each feed label's own font, size and flags back exactly", Back(), Fonts())
    Uadd("on")
    ns.Screen.Sync() M.wait(0.1)
    Res(out, "on again: ours", Shown(want), Texts(want))
    Res(out, "on again: the feed in our font at its size 14", Own14(), Fonts())
    -- its clock ticks: each second a new line, read again (its last answer per label only)
    cards[4].sub:SetText("Off hand  Running out  " .. GOLD .. "12:04|r")
    M.wait(0.1)
    local tick = OH .. ": " .. run .. " " .. GOLD .. "12:04|r"
    Res(out, "a new second: ours again", cards[4].sub:GetText() == tick, Plain(cards[4].sub:GetText()))
    -- its bar's tooltip (Flights.lua:192-196): each stop's taxi name "<stop>, <zone>" (Routed.lua Node), the stop known
    -- only as its area; one unknown: English
    local node = ns.Words.Translate("Sprocket Cross, The Wobble Wastes")
    Res(out, "flight tooltip: a stop known as its area, and its zone", node == "Хрест зубчиків, Хиткі пустки",
        tostring(node))
    node = ns.Words.Translate("Wobbly Gizmo, The Wobble Wastes")
    Res(out, "flight tooltip: a stop no source has: English", node == nil, tostring(node))
    node = ns.Words.Translate("Grom'gol, Stranglethorn")
    Res(out, "flight tooltip: a node UALL Forever knows only whole", node == "Ґром'ґол, Стренглторн", tostring(node))
    -- its map pin's tooltip (MapLandmarks.lua:281), the same line; with ClassicUA (its "Grom'gol" and its zone word)
    -- its parts come first, the taxi name never
    node = ns.Words.Translate("To Grom'gol, Stranglethorn Vale")
    Res(out, "pin tooltip: to a stop UALL Forever knows only in its taxi name", node == Fill(TOT, "Ґром'ґол, Стренглторн"),
        tostring(node))
    ZONES["Grom'gol"], ZONES["Stranglethorn Vale"] = "Ґром'ґол", "Терниста долина"
    ns.Words.Forget()
    node = ns.Words.Translate("To Grom'gol, Stranglethorn Vale")
    Res(out, "pin tooltip: with ClassicUA, its stop and its zone", node == Fill(TOT, "Ґром'ґол, Терниста долина"),
        tostring(node))
    node = ns.Words.Translate("To Grom'gol, Wobbly Gizmo")
    Res(out, "pin tooltip: a zone no source has: English", node == nil, tostring(node))
    -- a title shown before the sources settle: English; ours with no new SetText within 3 s (owner's shot, 2026-12-17)
    local settled, itemNow = false, A.Item
    A.Item = function(n)
        if n ~= "Gizmo Grease" then return itemNow(n) elseif settled then return "Мастило гізмо" end return nil, true end
    local late = Card("Gizmo Grease@mh", "Gizmo Grease", "Main hand  run out")
    M.wait(0.3) ns.Screen.Sync() M.wait(0.3)
    local before = late.title:GetText()
    settled = true M.wait(3.5)
    local now = late.title:GetText() or ""
    Res(out, "title: not now at first (sources settling): English, then ours with no new SetText", before == "Gizmo Grease"
        and now == "Мастило гізмо" and CyrFont(late.title), Plain(before or "") .. " -> " .. Plain(now))
    holder:Hide() feed:Hide() bar:Hide() dock:Hide()
    A.Spell, A.Item, A.Zone, A.Text = spell, item, zone, text
    ns.Words.Forget()
    return out
end
