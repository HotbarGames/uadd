-- Steps 5-12 of flow_lim.py (the second half of flow_lim.lua, split for the 300-line budget): same game, same helpers
-- (HARNESS.lim.h, exported by flow_lim.lua). Loaded by flow_lim.py right after flow_lim.lua. No English of the addon here.
local H = HARNESS
local M, R = H.lim, H.lim.R
local h = M.h
local Res, CyrFont, HasCyr, Half, All, Find, Click = h.Res, h.CyrFont, h.HasCyr, h.Half, h.All, h.Find, h.Click
local EnglishLeft, Ref, Uk, TipLine = h.EnglishLeft, h.Ref, h.Uk, h.TipLine
local U, ns

R[5] = function()
    local out = {}
    LimApi.resting = false
    SlashCmdList.LIMINALPASSAGE("record")
    M.wait(0.2)
    local want = Uk("s_rest")
    local foot = want and Find(want)
    Res(out, "status line: the footer label is ours", foot ~= nil, want)
    Res(out, "status line: in a Cyrillic font", foot ~= nil and CyrFont(foot), "")
    local box = foot and foot:GetParent()
    local enter = box and box:GetScript("OnEnter")
    if enter then enter(box) end
    local title, line = TipLine(1), TipLine(2)
    Res(out, "status tooltip: title ours", title == Uk("tip_title", 2) and title ~= nil, title)
    Res(out, "status tooltip: the status line is the same as the label", line == want, line)
    if box and box:GetScript("OnLeave") then box:GetScript("OnLeave")(box) end
    local cur = Find(Uk("b_zone") or "")
    local clicked = cur and Click(cur)
    M.wait(0.2)
    local now = ""
    for _, fs in ipairs((All())) do if fs == foot then now = fs:GetText() or "" end end
    Res(out, "Select writes the status too: ours or whole English, never half", clicked and not Half(now) and now ~= "", now)
    Res(out, "Select's status is ours", M.ISUK[now] ~= nil, now)
    return out
end

