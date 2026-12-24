-- flow_wub.py step "names": players called like our words, and typed texts equal to them. Every line Wuber sends or saves
-- about them must be, byte for byte, what Wuber without UADD sends for the same data. flow_wub_names.py runs M.namesPlain()
-- in a game with only Wuber and gives its lines as HARNESS.wubPlain; so this file works without UADD too.
local H = HARNESS
H.wub = H.wub or { R = {}, _ = {} }
local M = H.wub
local R, X = M.R, M._
local unpack = unpack or table.unpack

local NAMES = { "Тінь", "Мороз", "Вася Тінь", "Богдан Водій", "Слідопит", "Місяць Ночі", "Мороз Лісовий", "Ann Smith" }
local TYPED = { "не в мережі", "зловживання сувоєм стрибка", "безкоштовно", "Мороз", "краде золото", "offline" }
local ASKED = "маг у Штормград, 5g"
M.allowed = { "зловживання сувоєм стрибка", "Мороз Лісовий", "Богдан Водій", "Місяць Ночі", "Вася Тінь", "Слідопит", ASKED,
    "краде золото", "не в мережі", "безкоштовно", "Мороз", "Тінь", "Богдан", "Місяць", "Вася" }

-- n: a rider as drawn, w: a crew member's whole name, p q: places, m: money, c a y k: Wuber's own words, d: a number
local ALERTS = {
    { "%s left without paying %s.", "nm" }, { "Ask %s if they paid.", "w" },
    { "%s asked again: blocked for not paying.", "n" },
    { "%s leads the group: only the leader can invite. Ask %s to make you leader.", "ww" },
    { "%s asks for a raincheck: their paid ride failed. Give one from their row.", "n" },
    { "%s asked for %s, not %s: on your list because you added them.", "npq" },
    { "%s asked for %s: on your list because you added them.", "np" },
    { "The game asks \"%s\" - say yes so %s can join.", "cn" },
    { "%s joined, but asked for %s.", "np" }, { "Summon for %s didn't go through: summon again", "n" },
    { "Click the summoning portal - %s is on the way!", "n" },
    { "Paused: %s waited 4 minutes for a summon. Resume when you're back.", "n" },
    { "%s has %s: stop your summon.", "wn" }, { "%s drives for you now: Wuber's own driving is off.", "a" },
    { "You left %s: you summon to %s now, where you stand.", "pq" },
    { "It's gone 4:20pm, it's WUBER HOUR! Tap Advertise to share your %s summons.", "m" },
    { "Time to advertise in %s: tap Advertise.", "p" }, { "Mail seen: %s from %s.", "mn" },
}
local TITLES = {
    { "Summon sent to %s", "n" }, { "%s has a summon waiting", "n" }, { "Waiting for %s's %s", "nm" }, { "Invited %s", "n" },
    { "%s is in the queue", "n" }, { "%s asked for a summon", "n" }, { "%s is in the group", "n" }, { "Accept %s from %s", "mn" },
    { "Waiting for %s to accept", "n" }, { "Summon %s", "n" }, { "Summoning %s", "n" }, { "Give lead to %s", "n" },
    { "%s summons %s", "wn" }, { "%s summons %s", "yn" }, { "%s summons %s", "kn" }, { "Greet %s", "n" }, { "Tell %s", "n" },
    { "Remove %s", "n" }, { "Oops: remove %s", "n" }, { "Make room: %s", "n" }, { "Ask %s to summon %s", "wn" },
    { "%s %s (chat box)", "vn" }, { "%s %s", "vn" }, { "Paused · %s waiting", "d" },
}

local W, DR, UI

