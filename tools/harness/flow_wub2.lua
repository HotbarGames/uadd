-- flow_wub.py steps: the three popups, the settings page, the block list, "free", half lines. After flow_wub.lua.
local H = HARNESS
local M = H.wub
local R, X = M.R, M._
local Res, Wait, Try = X.Res, X.Wait, X.Try

local function Popup()
    for i = 1, 4 do
        local d = _G["StaticPopup" .. i]
        if d:IsShown() then return d end
    end
end
local function Lines(d)
    local out = { d.text }
    for b = 1, 3 do
        local btn = d["button" .. b]
        if btn:IsShown() then out[#out + 1] = btn.label end
    end
    return out
end
local function Read(d)
    local t = {}
    for _, fs in ipairs(Lines(d)) do t[#t + 1] = fs:GetText() end
    return t
end
-- state: "uk" (each line Ukrainian, in a Cyrillic font) or "en" (no Cyrillic)
local function Judge(out, what, d, state)
    local ns, bad = X.ns, {}
    for _, fs in ipairs(Lines(d)) do
        local t = fs:GetText() or ""
        if state == "en" and ns.Cyr(t) then bad[#bad + 1] = t:sub(1, 80) end
        if state == "uk" and X.FULL and (not ns.Cyr(t) or X.Half(t)) then bad[#bad + 1] = t:sub(1, 80) end
        if ns.Cyr(t) and not X.CyrFont(fs) then bad[#bad + 1] = "box " .. t:sub(1, 60) end
    end
    Res(out, what, #bad == 0, X.First(bad))
end

local function Walk(out, name, ask)
    local W = X.W
    for _, d in ipairs({ 1, 2, 3, 4 }) do _G["StaticPopup" .. d]:Hide() end
    ask()
    Wait(20)
    local d = Popup()
    Res(out, name .. ": the game shows it", d ~= nil, "no popup on screen")
    if not d then return end
    Judge(out, name .. ": ours, Cyrillic font", d, "uk")
    local was = Read(d)
    X.Hold(true)
    Judge(out, name .. ": English while held", d, "en")
    X.Hold(false)
    Judge(out, name .. ": ours after release", d, "uk")
    Res(out, name .. ": the same words after release", table.concat(Read(d), "|") == table.concat(was, "|"),
        table.concat(Read(d), "|"):sub(1, 200))
    X.Off()
    Judge(out, name .. ": English at off", d, "en")
    d:Hide()
    ask()
    Wait(20)
    d = Popup()
    if d then Judge(out, name .. ": asked again while off, English", d, "en") d:Hide() end
    X.On()
end

R.popups = function()
    local out, W = {}, X.W
    local DR, D = W.Drive, W.Driver
    Try("show", W.UI.Toggle, true)
    Walk(out, "public invites question", function()
        DR.opts().autoPublic = false
        DR.SetAutoPublic(true)
    end)
    local count, role = DR.UnfinishedCount, D.Role
    DR.UnfinishedCount = function() return 2 end
    Walk(out, "close the shift question", function()
        D.Role = function() return "driver" end
        if not D.SetOnline then return end
        local open, mode = DR.IsOpen, DR.Mode           -- an open shift as a driver: the close asks first
        DR.IsOpen, DR.Mode = function() return true end, function() return "sell" end
        D.SetOnline(false)
        DR.IsOpen, DR.Mode = open, mode
    end)
    DR.UnfinishedCount, D.Role = count, role
    -- The alert character's question comes with another player's message (Drive/Bell.lua): its entry is shown here as
    -- the game would, its words read from Wuber's table when it is asked, as Wuber does.
    Walk(out, "alert character question", function()
        StaticPopupDialogs[DR.ALERT_POPUP] = {
            text = W.L["Alert character"] .. ": 1\n\n" .. W.L["This is my alert window"],
            button1 = W.L["Yes"], button2 = W.L["No"],
        }
        StaticPopup_Show(DR.ALERT_POPUP)
    end)
    DR.opts().autoPublic = false
    return out
end

local function Controls()
    local st = X.W.Mod("UI.Settings.Rows").st
    return st.controls, st
end

R.settings = function()
    local out, W, ns = {}, X.W, X.ns
    Try("settings", W.UI.OpenSettings)
    local c, st = Controls()
    local Find = W.Mod("UI.Settings.Find")
    local w = c["drive.writeEnglish"]
    Res(out, "'write in English' is grey and on", w and w.disabled == true and w.on ~= false, w and tostring(w.disabled))
    Res(out, "its words say why, in ours", w and ns.Cyr(w.row.desc:GetText() or ""), w and w.row.desc:GetText())
    Res(out, "the language switch is offered", c.showEnglish ~= nil and W.Locale.Offered() == true, tostring(c.showEnglish))
    -- the search, by each row's own name with its capital Cyrillic letter
    -- (a row Wuber itself does not offer, in English, is not asked for)
    local function Hits()
        local got = {}
        for i, rec in ipairs(st.index) do
            for _, m in ipairs(Find.match(rec.label) or {}) do if m.rec == rec then got[i] = rec.label end end
        end
        return got
    end
    local ours = Hits()
    X.Off()
    local english = Hits()
    X.On()
    c, st = Controls()
    local n, miss = 0, {}
    for i, label in pairs(english) do
        n = n + 1
        if not ours[i] then miss[#miss + 1] = label end
    end
    Res(out, "search finds each row by its Ukrainian name", n > 20 and #miss == 0, n .. " rows; " .. X.First(miss))
    local why = Find.why({ ("ї"):rep(200) })
    Res(out, "a long search word is not cut inside a letter", not why or not why:find("\209$"), why and #why)
    local function Badge() st.lastBadge = nil W.UI.UpdateSettings() return st.badgeName:GetText() or "" end
    Res(out, "badge name is ours", ns.Cyr(Badge()), Badge())
    X.Hold(true)
    Res(out, "badge name English while held", not ns.Cyr(Badge()), Badge())
    X.Hold(false)
    Res(out, "badge name ours after release", ns.Cyr(Badge()), Badge())
    st.lastBadge = nil
    X.Off()
    Res(out, "badge name English at off, also drawn again", not ns.Cyr(st.badgeName:GetText() or "") and not ns.Cyr(Badge()),
        st.badgeName:GetText())
    X.On()
    c = Controls()
    X.Slash("language off") Wait(60)
    X.English(out, "/wuber language off")
    Res(out, "/wuber language off: Wuber's own choice saved, its font back",
        WuberDB.showEnglish == true and X.T.poppins ~= false, tostring(WuberDB.showEnglish))
    X.Slash("language on") Wait(60)
    X.Ours(out, "/wuber language on")
    if c.showEnglish and c.showEnglish.put then
        c.showEnglish.put(true, c.showEnglish) Wait(60)
        X.English(out, "the language switch turned to English")
        c.showEnglish.put(false, c.showEnglish) Wait(60)
        X.Ours(out, "the language switch turned back")
    end
    WuberDB.showEnglish = nil
    ns.Sync() Wait(30)
    return out
end

R.blocked = function()
    local out, W, ns, T = {}, X.W, X.ns, X.T
    local DR = W.Drive
    Try("console", W.UI.ShowDrive, "console")
    local free = DR.NONPAY_REASON
    local bl = DR.db.blocklist
    for k in pairs(bl) do bl[k] = nil end
    local reason = "abused Scroll of Liminal Passage"
    bl.ann = { name = "Ann", reason = reason, at = "24 Dec" }
    bl.bob = { name = "Bob", reason = "spams my chat", at = "24 Dec" }
    bl.cid = { name = "Cid", reason = free .. " (5g 20s)", at = 1766530800 }
    bl.dan = { name = "Dan", reason = free .. " (free)", at = "03 Jan" }
    Try("blocked", W.UI.ShowDrive, "blocked") Wait(20)
    local function Shown()
        local got, seen = {}, {}
        local function walk(f, d)
            if d > 14 or type(f) ~= "table" or seen[f] then return end
            seen[f] = true
            local e, why = rawget(f, "entry"), rawget(f, "why")
            if type(e) == "table" and e.key and why and why.GetText and f:IsShown() then got[e.key] = why:GetText() end
            if f.GetChildren then for _, ch in ipairs({ f:GetChildren() }) do walk(ch, d + 1) end end
        end
        walk(UIParent, 0)
        return got
    end
    local on = Shown()
    Res(out, "the block list shows four riders", on.ann and on.bob and on.cid and on.dan, "")
    Res(out, "Wuber's own reason and its date are ours", on.ann and ns.Cyr(on.ann) and not X.Half(on.ann), on.ann)
    Res(out, "an unpaid reason with money is ours", on.cid and ns.Cyr(on.cid) and not X.Half(on.cid), on.cid)
    Res(out, "a typed reason keeps the whole line English", on.bob and not ns.Cyr(on.bob), on.bob)
    X.Hold(true)
    local held = Shown()
    local bad = {}
    for k, t in pairs(held) do if ns.Cyr(t) then bad[#bad + 1] = k .. " " .. t end end
    Res(out, "the block list is English while held", #bad == 0, X.First(bad))
    X.Hold(false)
    Res(out, "saved reasons and dates stay as they were", bl.ann.reason == reason and bl.ann.at == "24 Dec"
        and bl.cid.reason == free .. " (5g 20s)" and tostring(bl.cid.at) == "1766530800",     -- Wuber keeps digits
        tostring(bl.ann.reason) .. " | " .. tostring(bl.cid.reason) .. " | " .. tostring(bl.cid.at))
    X.Off()
    local list = DR.BlockedList("ann")
    Res(out, "off: the block list gives Wuber's own words", list and list[1] and list[1].reason == reason,
        list and list[1] and list[1].reason)
    X.On()
    for k in pairs(bl) do bl[k] = nil end
    return out
end

local FREE = "безкоштовно"
R.free = function()
    local out, W, ns, T = {}, X.W, X.ns, X.T
    local f = CreateFrame("Frame", nil, UIParent)
    local fs = T.Text(f, "body", "white", "LEFT", "bold")
    local function Shows(what, text, want)
        fs:SetText(text)
        Res(out, what, fs:GetText() == want, fs:GetText())
    end
    Shows("the price 'free' alone is ours", "free", FREE)
    X.Hold(true) Res(out, "'free' English while held", fs:GetText() == "free", fs:GetText())
    X.Hold(false) Res(out, "'free' ours after release", fs:GetText() == FREE, fs:GetText())
    Shows("coloured 'free' is ours", "|cffffd100free|r", "|cffffd100" .. FREE .. "|r")
    Shows("'free' with a price", "free - 5g", FREE .. " - 5g")
    Shows("'free' after a name", "Bob · free", "Bob · " .. FREE)
    local line = W.Lf("To %s", W.PlaceLabel("Stormwind")) .. " · free"
    Shows("a driver's line 'To <place> · free' is left as he wrote it", line, line)
    Shows("'free' inside a sentence stays", "feel free to ask", "feel free to ask")
    f.note = fs
    Shows("a driver's note that is the word 'free' stays", "free", "free")
    f.note = nil
    fs:SetText("") X.Hold(true) fs:SetText("free") X.Hold(false)
    Res(out, "'free' set while held is ours on release", fs:GetText() == FREE, fs:GetText())
    Res(out, "W.Money stays English (it is sent and read back)", W.Money(0) == "free", W.Money(0))
    f:Hide()
    return out
end

R.halves = function()
    local out, W, ns = {}, X.W, X.ns
    local function Whole(what, t, uk)
        local good
        if uk then good = ns.Cyr(t) and not X.Half((t:gsub("Bob", ""))) else good = not ns.Cyr(t) end
        Res(out, what, good, t)
    end
    local blocked = "%s is blocked (%s). Click to undo."
    Whole("a number in a slot: ours", W.Lf("%d min ago", 3), true)
    Whole("a player's name in a slot: ours", W.Lf(blocked, "Bob", "abused Scroll of Liminal Passage"), true)
    Whole("a typed reason (English words) keeps the line English", W.Lf(blocked, "Bob", "spams my chat"), false)
    Whole("a place with a Ukrainian name: ours", W.Lf("To %s", W.PlaceLabel("Stormwind")), true)
    Whole("a place with no Ukrainian name keeps the line English", W.Lf("To %s", W.PlaceLabel("Bob's hut")), false)
    Whole("an English time in a slot keeps the line English", W.Lf("%s saved", "5 min"), false)
    Whole("Wuber's own time in a slot: ours", W.Lf("%s saved", W.Lf("%d min", 5)), true)
    Whole("'free' in a slot: ours", W.Lf("To %s", "free"), true)
    Whole("coloured 'free' in a slot: ours", W.Lf("To %s", "|cffffd100free|r"), true)
    local fs = X.T.Text(CreateFrame("Frame", nil, UIParent), "body", "white", "LEFT", "bold")
    X.Hold(true)
    fs:SetText(W.Lf("to %s · %s", W.PlaceLabel("Stormwind"), W.Lf("up to %s", "4g")))
    Whole("a line with a filled price, made while held: English", fs:GetText(), false)
    X.Hold(false)
    Whole("a line with a filled price, made while held: ours on release", fs:GetText(), true)
    for _, n in ipairs({ 1, 2, 5, 11, 21 }) do
        local t = W.Plural(n, "%s summon", "%s summons")
        Res(out, "plural " .. n .. ": ours, shows the number", ns.Cyr(t) and t:find(tostring(n), 1, true), t)
    end
    local got = {}
    local add = DEFAULT_CHAT_FRAME.AddMessage
    DEFAULT_CHAT_FRAME.AddMessage = function(_, m) got[#got + 1] = m end
    W.Print("The Wuber channel has a password; requests still work by whisper.")
    Res(out, "a chat line with no key: ours whole", got[1] and ns.Cyr(got[1]) and not X.Half((got[1]:gsub("^.-|r: ", ""))), got[1])
    got = {}
    W.Print("|cfff9c53e" .. W.L["alert"] .. "|r: Bob asked for a summon")
    Res(out, "an English sentence behind our heading: the whole line English", got[1] and not ns.Cyr(got[1]), got[1])
    DEFAULT_CHAT_FRAME.AddMessage = add
    return out
end

R.built_held = function()
    local out = {}
    X.Hold(true)
    M.tour()
    X.English(out, "pages first built while held")
    X.Hold(false)
    Wait(80)
    M.tour()
    local c = X.Ours(out, "released, after building while held")
    if H.wubNormal then
        local left = {}
        for t in pairs(c.latin) do
            -- "matches: word" is a search hit's line, drawn anew at the next search
            if not H.wubNormal[t] and not t:find("^matches: ") then left[#left + 1] = t:sub(1, 80) end
        end
        table.sort(left)
        Res(out, "built while held: nothing left English that is ours in a normal run", #left == 0,
            #left .. ": " .. X.First(left, 5))
    end
    X.Off()
    M.tour()                              -- as the player sees them: opened again
    X.English(out, "off, pages built while held")
    X.On()
    return out
end