R[6] = function()
    local out = {}
    local btn = Find(Uk("b_compact") or "")
    Res(out, "compact mode: the button is ours", btn ~= nil, "")
    if btn then Click(btn) end
    M.wait(0.3)
    local left = EnglishLeft()
    Res(out, "compact mode: nothing English left", #left == 0, left[1])
    local full = Find(Uk("b_full") or "")
    Res(out, "compact mode: its button now says the other word, ours", full ~= nil, "")
    local half = {}
    for _, fs in ipairs((All())) do if Half(fs:GetText() or "") then half[#half + 1] = fs:GetText() end end
    Res(out, "compact mode: no half line", #half == 0, half[1])
    if full then Click(full) end
    M.wait(0.3)
    Res(out, "back to the full planner: nothing English left", #EnglishLeft() == 0, EnglishLeft()[1])
    return out
end

R[7] = function()
    local out = {}
    LiminalPassageFrame:Show()
    M.wait(0.2)
    local W, calls = ns.Words, 0
    local real = W.Translate
    W.Translate = function(...) calls = calls + 1 return real(...) end
    local seen
    for _ = 1, 60 do
        H.step(0.05)
        local l = EnglishLeft()
        if #l > 0 then seen = seen or l[1] end
    end
    W.Translate = real
    Res(out, "per-second redraw: no English frame seen in 3 seconds", seen == nil, seen)
    Res(out, "per-second redraw: cheap (translate calls in 3 s)", calls <= 400, calls)
    return out
end

R[8] = function()
    local out = {}
    local pre = rawget(_G, "LiminalPassageTemplateFrame")
    local btn = Find(Uk("b_edit") or "")
    local clicked = btn and Click(btn)
    M.wait(0.4)
    local fr = rawget(_G, "LiminalPassageTemplateFrame")
    Res(out, "late template window made on the first click", pre == nil and fr ~= nil, tostring(clicked))
    if not fr then return out end
    local fss, boxes = All(fr)
    local n, nocyr, tokens = 0, {}, false
    for _, fs in ipairs(fss) do
        local t = fs:GetText() or ""
        if M.ISUK[t] then n = n + 1 if not CyrFont(fs) then nocyr[#nocyr + 1] = t end end
        if t:find("{scroll}", 1, true) then tokens = true end
    end
    Res(out, "template window: its texts are ours (count)", n >= 5, n)
    Res(out, "template window: Cyrillic font on each", #nocyr == 0, nocyr[1])
    Res(out, "template window: nothing English of the data left", #EnglishLeft(fr) == 0, EnglishLeft(fr)[1])
    Res(out, "template window: the {tokens} stay as written", tokens, "")
    local bad
    for _, b in ipairs(boxes) do if HasCyr(b:GetText()) then bad = b:GetText() end end
    Res(out, "template window: the edit box is untouched", bad == nil and #boxes >= 1, bad)
    local _, mainboxes = All(LiminalPassageFrame)
    local mbad
    for _, b in ipairs(mainboxes) do if HasCyr(b:GetText()) then mbad = b:GetText() end end
    Res(out, "main window: its edit boxes are untouched", mbad == nil and #mainboxes >= 5, mbad)
    local half = {}
    for _, fs in ipairs(fss) do if Half(fs:GetText() or "") then half[#half + 1] = fs:GetText() end end
    Res(out, "template window: no half line (the language word glued on)", #half == 0, half[1])
    fr:Hide()
    return out
end

local function Tip(owner, enter)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    enter(owner)
    local t = {}
    for i = 1, 6 do t[i] = TipLine(i) end
    GameTooltip:Hide()
    return t
end

R[9] = function()
    local out = {}
    local mb = rawget(_G, "LiminalPassageMinimapButton")
    local t = mb and Tip(mb, function(o) o:GetScript("OnEnter")(o) end) or {}
    Res(out, "minimap button tooltip: its name stays", t[1] == "Liminal Passage", t[1])
    local ok = true
    for i, name in ipairs({ "n2", "n3", "n4", "n5" }) do
        if t[i + 1] ~= Uk(name) or not t[i + 1] then ok = false end
    end
    Res(out, "minimap button tooltip: the four lines are ours", ok, table.concat(t, " | "))
    local mapbtn
    for _, fs in ipairs((All(WorldMapFrame))) do if fs:GetText() == "Liminal Passage" then mapbtn = fs:GetParent() end end
    Res(out, "World Map button is there and keeps its name", mapbtn ~= nil, "")
    if mapbtn and mapbtn:GetScript("OnEnter") then
        local m = Tip(mapbtn, function(o) o:GetScript("OnEnter")(o) end)
        Res(out, "World Map button tooltip: its name stays, the help line ours", m[1] == "Liminal Passage" and m[2] == Uk("m3"), table.concat(m, " | "))
    end
    local pin = CreateFrame("Frame", nil, UIParent)
    pin.stop = { name = "Quix Keeper", faction = "Alliance", kind = "inn", evidence = "database" }
    local mix = LiminalPassagePinMixin
    local function Pin() return Tip(pin, function(o) mix.OnMouseEnter(o) end) end
    M.names = {}
    local unknown = Pin()
    Res(out, "pin tooltip: a faction no source knows: the line stays whole English", unknown[2] ~= nil and not HasCyr(unknown[2]), unknown[2])
    Res(out, "pin tooltip: the help line is ours", unknown[3] == Uk("m6"), unknown[3])
    M.names = { Alliance = "Альянс" }
    local known = Pin()
    Res(out, "pin tooltip: faction known: never half", known[2] ~= nil and not Half(known[2]), known[2])
    M.names = {}
    return out
end

R[10] = function()
    local out = {}
    -- glued line: the faction chip (a game name and the addon's word)
    LimApi.faction = "Wibbletown"
    M.wait(1.3)
    local chip
    for _, fs in ipairs((All())) do if (fs:GetText() or ""):find("^Wibbletown") then chip = fs:GetText() end end
    Res(out, "glued chip: a name no source knows: the whole line English", chip ~= nil and not HasCyr(chip), chip)
    LimApi.faction = "Alliance"
    M.names = { Alliance = "Альянс" }
    M.wait(1.3)
    local bad
    for _, fs in ipairs((All())) do if Half(fs:GetText() or "") then bad = fs:GetText() end end
    Res(out, "glued chip: all pieces known: never half", bad == nil, bad)
    -- a recorded spot: the saved line has a game name inside
    M.names = {}
    LimApi.resting = true
    SlashCmdList.LIMINALPASSAGE("record")
    M.wait(0.2)
    local foot
    for _, fs in ipairs((All())) do local t = fs:GetText() or "" if t:find("Quix Inn", 1, true) then foot = t end end
    Res(out, "recorded spot: no source knows its name: the whole line English", foot ~= nil and not HasCyr(foot), foot)
    M.names = { ["Quix Inn"] = "Квікс" }
    SlashCmdList.LIMINALPASSAGE("record")
    M.wait(0.2)
    local bad2
    for _, fs in ipairs((All())) do local t = fs:GetText() or "" if Half(t) then bad2 = t end end
    Res(out, "recorded spot: name known: never half", bad2 == nil, bad2)
    M.names = {}
    LimApi.resting = false
    return out
end

R[11] = function()
    local out = {}
    LimApi.sent = {}
    local search = Find(Uk("b_search") or "")
    Click(search)
    M.wait(0.2)
    local q = LimApi.sent[#LimApi.sent]
    Res(out, "the /who query sent is English", q ~= nil and not HasCyr(q), q)
    LimApi.whoRows = { { fullName = "Quixa-Realm", level = 33, classStr = "Mage", area = "Quixton Vale", fullGuildName = "",
        raceStr = "Human", gender = 3, filename = "MAGE" } }
    H.fire("WHO_LIST_UPDATE")
    M.wait(0.3)
    local row
    for _, fs in ipairs((All())) do if (fs:GetText() or ""):find("Quixa", 1, true) then row = fs end end
    Res(out, "a /who result row shows the player's name as it is", row ~= nil and row:GetText():find("Quixa-Realm", 1, true) ~= nil, row and row:GetText())
    if row then
        local b = row:GetParent()
        while b and not b:GetScript("OnClick") do b = b:GetParent() end
        if b then b:GetScript("OnClick")(b, "LeftButton") M.wait(0.1) end
    end
    LimApi.tell = nil
    local tw = Find(Uk("b_template") or "")
    Click(tw)
    M.wait(0.2)
    local tell = LimApi.tell
    Res(out, "the whisper made for another player is English", tell ~= nil and not HasCyr(tell[2]) and not HasCyr(tell[1]),
        tell and tell[2])
    return out
end

R[12] = function()
    local mt = getmetatable(ns.LIM)
    setmetatable(ns.LIM, { __index = function() error("lim: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.LIM, mt)
    M.wait(0.3)
    LiminalPassageFrame:Hide() LiminalPassageFrame:Show()
    M.wait(1.3)
    local ours = 0
    for _, fs in ipairs((All())) do if M.ISUK[fs:GetText() or ""] then ours = ours + 1 end end
    return Res({}, "5 errors turn the module off, English back", not ns.On() and ours == 0, tostring(ns.On()) .. " | " .. ours)
end

for n = 5, 12 do                               -- the module's tables are looked up when a step runs
    local f = R[n]
    R[n] = function() U, ns = UADD, H.ns.UADD_LiminalPassage return f() end
end
