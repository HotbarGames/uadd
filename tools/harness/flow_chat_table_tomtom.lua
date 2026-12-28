-- TomTom's steps for flow_chat_table.py (run after flow_chat_table.lua, before the game starts): the titles TomTom itself
-- gives a waypoint are saved, printed and sent, so they are English in its table; ours is only drawn. Titles 1.6.3 and older
-- saved in our words get TomTom's back at load (UADD_TomTom/ChatTitles.lua). TomTom's own functions run here, read from the
-- pinned addon by the flow (M.real: name -> code), on the stand-in's table. Each M.<step>() returns what went wrong.
local H = HARNESS
local M = H.btn
local T, Bad = M.t, M.h.Bad
local LATIN, CLIENT, Cyr, Face, Said, Uadd = T.LATIN, T.CLIENT, T.Cyr, T.Face, T.Said, T.Uadd

-- What 1.6.3 saved, and the hash of TomTom's own text for it.
local WAY, BACK, CORPSE, FROM, MAP = "f3d4f640", "17d3a3e7", "ea526f57", "34449acc", "3b6fe30b"
local WAS = { [WAY] = "Точка маршруту TomTom", [BACK] = "Збережене місце", [CORPSE] = "Моє тіло",
    [FROM] = "Точка маршруту від %s", [MAP] = "Карта без назви" }
local TYPED = "Моя точка"

local function En(hash)
    for k in pairs(TomTom.L) do if UADD.Hash(k) == hash then return k end end
    error("TomTom has no text " .. hash)
end

local sent, saved = {}, {}
local function Put(list, x, title, more)                 -- one saved waypoint, at the key TomTom made for it
    local way = { 1, x, 0.5, title = title, desc = title, persistent = true, silent = true, minimap = true }
    for k, v in pairs(more or {}) do way[k] = v end
    list[TomTom:GetKey(way)] = way
    return way
