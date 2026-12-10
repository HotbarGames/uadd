-- Lua steps for flow_keyjudge.py: the key judge (UADD/KeyJudge*.lua) on the OneForAll stand-in (flow_ofa.game()).
-- HARNESS.kj: setup(), then R[1]..R[12]() each return a list of {name, ok, detail}, run in order in one game;
-- shake(seed) is the chaos recipe (chaos_more.py). This file: setup, the helpers (M.*) and steps 1-6;
-- flow_keyjudge2.lua: steps 7-12 and shake. Labels of the test's own go under frames named with the module's map pin
-- prefix ("OneForAllMapPin..."), which the module leaves alone, so they stay as made. Words here are made up; a test
-- module "kjtest" says which English we "have words for" (its spec.test).
local H = HARNESS
local M, R = {}, {}
H.kj, M.R = M, R
local O = H.ofa
local Res = O.h.Res
local U, S
local LATIN = "Fonts\\FRIZQT__.TTF"
local WORDS = { ["Stuck gizmo"] = true, ["Latin gizmo"] = true, ["Row two"] = true, ["Chat gizmo"] = true }
M.LATIN = LATIN

function M.setup()
    U, S = UADD, OneForAllStandIn
    O.inject()
    OneForAllFrame:Show()
    U.MissedModule("kjtest", { test = function(t) return WORDS[t] end })
    SlashCmdList.UADD("missed on")
    UADD_DB.health = UADD_DB.health or {}
    M.gen = 0
    local real = GetCurrentKeyBoardFocus                    -- M.focus: a text box has the keyboard (typing)
    GetCurrentKeyBoardFocus = function() if M.focus ~= nil then return M.focus end return real() end
    O.wait(0.3)
end

local function Key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
end
M.Key = Key

-- Down for `hold` seconds (the switch comes 0.25 s in), up, then `after` seconds for the release look.
function M.press(hold, after)
    Key(true)
    O.wait(hold)
    Key(false)
    O.wait(after or 2.5)
end

local function Rec() return UADD_DB.health.keyjudge or {} end
local function Fails()
    local out = {}
    for _, e in ipairs(Rec().fails or {}) do
        out[#out + 1] = ("%s %s [%s] %s n%s"):format(tostring(e.kind), tostring(e.path), tostring(e.text),
            tostring(e.font), tostring(e.n))
    end
    return table.concat(out, " / ")
end
-- The fail of this kind (and path, when given), or nil.
local function Has(kind, path)
    for _, e in ipairs(Rec().fails or {}) do
        if e.kind == kind and (not path or e.path == path) then return e end
    end
end
local function Count()
    local n = 0
    for _ in ipairs(Rec().fails or {}) do n = n + 1 end
    return n
end
M.Rec, M.Fails, M.Has, M.Count = Rec, Fails, Has, Count
local function Snap()
    local r = Rec()
    return { presses = r.presses or 0, looked = r.looked or 0, held = r.held or 0, back = r.back or 0,
             short = r.short or 0, stopped = r.stopped or 0, fails = Count(), dropped = r.dropped or 0 }
end
local function Diff(a, b)
    local d = {}
    for k, v in pairs(b) do d[k] = v - (a[k] or 0) end
    return d, ("presses %d looked %d held %d back %d short %d stopped %d fails %d dropped %d"):format(d.presses,
        d.looked, d.held, d.back, d.short, d.stopped, d.fails, d.dropped)
end

