-- flow_wub.py steps: no Ukrainian of ours reaches another player, on, held, off or after errors. After flow_wub.lua.
--   bell   every alert of Wuber's code and the big button's titles, on the real way to the alert character
--   story the month story's share line after off, on hold, after /wuber language off and after 5 errors
-- HARNESS.wubAlerts: the alerts, read from the pinned code by flow_wub_cuts.py.
local H = HARNESS
local M = H.wub
local R, X = M.R, M._
local Res = X.Res
local unpack = unpack or table.unpack

-- The Cyrillic sent since the last question (flow_wub.py asks after every step).
-- M.allowed (flow_wub7.lua): the players' names and typed texts of the step "names"; only they may be in it.
local asked = 0
function M.cyrSent()
    local bad = {}
    for i = asked + 1, #H.wubSent do
        local s = H.wubSent[i]
        local text = s[2]
        for _, name in ipairs(M.named and M.allowed or {}) do text = text:gsub(name, "") end
        if X.ns.Cyr(text) then bad[#bad + 1] = s[1] .. ": " .. s[2]:sub(1, 90) end
    end
    asked = #H.wubSent
    return #bad, X.First(bad)
end

-- A text a player typed went out as it was, on purpose: not for the question above.
local function Typed(from)
    for i = from + 1, #H.wubSent do H.wubSent[i] = { H.wubSent[i][1], "typed" } end
end
X.Typed = Typed

-- ── The alert character ───────────────────────────────────────────────────────────────────────

-- fn() with an alert character named and the driver on duty.
local function OnDuty(fn)
    local W = X.W
    local DR = W.Drive
    local active, duty = DR.Active, DR.BellActive
    W.db.drive.bell = W.db.drive.bell or {}
    local bell = W.db.drive.bell
    local name = bell.name
    DR.Active, DR.BellActive = function() return true end, function() return true end
    bell.name = "Otheralt"
    local ok, err = pcall(fn)
    DR.Active, DR.BellActive, bell.name = active, duty, name
    if not ok then error(err, 0) end
end

-- What reaches the alert character when fn runs, or nil.
local function Rung(fn)
    local sent, at, got = H.wubSent, #H.wubSent, nil
    fn()
    H.pump(60, function()
        for i = at + 1, #sent do
            if sent[i][1]:find("AddonMessage") then got = got or sent[i][2]:match("^BE~1~[^~]*~(.*)$") end
        end
        return got ~= nil
    end, 0.25)
    return got
end
local function Later() H.pump(14, function() return false end, 0.5) end      -- the same line twice in 5 s goes once

local SETS = {
    { "Bob", "Ironforge", "5g 20s" },
    { "Orgrimmar", "Stormwind", "1g" },              -- a name like a city with no Ukrainian here: that line is English
    { "Stormwind", "Ironforge", "1g" },              -- cities the flow's stand-in names in Ukrainian
    { "Abcdefghijkl-Realmofthelongname", "Blackrock Mountain at the meeting stone by the lava", "123g 45s 67c" },
}

local function Args(en, set)
    local out, s = {}, 0
    for kind in en:gsub("%%%%", ""):gmatch("%%[%d.]*(%a)") do
        if kind == "d" then out[#out + 1] = 3 else s = s + 1 out[#out + 1] = set[s] or set[1] end
    end
    return out
end

-- One alert as Wuber's code makes it: its text now, and its plain English.
local function Make(a, set)
    local W = X.W
    if a.fn == "L" then return W.L[a.en], a.en end
    if a.fn == "Plural" then return W.Plural(3, a.en, a.two), a.two:format(3) end
    local args = Args(a.en, set)
    return W.Lf(a.en, unpack(args)), a.en:format(unpack(args))
end

-- The alerts Wuber glues from two texts (Ready.lua:253, Service.lua:478, 1444).
local GLUED = {
    { { fn = "Lf", en = "%s left without paying %s." }, " ", { fn = "Lf", en = "Ask %s if they paid." } },
    { { fn = "L", en = "Riders see you as paused" }, ". ",
        { fn = "Lf", en = "%s leads the group: only the leader can invite. Ask %s to make you leader." } },
    { { fn = "L", en = "Riders can't see you" }, ". ",
        { fn = "Lf", en = "%s leads the group: only the leader can invite. Ask %s to make you leader." } },
    { { fn = "Plural", en = "%d Soul Shard left.", two = "%d Soul Shards left." }, " ",
        { fn = "L", en = "Drain Soul a mob as it dies to make more." } },
}

local TITLES = { "Summon %s", "%s has a summon waiting", "Give lead to %s", "Accept %s from %s", "CLICK THE PORTAL" }

-- The line that came, against the English that should: the start of it (Wuber cuts the end).
local function Same(got, en)
    return type(got) == "string" and not X.ns.Cyr(got) and got:find(en:sub(1, 110), 1, true) ~= nil
end

local function Alerts(what, out, from)
    local W, ns = X.W, X.ns
    local DR = W.Drive
    local n, bad, changed, ours = 0, {}, {}, 0
    for _, m in ipairs(from) do
        local uk, en = m[1], m[2]
        X.heard = nil
        local got = Rung(function() DR.Alert(uk, "info") end)
        n = n + 1
        if not Same(got, en) then bad[#bad + 1] = tostring(got) .. " for " .. en:sub(1, 60) end
        if X.heard ~= uk then changed[#changed + 1] = tostring(X.heard) end
        if ns.Cyr(uk) then ours = ours + 1 end
    end
    if X.FULL then Res(out, what .. ": most of the alerts were Ukrainian", ours * 10 >= n * 7, ours .. " of " .. n) end
    Res(out, what .. ": every alert reaches the alert character whole in English", n > 0 and #bad == 0,
        #bad .. " of " .. n .. ": " .. X.First(bad))
    Res(out, what .. ": the driver's own window gets the alert as it was made", #changed == 0, #changed .. ": " .. X.First(changed))
end

local function All()
    local list = {}
    for _, set in ipairs(SETS) do
        for _, a in ipairs(H.wubAlerts) do
            if a.en:find("%%s") or set == SETS[1] then list[#list + 1] = { Make(a, set) } end
        end
        for _, g in ipairs(GLUED) do
            local u1, e1 = Make(g[1], set)
            local u2, e2 = Make(g[3], set)
            list[#list + 1] = { u1 .. g[2] .. u2, e1 .. g[2] .. e2 }
        end
    end
    return list
end

local function Titles()
    local W, list = X.W, {}
    for _, set in ipairs(SETS) do
        for _, en in ipairs(TITLES) do list[#list + 1] = { Make({ fn = en:find("%%s") and "Lf" or "L", en = en }, set) } end
    end
    -- what the big button says for several trades: joined, longer than Bell's 120 bytes
    local uk, en = {}, {}
    for i, name in ipairs({ "Bob", "Ann", "Orgrimmar", "Zed", "Kim", "Lee", "Max", "Tom" }) do
        uk[i], en[i] = W.Lf("Accept %s from %s", "5g 20s", name), ("Accept %s from %s"):format("5g 20s", name)
    end
    list[#list + 1] = { table.concat(uk, ", "), table.concat(en, ", ") }
    return list
end

local function Plans(what, out, from)
    local W = X.W
    local DR = W.Drive
    local n, bad = 0, {}
    for _, m in ipairs(from) do
        local plan = DR.Plan                    -- the big button asks it, the bell reads what the button got
        DR.Plan = function()
            return { type = "macro", macrotext = "/wave", title = m[1], sub = "", color = "idle", marks = {}, doing = {},
                says = {}, lines = 0 }
        end
        local got = Rung(function() W.Fire("DRIVE") end)
        DR.Plan = plan
        n = n + 1
        if not Same(got, m[2]) then bad[#bad + 1] = tostring(got) .. " for " .. m[2]:sub(1, 60) end
    end
    Res(out, what .. ": every title of the big button is rung in English", n > 0 and #bad == 0,
        #bad .. " of " .. n .. ": " .. X.First(bad))
end

R.bell = function()
    local out, W, ns = {}, X.W, X.ns
    local DR = W.Drive
    if not X.listens then
        X.listens = true
        W.Listen("DRIVE_ALERT", function(text) X.heard = text end)
    end
    Res(out, "the alerts were found in Wuber's code", #H.wubAlerts >= 20, #H.wubAlerts)
    OnDuty(function()
        local alerts, titles = All(), Titles()
        Alerts("on", out, alerts)
        Plans("on", out, titles)
        if X.FULL then
            local got = Rung(function() DR.Alert(W.L["Close"] .. " " .. W.L["Reset"], "info") end)
            Res(out, "an alert with no way back to English: a plain English line, not silence",
                got ~= nil and got:find("Wuber alert (info)", 1, true) ~= nil and not ns.Cyr(got), got)
        end
        local got = Rung(function() W.Fire("DRIVE_BALLER", "Bob", 50000, {}, W.L["Close"] .. " " .. W.L["Reset"]) end)
        Res(out, "a BALLER line: English", got ~= nil and not ns.Cyr(got), got)

        -- players' own words and names: as typed, also when a word is one of ours
        local at = #H.wubSent
        local line = "Me: whisper from Вася: привіт, скільки до Штормград?"
        got = Rung(function() DR.Ring(line) end)
        Res(out, "a rider's whisper is rung as typed", got == line, got)
        got = Rung(function() DR.Alert(W.Lf("%s joined, but asked for %s.", "Вася", "Stormwind"), "info") end)
        Res(out, "a Cyrillic player's name stays, our words do not",
            got ~= nil and got:find("Вася joined, but asked for Stormwind.", 1, true) ~= nil, got)
        Typed(at)

        -- texts made while we were on, rung on hold and after off (the event keeps the text it was made with)
        local function Again(what)
            Later()
            local some = {}
            for i = 1, #alerts, 4 do some[#some + 1] = alerts[i] end
            Alerts(what, out, some)
            Plans(what, out, { titles[1], titles[2], titles[#titles] })
        end
        X.Hold(true)
        Again("held")
        X.Hold(false)
        X.Off()
        Again("off")
        X.On()
    end)
    return out
end

-- ── The month story ───────────────────────────────────────────────────────────────────────────

R.story = function()
    local out, W, ns = {}, X.W, X.ns
    local UI, Story, Core = W.UI, W.Mod("UI.Rider.Wrapped"), W.Mod("Core.Wrapped")
    local month, spam, grouped, raid = Core.Month, W.SentenceSpam, IsInGroup, IsInRaid
    Core.Month = function(y, m)
        return { year = y, month = m, name = Core.MonthName(m), rides = 5, places = 2, saved = 600, about = true,
            topDriver = "Ann-Realm" }
    end
    W.SentenceSpam = function() return false end
    IsInGroup, IsInRaid = function() return true end, function() return false end
    if not UI.IsShown() then UI.Toggle(true) end
    X.Try("trips", UI.SelectTab, "Trips")

    local function ToEnd()
        local st = Story.Story()
        for _ = 1, 12 do if st.index < #st.slides then Story.Next() end end
    end
    -- early: its last page was already open before the change
    local function Share(what, early, change, back)
        Story.Open(2026, 10)
        local st = Story.Story()
        if X.FULL then Res(out, what .. ": the story opened in Ukrainian", ns.Cyr(tostring(st.recap.name)), st.recap.name) end
        if early then ToEnd() end
        change()
        if not early then ToEnd() end
        local ok, macro, line = pcall(UI.Share.Macro, st.share)
        if ok and type(macro) == "string" then RunMacroText(macro) end
        Res(out, what .. ": the share button posts the month in English", ok and type(macro) == "string"
            and macro:find("^/p My October on Wuber: 5 summons") ~= nil and not ns.Cyr(macro .. tostring(line)), tostring(macro))
        if back then back() end
        Story.Close()
    end
    for _, early in ipairs({ false, true }) do
        local when = early and " (last page open)" or ""
        Share("on" .. when, early, function() end)
        Share("off" .. when, early, X.Off, X.On)
        Share("held" .. when, early, function() X.Hold(true) end, function() X.Hold(false) end)
        Share("/wuber language off" .. when, early, function() X.Slash("language off") X.Wait(60) end,
            function() X.Slash("language on") X.Wait(60) end)
    end
    if X.FULL then Res(out, "ours again after all of it", ns.Cyr(W.L["Close"]), W.L["Close"]) end
    Share("after 5 errors", false, function()
        for i = 1, 6 do ns.Fail("made-up story error " .. i) end
        X.Wait(100)
        Res(out, "5 errors turned the module off", not ns.On(), "")
    end)
    Core.Month, W.SentenceSpam, IsInGroup, IsInRaid = month, spam, grouped, raid
    return out
end

-- ── A Wuber without one of the send functions (flow_wub.py missing()) ─────────────────────────

-- English words, one report, English alerts and saved texts: "" when all is well, else what is not.
function M.stepsAside()
    local W, ns, bad = X.W, X.ns, {}
    local function Want(ok, what) if not ok then bad[#bad + 1] = what end end
    Want(not ns.On(), "the module is on")
    Want(not ns.Shown(), "our words are in")
    Want(W.L["Close"] == "Close", "W.L gives " .. tostring(W.L["Close"]))
    local ok, t = pcall(W.Lf, "%d min ago", 3)
    Want(ok and t == "3 min ago", "W.Lf gives " .. tostring(t))
    local _, _, guards = ns.FieldCount()
    Want(guards == 0, guards .. " guards left in")
    SlashCmdList.UADD("wub off") X.Wait(30)
    SlashCmdList.UADD("wub on") X.Wait(30)
    Want(W.L["Close"] == "Close", "after /uadd wub on W.L gives " .. tostring(W.L["Close"]))
    if type(W.Fire) == "function" and type(W.Drive.Ring) == "function" then
        OnDuty(function()
            local got = Rung(function() W.Drive.Alert(W.Lf("%s joined, but asked for %s.", "Bob", "Stormwind"), "info") end)
            Want(got ~= nil and got:find("Bob joined, but asked for Stormwind.", 1, true) ~= nil, "rung: " .. tostring(got))
        end)
    end
    return table.concat(bad, "; ")
end