end
-- The saved waypoints of a player who had 1.6.3: ours (hash: what each must become), typed ones (no hash).
local function Old(list)
    local rows = {}
    local function Row(x, title, more, hash, tail)
        rows[#rows + 1] = { x = x, was = title, hash = hash, tail = tail, way = Put(list, x, title, more) }
    end
    Row(0.01, WAS[WAY], { from = "TomTom/wm" }, WAY)
    Row(0.02, WAS[BACK], { from = "TomTom/wayb" }, BACK)
    Row(0.03, WAS[CORPSE], { from = "TomTom", corpse = true }, CORPSE)
    Row(0.04, WAS[FROM]:format("Bob"), { from = "TomTom/Bob" }, FROM)
    Row(0.05, WAS[MAP] .. ": 5.00, 50.00", { from = "TomTom/Block" }, MAP, ": 5.00, 50.00")
    Row(0.11, TYPED, { from = "TomTom/way" })
    Row(0.12, WAS[BACK], { from = "TomTom/way" })
    Row(0.13, WAS[CORPSE], { from = "TomTom/way" })
    Row(0.14, WAS[FROM]:format("Bob"), { from = "TomTom/way" })
    Row(0.15, WAS[WAY] .. " 2", { from = "TomTom/way" })
    Row(0.16, WAS[MAP] .. ": 5.00, 50.00", { from = "TomTom/way" })
    Row(0.17, WAS[WAY], { from = "Zygor" })
    Row(0.18, WAS[WAY], { from = "TomTom/way" }, WAY)
    return rows
end

function M.tomtomReal()
    local A = TomTom
    local env = setmetatable({ TomTom = A, L = A.L, COMM_PREFIX = "TOMTOM4", COMM_MAX_MESSAGE = 248, waypoints = {},
        hbd = { GetLocalizedMap = function(_, m) return m == 1 and "Quixwood Vale" or nil end },
        RoundCoords = function(x, y) return ("%.2f, %.2f"):format(x * 100, y * 100) end,
        GetSendFailure = function() end, TruncateUTF8 = function(s, n) return s:sub(1, n) end,
        private = { FireCallback = function() end }, wayframe = TomTomCrazyArrow, tooltip = TomTomTooltip,
        errorHandler = function(e) error(e, 0) end }, { __index = _G })
    A.profile = { persistence = { savewaypoints = false, cleardistance = 0 }, general = { announce = true },
        arrow = { autoqueue = false, arrival = 0, enable = false, stickycorpse = false } }
    A.db, A.private = { profile = A.profile }, env.private
    function A:DefaultCallbacks() return {} end
    function A:SetWaypoint() end
    function A:ClearAllWaypoints() end
    function A:FireMessage() end
    function A:GetClosestWaypoint() return self.near end
    function A:GetDistanceToWaypoint() return 7 end
    for name, code in pairs(M.real) do
        setfenv(assert(loadstring(code, "@Interface/AddOns/TomTom/" .. name:gsub("%W", "_") .. ".lua")), env)()
    end
    M.env = env
    C_ChatInfo.SendAddonMessage = function(p, msg, ch) sent[#sent + 1] = p .. "|" .. msg .. "|" .. ch end

    -- TomTom's saved waypoints are there before our module loads (its databases are made at its own ADDON_LOADED).
    local mine, other = { [1] = {} }, { [1] = {} }
    TomTomWaypointsM = { profiles = { ["Bob - Quix"] = mine, ["Moe - Quix"] = other } }
    A.waydb = { profile = mine }
    A.waypointprofile = mine
end
-- Before our module's first file: what its player saved with 1.6.3, and "/uadd tomtom off" from then.
function M.tomtomOld()
    local mine, other = TomTomWaypointsM.profiles["Bob - Quix"], TomTomWaypointsM.profiles["Moe - Quix"]
    UADD.DB("tomtom").enabled = false
    saved.rows, saved.other = Old(mine[1]), Old(other[1])
    mine[2], other[3] = { broken = { title = WAS[WAY], from = "TomTom/wm" }, odd = 5 }, "odd"      -- damaged saved data
    saved.both = Put(mine[1], 0.21, En(WAY), { from = "Zygor", mark = "first" })
    Put(mine[1], 0.21, WAS[WAY], { from = "TomTom/wm" })
end
local runAfter = H.runFile
function H.runFile(addon, path, code)
    if M.saved and addon == "UADD_TomTom" and not saved.rows then M.tomtomOld() end
    local r = runAfter(addon, path, code)
    if M.real and addon == "TomTom" and path:find("TomTom%.lua$") then M.tomtomReal() end
    return r
end

local function Sent(uid)
    wipe(sent)
    TomTom:SendWaypoint(uid, "PARTY")
    return sent[1] or ""
end
local function Selected(uid)                             -- /cway: TomTom prints the title of a waypoint it has
    TomTom.near = uid
    return Said(TomTom.SetClosestWaypoint, TomTom)
end

-- 1 Saved by 1.6.3, the module off since before this login, a Latin chat: TomTom prints and sends its own text.
function M.tomtomSaved()
    local bad, A = {}, TomTom
    local map = TomTomWaypointsM.profiles["Bob - Quix"][1]
    Bad(bad, not T.Ns().On(), "the module is on")
    local function Look(rows, list, who)
        for i, r in ipairs(rows) do
            local want = r.hash and En(r.hash):gsub("%%s", "Bob") .. (r.tail or "") or r.was
            local what = who .. ", saved waypoint " .. i
            Bad(bad, r.way.title == want and r.way.desc == want, what .. ": its title is " .. tostring(r.way.title))
            Bad(bad, list[A:GetKey({ 1, r.x, 0.5, title = want })] == r.way, what .. ": not under the key TomTom looks for")
            Bad(bad, not r.hash or list[A:GetKey({ 1, r.x, 0.5, title = r.was })] == nil, what .. ": still under its old key")
        end
    end
    Look(saved.rows, map, "this profile")
    Look(saved.other, TomTomWaypointsM.profiles["Moe - Quix"][1], "another profile")
    local n = 0
    for _, w in pairs(map) do if w[2] == 0.21 then n = n + 1 end end
    Bad(bad, n == 1 and saved.both.mark == "first" and map[A:GetKey(saved.both)] == saved.both, "a waypoint with that title already: " .. n)

    TomTomWaypointsM.profiles["Bob - Quix"][2] = nil
    A:ReloadWaypoints()                                  -- its login: each saved one is made again, by its key
    Face(LATIN)
    for i, r in ipairs(saved.rows) do
        local uid = map[A:GetKey(r.way)]
        local said, out = Selected(uid), Sent(uid)
        Bad(bad, uid ~= r.way and A:UIDIsSaved(uid), "saved waypoint " .. i .. ": TomTom does not know it as saved")
        Bad(bad, A:AddWaypoint(1, r.x, 0.5, { title = r.way.title }) == uid, "saved waypoint " .. i .. ": made twice")
        if r.hash then
            Bad(bad, said ~= "" and not Cyr(said), "a Latin chat, saved waypoint " .. i .. ": " .. said)
            Bad(bad, out ~= "" and not Cyr(out), "what it sends has our words: " .. out)
        else
            Bad(bad, said:find(r.was, 1, true) and out:find(r.was, 1, true), "a typed title was changed: " .. said .. out)
        end
    end

    local late = Put(map, 0.31, WAS[WAY], { from = "TomTom/wm" })
    T.Ns().TitlesBack()
    Bad(bad, late.title == WAS[WAY], "looked at again after the first time")
    Face(CLIENT)
    return bad
end

-- 2 New waypoints, the module on: English in what is saved, printed and sent, ours on the arrow and the pin's tooltip.
function M.tomtomTitles()
    local bad, A = {}, TomTom
    local L, x = A.L, 0.5
    local zone = UADD.UALL.Zone                          -- a name UALL Forever has: the lines can be ours
    UADD.UALL.Zone = function(en, ...) if en == "Quixwood Vale" then return "Долина Квіксвуд" end return zone and zone(en, ...) end
    for hash in pairs(WAS) do Bad(bad, L[En(hash)] == En(hash), "TomTom's table has our title: " .. L[En(hash)]) end
    -- TomTom's own titles, each with the source it gives them (hash), and the same words from another one (no hash).
    local bob = En(FROM):format("Bob")
    local ROWS = {
        { En(WAY), WAY, from = "TomTom/wm" }, { En(WAY), WAY, from = "TomTom/way" }, { En(WAY), from = "Zygor" },
        { En(BACK), from = "TomTom/way" }, { En(BACK), BACK, from = "TomTom/wayb" }, { En(BACK), from = "TomTom/way" },
        { En(CORPSE), CORPSE, corpse = true }, { En(CORPSE), from = "TomTom/way" },
        { bob, from = "TomTom/way" }, { bob, FROM, from = "TomTom/Bob" }, { bob, from = "TomTom/Moe" },
        { En(BACK), from = "TomTom/Bob" }, { En(BACK) }, { "Quix", from = "TomTom/way" }, { TYPED, from = "TomTom/way" },
    }
    local function What(r) return UADD.Hash(r[1]) .. " by " .. tostring(r.from or r.corpse and "the corpse" or "nobody") end
    local function Ours(r) return r[2] and WAS[r[2]]:gsub("%%s", "Bob") or r[1] end
    local function Lines(chat, latin)
        for _, r in ipairs(ROWS) do
            x = x + 0.001
            local title, what, shown = r[1], chat .. ", " .. What(r), latin and r[1] or Ours(r)
            local uid
            local one = Said(function()
                uid = A:AddWaypoint(1, x, 0.5, { title = title, persistent = true, from = r.from, corpse = r.corpse })
            end)
            local got = Said(A.CHAT_MSG_ADDON, A, "CHAT_MSG_ADDON", "TOMTOM4", ("1:%f:0.6:%s"):format(x, title), "PARTY", "Moe")
            for i, line in ipairs({ one, Selected(uid) }) do     -- picked after Moe's came in
                Bad(bad, line:find(shown, 1, true), what .. ", line " .. i .. " lost the title: " .. line)
                -- a typed Ukrainian title, or an English one with a small word in it, keeps the line around it English
                local around = not latin and (r[2] ~= nil or not (Cyr(title) or title:find(" %l")))
                Bad(bad, Cyr((line:gsub(shown, ""))) == around, what .. ", line " .. i .. ": " .. line)
            end
            Bad(bad, uid.title == title and A.waypointprofile[1][A:GetKey(uid)] == uid, what .. ": saved as " .. tostring(uid.title))
            Bad(bad, Sent(uid):sub(-#title - 6) == title .. "|PARTY", what .. ": sent as " .. Sent(uid))
            Bad(bad, got:find(title, 1, true) and not (latin and Cyr((got:gsub(title, "")))), what .. ", sent by Moe: " .. got)
        end
        local none = Said(A.CHAT_MSG_ADDON, A, "CHAT_MSG_ADDON", "TOMTOM4", ("1:%f:0.7:"):format(x), "PARTY", "Bob")
        Bad(bad, none:find(latin and bob or WAS[FROM]:format("Bob"), 1, true) and Cyr(none) == not latin,
            chat .. ", no title received: " .. none)
    end
    Lines("the client's chat", false)
    Face(LATIN)
    Lines("a Latin chat", true)
    Face(CLIENT)

    local fs, pin = TomTomCrazyArrow.title, CreateFrame("Frame", nil, UIParent)
    pin.callbacks = { tooltip_show = M.env._both_tooltip_show }
    local function Drawn(r)                              -- the arrow points to it, the mouse goes over its pin
        local uid = { 1, 0.5, 0.5, title = r[1], from = r.from or "?", corpse = r.corpse }
        A:SetCrazyArrow(uid, 0, r[1])
        pin.uid = uid
        M.env.private.Pin_OnEnter(pin)
        return fs:GetText(), TomTomTooltipTextLeft1:GetText()
    end
    for _, r in ipairs(ROWS) do
        local arrow, tip = Drawn(r)
        Bad(bad, arrow == Ours(r), "the arrow, " .. What(r) .. ": " .. arrow)
        Bad(bad, tip == Ours(r), "the pin's tooltip, " .. What(r) .. ": " .. tip)
        Bad(bad, Cyr(TomTomTooltipTextLeft2:GetText()), "the pin's tooltip, its other lines: " .. TomTomTooltipTextLeft2:GetText())
    end
    A:SetCrazyArrow({ 1, 0.5, 0.5 }, 0, En(WAY))         -- its menu, for a waypoint with no title
    Bad(bad, fs:GetText() == WAS[WAY], "the arrow, no title: " .. fs:GetText())
    -- a TomTom that does not tell its arrow's waypoint, a tooltip on no pin: English
    A.private = nil
    A:SetCrazyArrow({ 1, 0.5, 0.5, title = En(BACK), from = "TomTom/wayb" }, 0, En(BACK))
    Bad(bad, fs:GetText() == En(BACK), "the arrow, its waypoint not known: " .. fs:GetText())
    A.private = M.env.private
    TomTomTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    TomTomTooltip:SetText(En(BACK))
    Bad(bad, TomTomTooltipTextLeft1:GetText() == En(BACK), "a tooltip on no pin: " .. TomTomTooltipTextLeft1:GetText())

    Drawn(ROWS[1])
    Uadd("tomtom off")
    Bad(bad, fs:GetText() == En(WAY), "off: the arrow is not English")
    Uadd("tomtom on")
    Bad(bad, fs:GetText() == WAS[WAY], "on again: the arrow is not ours")
    return bad
end