-- A label of the test's own that answers the key as `how` says (polls till M.gen moves):
--   "never"  stays Ukrainian;           "latin" held: English in a Latin file, back: ours;
--   "stuck"  held: English, never back; "late"  held: English 0.7 s after the switch (ours font), back: ours;
--   "swap"   held: `en` (any text, our font), back: ours.
-- `after`: back, this text instead of `uk` (a row the wheel reused, a live label), in our font.
function M.Label(parent, uk, en, how, after)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    local cyr, gen, since, english = U.CyrFontPath(), M.gen, nil, false
    fs:SetFont(cyr, 12, "")
    fs:SetText(uk)
    local function Poll()
        if gen ~= M.gen then return end
        local held = U.originalShown == true
        if held then since = since or GetTime() else since = nil end
        local want = how ~= "never" and held and (how ~= "late" or GetTime() - since >= 0.7)
        if how == "stuck" and english then want = true end
        if want ~= english then
            english = want
            if want then
                if how == "latin" then fs:SetFont(LATIN, 12, "") end
                fs:SetText(en)
            else
                fs:SetFont(cyr, 12, "")
                fs:SetText(after or uk)
            end
        end
        C_Timer.After(0.05, Poll)
    end
    Poll()
    return fs
end

local function Pin(name, parent)
    local f = CreateFrame("Frame", name, parent or OneForAllFrame)
    f:SetSize(200, 40)
    f:Show()
    return f
end
M.Pin = Pin

local function HideAll(names)
    for _, n in ipairs(names) do if _G[n] then _G[n]:Hide() end end
end
M.HideAll = HideAll

-- 1: a clean press over the module's window: its texts looked at, all English while held, ours after; no fail.
R[1] = function()
    local out, a = {}, Snap()
    M.press(1.2)
    local d, s = Diff(a, Snap())
    Res(out, "kj 1 a clean press: judged, texts English held and ours after, no fail", d.presses == 1 and d.looked >= 3
        and d.held >= 3 and d.back >= 3 and d.fails == 0 and d.short == 0 and d.stopped == 0, s .. " " .. Fails())
    local last = Rec().last or {}
    Res(out, "kj 1 the last press noted", (last.texts or 0) >= 3 and last.fails == 0, tostring(last.texts))
    return out
end

-- 2: problems put in; each found once, with its kind, path, font and text (text only where we have its words); a
-- late label is waited for; a child frame shown or hidden is no tab.
R[2] = function()
    local out, a = {}, Snap()
    local f = Pin("OneForAllMapPinKJ")
    M.Label(f, "Тихий гаджет", "Quiet gizmo", "never")
    M.Label(Pin("OneForAllMapPinKJl"), "Латинський гаджет", "Latin gizmo", "latin")
    M.Label(Pin("OneForAllMapPinKJ2"), "Застряглий гаджет", "Stuck gizmo", "stuck")
    M.Label(Pin("OneForAllMapPinKJ3"), "Повільний гаджет", "Slow gizmo", "late")
    local pageA, pageB = Pin("OneForAllMapPinKJa"), Pin("OneForAllMapPinKJb")
    pageA.selectedTab = 1
    pageB:Hide()
    local gen = M.gen
    local function Jump()                                   -- the Pawn tab jump: held, the tab moves; a page shows
        if gen ~= M.gen then return end
        if U.originalShown and pageA.selectedTab == 1 then pageA.selectedTab = 2 pageB:Show() end
        C_Timer.After(0.05, Jump)
    end
    Jump()
    M.press(2.0, 3.5)                                       -- the tab's second look comes 1 s after the release's
    M.gen = M.gen + 1
    local _, s = Diff(a, Snap())
    local uk = Has("held-uk", "OneForAllMapPinKJ.FontString")
    Res(out, "kj 2 held, stays Ukrainian: found, with its path and font", uk and U.IsCyrFont(uk.font), Fails())
    Res(out, "kj 2 held, stays Ukrainian: no text kept (no module has words for its English)", uk and uk.text == nil,
        Fails())
    local lat = Has("held-font", "OneForAllMapPinKJl.FontString")
    Res(out, "kj 2 held, English not in UADD's font: found, its file named", lat and lat.text == "Latin gizmo"
        and tostring(lat.font):find("FRIZQT", 1, true) ~= nil, Fails())
    local st = Has("back-en", "OneForAllMapPinKJ2.FontString")
    Res(out, "kj 2 let go, English stays: found", st and st.text == "Stuck gizmo", Fails())
    local pg = Has("page")
    Res(out, "kj 2 a tab moved by the press: found", pg and pg.path == "OneForAllMapPinKJa", Fails())
    Res(out, "kj 2 a label turning 0.7 s late is no fail", not Fails():find("KJ3", 1, true), Fails())
    Res(out, "kj 2 nothing else failed (the module's own texts, a child frame shown)", Count() == 4, s .. " " .. Fails())
    HideAll({ "OneForAllMapPinKJ", "OneForAllMapPinKJl", "OneForAllMapPinKJ2", "OneForAllMapPinKJ3",
              "OneForAllMapPinKJa", "OneForAllMapPinKJb" })
    UADD_DB.health.keyjudge = nil
    return out