local function Line(row, name)
    local args, L = {}, W.L
    for kind in row[2]:gmatch(".") do
        args[#args + 1] = kind == "n" and W.ShowName(name, "rider") or kind == "w" and W.ShowName(name, "driver", "full")
            or kind == "p" and "Stormwind" or kind == "q" and "Ironforge" or kind == "m" and "5g 20s" or kind == "d" and "3"
            or kind == "c" and L["Convert to raid"] or kind == "a" and L["Another addon"] or kind == "y" and L["Your crew"]
            or kind == "k" and L["Your Warlock"] or L["Thank"]
    end
    return W.Lf(row[1], unpack(args))
end

-- What Wuber keeps before it sends: texts of alerts and titles, the ride's page, the month.
local function Prepare(stream)
    W.db.streamHide = stream or nil
    local a = W.streamAlias
    a.byKey, a.shown, a.count = {}, {}, { rider = 0, driver = 0, seller = 0, clicker = 0, mage = 0 }
    local all = { stream = stream }
    for _, name in ipairs(NAMES) do
        local p = { name = name, alerts = {}, titles = {} }
        for _, row in ipairs(ALERTS) do p.alerts[#p.alerts + 1] = Line(row, name) end
        p.alerts[#p.alerts + 1] = Line(ALERTS[1], name) .. " " .. Line(ALERTS[2], name)
        p.alerts[#p.alerts + 1] = W.L["Riders can't see you"] .. ". " .. Line(ALERTS[4], name)
        for _, row in ipairs(TITLES) do p.titles[#p.titles + 1] = Line(row, name) end
        p.titles[#p.titles + 1] = table.concat({ Line({ "Tell %s", "n" }, name), Line({ "Remove %s", "n" }, "Bob"),
            Line({ "Greet %s", "n" }, name), Line({ "Accept %s from %s", "mn" }, name), Line({ "Invited %s", "n" }, name) }, ", ")
        local long = { Line({ "Tell %s", "n" }, name), Line({ "Greet %s", "n" }, name) }      -- cut by Bell at 120 bytes
        for _, i in ipairs({ 8, 18, 20, 19, 12, 4, 11, 16 }) do long[#long + 1] = Line(TITLES[i], "Bob") end
        p.titles[#p.titles + 1] = table.concat(long, ", ")
        p.baller = W.Lf("%s went BALLER: +%s", W.ShowName(name, "rider"), "5g")
        p.ride = { dest = "Stormwind", short = W.ShowName(name, "driver"), saved = 600, raw = { dest = "Stormwind", driver = name } }
        p.ride2 = { dest = W.L["your destination"], summoner = W.ShowName(name, "driver"), short = "Bob", raw = { driver = "Bob" } }
        p.month = { rides = 5, saved = 600, about = true, topDriver = name, name = W.Mod("Core.Wrapped").MonthName(10) }
        all[#all + 1] = p
    end
    all.nobody = { dest = W.L["your destination"], short = W.Short(W.L["your driver"]), saved = 600, raw = {} }
    all.reason = W.Lf("abused Scroll of Liminal Passage")
    return all
end

local out
local function Put(label, ...)
    local bits = { label }
    for i = 1, select("#", ...) do bits[#bits + 1] = tostring((select(i, ...))) end
    out[#out + 1] = table.concat(bits, " | ")
end
local function Call(label, fn, ...) Put(label, select(2, pcall(fn, ...))) end

-- What goes to the alert character when fn runs.
local function Rung(label, fn)
    local sent, at, got = H.wubSent, #H.wubSent, nil
    fn()
    H.pump(24, function()
        for i = at + 1, #sent do
            if sent[i][1]:find("AddonMessage") and sent[i][2]:find("^BE~1~") then got = got or sent[i][2] end
        end
        return got ~= nil
    end, 0.25)
    Put(label, got)
end

local function Bells(all)
    local plan = DR.Plan
    for i, p in ipairs(all) do
        -- the driver's own name is one of them too
        local me = W.Me
        if i % 2 == 0 then W.Me = function() return p.name end end
        for _, text in ipairs(p.alerts) do Rung("alert", function() DR.Alert(text, "info") end) end
        for _, title in ipairs(p.titles) do
            DR.Plan = function()
                return { type = "macro", macrotext = "/wave", title = title, sub = "", color = "idle", marks = {}, doing = {},
                    says = {}, lines = 0 }
            end
            Rung("title", function() W.Fire("DRIVE") end)
        end
        DR.Plan = plan
        Rung("baller", function() W.Fire("DRIVE_BALLER", p.name, 50000, {}, p.baller) end)
        Rung("baller, no line", function() W.Fire("DRIVE_BALLER", p.name, 50000, {}) end)
        Rung("paid", function() W.Fire("DRIVE_PAID", p.name, 5000, 0, nil, true, "t", 5000) end)
        local c = { state = "invited", source = "public", name = p.name, key = W.Key(p.name), msg = ASKED, at = W.Now() }
        Rung("invited", function() W.Fire("DRIVE_STATE", c, "queued") end)
        c = { state = "lead", source = "wuber", name = p.name, key = W.Key(p.name), msg = "", at = W.Now() }
        Rung("ride request", function() W.Fire("DRIVE_STATE", c) end)
        Rung("whisper", function() DR.Ring(W.Full(W.Me()) .. ": whisper from " .. p.name .. ": " .. ASKED) end)
        W.Me = me
    end
end

local function Shares(all)
    local pill = CreateFrame("Frame", nil, UIParent)
    local D, Story = W.Driver, W.Mod("UI.Rider.Wrapped")
    local function Post(label, fn)
        UI.Share.Register(pill, fn)
        Call("macro: " .. label, UI.Share.Macro, pill)
    end
    local cut = DR.Cut
    for _, p in ipairs(all) do
        local rows = { { name = p.name, share = 52000 }, { name = "Bob", share = 10000 } }
        DR.Cut = function() return rows end
        Call("shift split", DR.CutText)
        Post("shift split", function() return D.SplitText({ text = DR.CutText() }) end)
        Post("shift split by rows", function() return D.SplitText({ rows = rows }) end)
        for _, ride in ipairs({ p.ride, p.ride2 }) do
            local line = UI.FlexText(ride)
            Put("ride", line)
            Post("ride", function() return line end)
        end
        local month = Story.ShareText(p.month)
        Put("month", month)
        Post("month", function() return month end)
        Post("brag", function() return "[Wuber] " .. W.Short(p.name) .. " has summoned 50 riders and has Free Mints." end)
    end
    DR.Cut = cut
    Call("ride with nobody known", UI.FlexText, all.nobody)
    pill:Hide()
end

local function Whispers(all)
    for _, p in ipairs(all) do
        Call("callout", DR.SaidLf, "Summoning %s, please click the portal!", W.Short(p.name))
        Call("callout line", DR.SummonCalloutLine, p.name, true, true)
        local rider = { name = p.name, key = W.Key(p.name), dest = "Stormwind", state = "accepted", at = 1, summoner = W.Key(p.name),
            payto = W.Short(p.name) }
        for _, kind in ipairs({ "greet", "next", "invite", "thanks", "busy", "price", "here", "queue", "pay", "callsum" }) do
            Call(kind, DR.Text, kind, rider)
        end
    end
    Call("places", DR.SaidLf, "%s and %s", "Stormwind, Ironforge", "Booty Bay")
    Call("auto-reply", DR.SaidLf, "I'm in %s and can summon you here. Whisper me \"summon %s\".", "Stormwind", "sw")
end

local function Blocks(all)
    local list = DR.db.blocklist
    local function Clear() for k in pairs(list) do list[k] = nil end end
    local function Block(label, name, reason, ...)
        Clear()
        local from = #H.wubSent
        pcall(DR.Blacklist, name, reason, ...)
        local e
        for _, v in pairs(list) do e = v end
        Put(label, e and e.reason)
        local told
        H.pump(120, function()                        -- its crew messages go out one by one
            for i = from + 1, #H.wubSent do
                if H.wubSent[i][2]:find("BLK", 1, true) then told = H.wubSent[i][2] end
            end
            return told ~= nil
        end, 0.25)
        Put(label .. ", to the crew", told)
        Clear()
    end
    for _, text in ipairs(TYPED) do Block("typed reason", "Zed-Realm", text) end
    for _, p in ipairs(all) do Block("Wuber's reason", p.name, all.reason, false, nil, false) end
end

local function Send(all)
    out = {}
    W.db.streamHide = all.stream or nil
    H.pump(14, function() return false end, 0.5)      -- the same line twice in 5 s goes once
    local spam, me = W.SentenceSpam, W.Me
    local was = { DR.Active, DR.BellActive, DR.IsLeader, IsInGroup, IsInRaid, DR.Plan, DR.Cut, DR.NetDriver }
    local function Yes() return true end
    W.SentenceSpam = function() return false end
    DR.Active, DR.BellActive, DR.IsLeader, IsInGroup, IsInRaid = Yes, Yes, Yes, Yes, function() return false end
    DR.NetDriver = Yes
    W.db.drive.bell = W.db.drive.bell or {}
    local bell = W.db.drive.bell
    local name = bell.name
    bell.name = "Otheralt"
    local ok, err = pcall(function() Bells(all) Shares(all) Whispers(all) Blocks(all) end)
    DR.Active, DR.BellActive, DR.IsLeader, IsInGroup, IsInRaid, DR.Plan, DR.Cut, DR.NetDriver = unpack(was, 1, 8)
    W.SentenceSpam, W.Me, bell.name, W.db.streamHide = spam, me, name, nil
    if not ok then Put("ERROR", err) end
    return out
end

local function Start()
    W = Wuber
    DR, UI = W.Drive, W.UI
    if not UI.IsShown() then UI.Toggle(true) end
    H.pump(30)
end

-- The lines of Wuber alone: names as they are, then hidden for a stream.
function M.namesPlain()
    Start()
    return Send(Prepare()), Send(Prepare(true))
end

local function Compare(res, what, got, want)
    local bad = {}
    for i = 1, math.max(#got, #want) do
        if got[i] ~= want[i] then bad[#bad + 1] = tostring(got[i]) .. "  INSTEAD OF  " .. tostring(want[i]) end
    end
    X.Res(res, what, #want > 100 and #bad == 0, #bad .. " of " .. #want .. ": " .. X.First(bad))
end

-- Wuber's "paid" note on the screen ("+50s from Тінь. Tonight: 5g · 2 riders"): its text and whether our file draws it.
local function Note(name)
    W.Fire("DRIVE_PAID", name, 5000, 0, nil, true, "t", 5000)
    local text, cyr
    local function Walk(f, d)
        for _, r in ipairs({ f:GetRegions() }) do
            local t = r:GetObjectType() == "FontString" and r:GetText()
            if t and t:find("from " .. name .. ". Tonight", 1, true) then text, cyr = t, X.CyrFont(r) end
        end
        if d < 14 then for _, ch in ipairs({ f:GetChildren() }) do Walk(ch, d + 1) end end
    end
    H.pump(400, function() Walk(UIParent, 0) return text ~= nil end, 0.25)      -- after the notes before it
    return text, cyr
end

R.names = function()
    local res, ns = {}, X.ns
    M.named = true
    Start()
    local plain = H.wubPlain
    local known = {}
    for _, rows in ipairs({ ALERTS, TITLES }) do for _, row in ipairs(rows) do known[row[1]] = true end end
    local unknown = {}
    for _, a in ipairs(H.wubAlerts) do if a.en:find("%%s") and not known[a.en] then unknown[#unknown + 1] = a.en end end
    for _, en in ipairs(H.wubTitles) do if not known[en] then unknown[#unknown + 1] = en end end
    X.Res(res, "every alert and title of Wuber's code is sent here", #unknown == 0, X.First(unknown))
    X.Res(res, "a name is one of our words", ns.Source("Тінь") ~= nil or ns.English("Тінь") == "Shadow", ns.English("Тінь"))

    -- made while we were on, and made anew in each state
    local on, onHidden = Prepare(), nil
    X.Res(res, "the texts were ours", ns.Cyr(on[#on].alerts[1]), on[#on].alerts[1])
    local function Both(what)
        Compare(res, what .. ": texts made while on", Send(on), plain[1])
        Compare(res, what .. ": texts made now", Send(Prepare()), plain[1])
        Compare(res, what .. ": names hidden", Send(Prepare(true)), plain[2])
    end
    local function Kept(what, change)
        onHidden = Prepare(true)
        change()
        Compare(res, what .. ": names hidden while on", Send(onHidden), plain[2])
        Both(what)
    end
    Both("on")
    Kept("held", function() X.Hold(true) end)
    X.Hold(false)
    Kept("off", X.Off)
    local text, cyr = Note("Богдан")
    X.Res(res, "off: a name in our font, no dot that font lacks", text and cyr and not text:find("\194\183"), tostring(text))
    text, cyr = Note("Ann")
    X.Res(res, "off: a Latin name: Wuber's own font and dot", text and not cyr and text:find("\194\183"), tostring(text))
    X.On()
    Kept("/wuber language off", function() X.Slash("language off") X.Wait(60) end)
    X.Slash("language on") X.Wait(60)
    Kept("after 5 errors", function()
        for i = 1, 6 do ns.Fail("made-up names error " .. i) end
        X.Wait(100)
        X.Res(res, "5 errors turned the module off", not ns.On(), "")
    end)
    return res
end
