-- flow_wub.py steps: everything that leaves the screen or is saved, errors, another addon's wrap, the audit recipe.
-- After flow_wub.lua.
local H = HARNESS
local M = H.wub
local R, X = M.R, M._
local Res, Wait, Try = X.Res, X.Wait, X.Try

local function CyrIn(v, path, out, seen, d)
    local ns = X.ns
    if type(v) == "string" then
        if ns.Cyr(v) then out[#out + 1] = path .. " = " .. v:sub(1, 80) end
    elseif type(v) == "table" and d < 12 and not seen[v] then
        seen[v] = true
        for k, x in pairs(v) do
            CyrIn(k, path .. " key", out, seen, d + 1)
            CyrIn(x, path .. "." .. tostring(k), out, seen, d + 1)
        end
    end
end
local function Saved()
    local out = {}
    CyrIn(WuberDB, "WuberDB", out, {}, 0)
    CyrIn(WuberCharDB, "WuberCharDB", out, {}, 0)
    return out
end

-- Press what only changes a setting or restores one: every Reset button of the settings page.
local function Resets()
    local n, seen = 0, {}
    local function Walk(f, d)
        if d > 14 or seen[f] then return end
        seen[f] = true
        if f.GetObjectType and f:GetObjectType() == "Button" and f.GetScript then
            local text = f.label and f.label.GetText and f.label:GetText() or f.GetText and f:GetText()
            local reset = X.W.L["Reset"]
            if type(text) == "string" and (text == "Reset" or text == reset) then
                local fn = f:GetScript("OnClick")
                if fn then pcall(fn, f, "LeftButton") n = n + 1 Wait(3) end
            end
        end
        if f.GetChildren then for _, c in ipairs({ f:GetChildren() }) do Walk(c, d + 1) end end
    end
    Walk(UIParent, 0)
    return n
end

local function Switches()
    local st = X.W.Mod("UI.Settings.Rows").st
    local n = 0
    for key, c in pairs(st.controls) do
        if key ~= "showEnglish" and type(c) == "table" and type(c.put) == "function" and not c.disabled and c.on ~= nil then
            local was = c.on
            pcall(c.put, not was, c) pcall(c.put, was, c)
            n = n + 1
        end
    end
    Wait(20)
    return n
end

R.sends = function()
    local out, W, ns, U = {}, X.W, X.ns, X.U
    local DR, UI = W.Drive, W.UI
    local sent = H.wubSent
    M.tour()
    local switches, resets = 0, 0
    Try("settings", UI.OpenSettings)
    pcall(function() switches = Switches() end)
    pcall(function() resets = Resets() end)
    pcall(function()
        local set = W.Mod("UI.Settings.Rows").st.controls["drive.thankText"]
        if set and set.reset then set.reset() end
    end)
    Res(out, "settings walked (switches flipped and back)", switches > 3, switches .. " switches, " .. resets .. " Reset buttons")

    -- Wuber's own lines to a rider: written, put into the chat box, sent by itself
    Res(out, "Wuber writes to other players in English", DR.WritesEnglish() == true, tostring(DR.WritesEnglish()))
    local lines = {}
    local rider = { name = "Bob-Realm", key = "bob-realm", dest = "Stormwind", state = "accepted", at = W.Now() - 100 }
    for _, kind in ipairs({ "greet", "next", "invite", "thanks", "busy", "price", "here", "queue", "pay" }) do
        local ok, line = pcall(DR.Text, kind, rider)
        if ok and type(line) == "string" and line ~= "" then
            lines[#lines + 1] = line
            C_ChatInfo.SendChatMessage(line, "WHISPER", nil, "Bob")
            rider.boxed = nil
            pcall(DR.OpenBox, rider, kind)
        end
    end
    Wait(20)
    Res(out, "the rider lines were made", #lines >= 2, #lines)

    -- Share lines, the alert, a block, the reports: each must give a line, and give it in English
    local function Line(what, fn)
        local ok, a, b = pcall(fn)
        Res(out, what .. " gives a line", ok and type(a) == "string" and a ~= "", ok and type(a) or tostring(a))
        if ok and type(a) == "string" then
            C_ChatInfo.SendChatMessage(a, "PARTY")
            Res(out, what .. " is English", not ns.Cyr(a) and not ns.Cyr(tostring(b)), a)
        end
    end
    local spam = W.SentenceSpam
    W.SentenceSpam = function() return false end
    Line("the 'summoned to' share line", function()
        return UI.FlexText({ dest = "Stormwind", summoner = "Ann", saved = 600, raw = {} })
    end)
    Line("'My month on Wuber'", function()
        return W.Mod("UI.Rider.Wrapped").ShareText({ rides = 5, saved = 600, about = true, topDriver = "Ann-Realm",
            name = W.LC("month", "October") })
    end)
    local grouped, inRaid = IsInGroup, IsInRaid
    IsInGroup, IsInRaid = function() return true end, function() return false end
    Line("the share button's macro", function()
        local pill = CreateFrame("Frame", nil, UIParent)
        UI.Share.Register(pill, function() return W.Lf("Looking for 2 clickers for Warlock summons!") end)
        local macro, line = UI.Share.Macro(pill)
        pill:Hide()
        return macro, line
    end)
    IsInGroup, IsInRaid = grouped, inRaid
    W.SentenceSpam = spam
    Line("the Improve report", function() return UI.Bug.ImproveReport() end)
    Line("the Net report", function() return UI.Bug.NetReport() end)

    local active, bell = DR.Active, W.db.drive.bell
    DR.Active = function() return true end
    W.db.drive.bell = W.db.drive.bell or {}
    local was = W.db.drive.bell.name
    W.db.drive.bell.name = "Otheralt"
    local before = #sent
    local alert = W.Lf("%d min ago", 3)
    local ok, rang = pcall(DR.Ring, alert, true)
    Wait(120)
    local got
    for i = before + 1, #sent do
        if sent[i][1]:find("AddonMessage") and sent[i][2]:find("^BE~1~") and sent[i][2]:find("min ago", 1, true) then got = sent[i][2] end
    end
    Res(out, "the alert to the alert character goes out, in English", ok and got ~= nil,
        tostring(rang) .. " " .. tostring(got) .. " from " .. alert)
    DR.Active, W.db.drive.bell.name = active, was
    if not bell then W.db.drive.bell = nil end

    for k in pairs(DR.db.blocklist) do DR.db.blocklist[k] = nil end
    local reason = W.L["abused Scroll of Liminal Passage"]
    pcall(DR.Blacklist, "Zed-Realm", reason, false, nil, false)      -- as Wuber's own scroll blocks call it
    local e
    for _, v in pairs(DR.db.blocklist) do e = v end
    Res(out, "a block with our reason saves it in English", e and type(e.reason) == "string" and not ns.Cyr(e.reason),
        e and e.reason)
    Wait(200)

    local addon, chat, bad = 0, 0, {}
    for _, s in ipairs(sent) do
        if s[1]:find("AddonMessage") then addon = addon + 1
        elseif not ns.Cyr(s[2]) and s[2]:find("%a%a%a") then chat = chat + 1 end
        if ns.Cyr(s[2]) then bad[#bad + 1] = s[1] .. ": " .. s[2]:sub(1, 80) end
    end
    Res(out, "sends really happen in this run", addon >= 1 and chat >= 5, addon .. " addon messages, " .. chat .. " English chat texts")
    Res(out, "nothing Ukrainian is sent, typed into chat or put in a macro", #bad == 0, #bad .. ": " .. X.First(bad))
    local saved = Saved()
    Res(out, "nothing Ukrainian is saved", #saved == 0, #saved .. ": " .. X.First(saved))
    return out
end

-- Another addon wraps W.Lf over ours; off and on: Wuber's lines still come out, ours never wrapped twice.
R.wrapped = function()
    local out, W, ns = {}, X.W, X.ns
    local ours = W.Lf
    local calls = 0
    W.Lf = function(...) calls = calls + 1 return ours(...) end
    local top = W.Lf
    X.Off()
    local _, buried = ns.FieldCount()
    Res(out, "off under another addon's wrap: ours is marked as lying under it", buried >= 1, buried)
    -- not marked: the next on wraps over its wrap and every call loops for ever, so the step stops here
    if buried < 1 then W.Lf = ours return out end
    local ok, t = pcall(W.Lf, "%d min ago", 3)
    Res(out, "off under another addon's wrap: English, its wrap kept", ok and t == "3 min ago" and W.Lf == top, tostring(t))
    X.On()
    ok, t = pcall(W.Lf, "%d min ago", 3)
    Res(out, "on again under it: ours", ok and type(t) == "string" and ns.Cyr(t), tostring(t))
    X.Off()
    ok, t = pcall(W.Lf, "%d min ago", 3)
    Res(out, "off again: English", ok and t == "3 min ago", tostring(t))
    W.Lf = ours
    X.On()
    return out
end

R.errors = function()
    local out, W, ns, T = {}, X.W, X.ns, X.T
    M.tour()
    for i = 1, 6 do ns.Fail("made-up error " .. i) end
    Wait(100)
    Res(out, "5 errors turn the module off", not ns.On(), ns.Status())
    X.English(out, "after 5 errors")
    Res(out, "after 5 errors: Wuber's font back", T.poppins ~= false, tostring(T.poppins))
    return out
end

local function Copy(v, seen)
    if type(v) ~= "table" then return v end
    seen = seen or {}
    if seen[v] then return seen[v] end
    local t = {}
    seen[v] = t
    for k, x in pairs(v) do t[k] = Copy(x, seen) end
    return t
end
local function Differs(a, b, path, out, seen)
    if type(a) ~= "table" or type(b) ~= "table" then
        if a ~= b then out[#out + 1] = path .. " " .. tostring(a) .. " -> " .. tostring(b) end
        return out
    end
    if seen[b] then return out end
    seen[b] = true
    for k, v in pairs(a) do Differs(v, b[k], path .. "." .. tostring(k), out, seen) end
    for k, v in pairs(b) do if a[k] == nil then out[#out + 1] = path .. "." .. tostring(k) .. " new " .. tostring(v) end end
    return out
end

-- UADD_Wuber/SelfTest.lua under /uadd audit wub, on a game where no window was opened yet.
R.audit = function()
    local out, U = {}, X.U
    local recipe = U.SelfTestRecipes and U.SelfTestRecipes().wub
    Res(out, "UADD_Wuber has a self-test recipe", recipe ~= nil, "")
    if not recipe then return out end
    Wait(100)
    local db, char = Copy(WuberDB), Copy(WuberCharDB or {})
    local sent = #H.wubSent
    local shown = WuberFrame and WuberFrame:IsShown() and true or false
    SlashCmdList.UADD("audit wub")
    H.pump(20000, function() return not U.SelfTestBusy() end, 0.05)
    Wait(100)
    local rec = U.SelfTestLast() or {}
    local m = rec.modules and (rec.modules.wub or rec.modules[1]) or {}
    Res(out, "the run ends", not U.SelfTestBusy(), "")
    Res(out, "the window opened and its pages were read", not m.err and (m.pages or m.n or 1) ~= 0, tostring(m.err))
    local bad = {}
    for i = sent + 1, #H.wubSent do
        if H.wubSent[i][1] ~= "C_ChatInfo.SendAddonMessage" then bad[#bad + 1] = H.wubSent[i][1] .. ": " .. H.wubSent[i][2]:sub(1, 60) end
    end
    Res(out, "the audit writes nothing into chat and sends no whisper", #bad == 0, X.First(bad))
    local d = Differs(db, WuberDB, "WuberDB", {}, {})
    Differs(char, WuberCharDB or {}, "WuberCharDB", d, {})
    table.sort(d)
    Res(out, "WuberDB is as it was before the audit", #d == 0, #d .. ": " .. X.First(d, 8))
    Res(out, "the window is left as it was", (WuberFrame and WuberFrame:IsShown() and true or false) == shown, tostring(shown))
    local saved = Saved()
    Res(out, "nothing Ukrainian saved by the audit", #saved == 0, X.First(saved))
    return out
end