end

-- 3: a fight while held: the press is dropped, nothing noted, the next press judged again.
R[3] = function()
    local out, a = {}, Snap()
    Key(true)
    O.wait(0.35)                                            -- switched, before the held look
    H.fire("PLAYER_REGEN_DISABLED")
    H.combat = true
    O.wait(1.5)
    Key(false)
    O.wait(0.5)
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    O.wait(2.5)
    local d, s = Diff(a, Snap())
    Res(out, "kj 3 a fight while held drops the press, no look in it", d.presses == 1 and d.stopped == 1
        and d.held == 0 and d.back == 0 and d.fails == 0, s)
    a = Snap()
    M.press(1.2)
    d, s = Diff(a, Snap())
    Res(out, "kj 3 after the fight the next press is judged", d.presses == 1 and d.back >= 3 and d.fails == 0, s)
    return out
end

-- 4: recording off (the default): a press notes nothing (one boolean test).
R[4] = function()
    local out, a = {}, Snap()
    SlashCmdList.UADD("missed off")
    M.press(1.2)
    local d, s = Diff(a, Snap())
    SlashCmdList.UADD("missed on")
    Res(out, "kj 4 recording off: a press notes nothing", d.presses == 0 and d.looked == 0 and d.held == 0, s)
    return out
end

-- 5: a tooltip over the module's window: its line that stays Ukrainian while held is found.
R[5] = function()
    local out = {}
    UADD_DB.health.keyjudge = nil
    local f = Pin("OneForAllMapPinKJt")
    GameTooltip:SetOwner(f, "ANCHOR_NONE")
    GameTooltip:AddLine("Тиха підказка")
    GameTooltipTextLeft1:SetFont(U.CyrFontPath(), 12, "")
    GameTooltip:Show()
    O.wait(0.1)
    M.press(1.8)
    local e = Has("held-uk")
    Res(out, "kj 5 a tooltip line over a module window that stays Ukrainian is found", e and
        tostring(e.path):find("GameTooltip", 1, true) ~= nil, Fails())
    GameTooltip:Hide()
    f:Hide()
    UADD_DB.health.keyjudge = nil
    return out
end

-- 6: the record stays bounded: 30 faulty labels, 20 kept, the rest counted.
R[6] = function()
    local out = {}
    UADD_DB.health.keyjudge = nil
    local pins = {}
    for i = 1, 30 do
        pins[i] = Pin("OneForAllMapPinKJm" .. i)
        M.Label(pins[i], "Німий гаджет " .. i, "Mute gizmo", "never")
    end
    M.press(1.8)
    M.press(1.8)
    M.gen = M.gen + 1
    local r, n = Rec(), Count()
    local twice = (r.fails or {})[1]
    Res(out, "kj 6 the record keeps 20 fails, the rest counted, a fail seen again counted on it",
        n == 20 and (r.dropped or 0) == 20 and twice and twice.n == 2, ("%d kept, %s dropped, n %s"):format(n,
        tostring(r.dropped), tostring(twice and twice.n)))
    for i = 1, 30 do pins[i]:Hide() end
    UADD_DB.health.keyjudge = nil
    return out
end
