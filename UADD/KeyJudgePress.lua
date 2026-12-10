-- UADD.KeyJudge, part 3: a press from the key going down to its close (KeyJudge.lua has the record, the verdicts
-- and the saved format; KeyJudgeLook.lua the look before the switch). Only while `/uadd missed on`.

local U = UADD
local J = U.KeyJudgeParts
local Now, Record, Bump, Combat, Typing = J.Now, J.Record, J.Bump, J.Combat, J.Typing
local STEP, HELD_AT, BACK_AT, AGAIN = J.STEP, J.HELD_AT, J.BACK_AT, J.AGAIN

local press                                 -- the press being judged, or nil
local tabWait                               -- a press whose moved tabs wait for their second look, or nil

local function TabsAgain(p, moved)
    if tabWait ~= p then return end
    tabWait = nil
    if p.clicked or not U.MissedOn() or Combat() then return end
    J.TabFails(p, moved)
end

local function Live(p) return press == p and U.MissedOn() and not Combat() end

local function Stop(p)
    if press == p then
        Bump(Record(), "stopped")
        press = nil
    end
end

-- judge(p, i) -> kind (a miss), false (fine) or nil (not shown now); count: the record key counted per text looked.
-- want(): the key state the phase needs (held: still held). done(misses) after the pass, done(nil) when cut short.
local function Pass(p, list, judge, count, want, done)
    local at, misses = 1, {}
    local function Slice()
        if not Live(p) then Stop(p) return end
        if not want() then done(nil) return end
        local r = Record()
        for _ = 1, STEP do
            local i = list[at]
            if not i then done(misses) return end
            at = at + 1
            local kind = judge(p, i)
            if kind ~= nil and count then Bump(r, count) end
            if kind then misses[#misses + 1] = i end
        end
        C_Timer.After(0, Slice)
    end
    Slice()
end

local function All(p)
    local list = {}
    for i = 1, p.n do list[i] = i end
    return list
end

local function Twice(p, judge, count, want, fail, finish)
    Pass(p, All(p), judge, count, want, function(misses)
        if misses == nil then finish(nil) return end
        if #misses == 0 then finish(true) return end
        C_Timer.After(AGAIN, function()
            Pass(p, misses, judge, nil, want, function(again)
                if again == nil then finish(nil) return end
                for _, i in ipairs(again) do
                    local kind, t = judge(p, i)
                    if kind then fail(p, i, kind, t) end
                end
                finish(true)
            end)
        end)
    end)
end

local function Close(p)
    if press ~= p then return end
    J.Confirm(p)
    local r = Record()
    r.last = { at = type(time) == "function" and time() or 0, texts = p.n, fails = p.fails }
    press = nil
    if p.clicked then return end
    local moved = J.Moved(p.tabs)
    if #moved == 0 then return end
    tabWait = p
    C_Timer.After(AGAIN, function() U.SafeCall(TabsAgain, p, moved) end)
end

local function Release(p)
    p.phase = "back"
    C_Timer.After(BACK_AT, function()
        if press ~= p then return end
        Twice(p, J.Back, "back", function() return not U.originalShown end, J.BackFail, function(ok)
            if ok == nil then
                if press == p then press = nil end        -- pressed again: the new press is judged
                return
            end
            Close(p)
        end)
    end)
end

local function HeldLook(p)
    C_Timer.After(HELD_AT, function()
        if press ~= p or p.phase ~= "held" then return end
        Twice(p, J.Held, "held", function() return U.originalShown == true end, J.HeldFail, function(ok)
            if ok == nil and press == p then Bump(Record(), "short") end
        end)
    end)
end

-- ── The two ways in: the key going down (the look starts) and the switch (Original.lua Run calls U.KeyJudge) ────
local function Started(p)
    if press ~= p then return end
    if p.looked then return end
    if not Live(p) then Stop(p) return end
    if J.Look(p, STEP) then return end
    C_Timer.After(0, function() Started(p) end)
end

local function Busy() return U.SelfTestBusy and U.SelfTestBusy() end

-- A look before the switch still fresh: begun at this key going down. A tap (the key up before the switch) drops
-- its press in J.Down, so its look is never reused by the next press.
local function Fresh() return press and press.phase == "before" and Now() - press.at < 1 end

function J.Down()
    if not U.MissedOn() then return end
    if not U.KeyHeld() then
        if press and press.phase == "before" then press = nil end      -- a tap: its look is not this press's
        return
    end
    if U.originalShown or Combat() or Busy() or Typing() then return end
    if Fresh() then return end
    if press then Stop(press) end
    press = J.Begin()
    Started(press)
end

-- A mouse button went down: a tab the player clicked is not the key's doing.
function J.Click()
    if press then press.clicked = true end
    if tabWait then tabWait.clicked = true end
end

-- For the checks: the press being judged, or nil.
function J.Press() return press end

function U.KeyJudge(show)
    if not U.MissedOn() then return end
    if show then
        if Combat() or Busy() or not U.KeyHeld() then return end
        if not Fresh() then
            if press then Stop(press) end
            press = J.Begin()
        end
        local p = press
        if not p.looked then J.Look(p, J.MAX_UNITS * 2) end     -- the rest of the look, before the switch
        p.phase = "held"
        local r = Record()
        Bump(r, "presses")
        Bump(r, "looked", p.n)
        HeldLook(p)
    elseif press and press.phase == "held" then
        Release(press)
    end
end

-- "/uadd missed clear" (Missed.lua): the record wiped, a press under way dropped.
if U.OnMissedClear then
    U.OnMissedClear(function(which)
        if which ~= nil and which ~= "" then return end
        local db = U.DB()
        if type(db.health) == "table" then db.health.keyjudge = nil end
        press, tabWait = nil, nil
    end)
end

do
    local f = CreateFrame("Frame")      -- our own event frame: its SetScript drops no one's script (lesson 19)
    if type(f) == "table" then
        f:RegisterEvent("MODIFIER_STATE_CHANGED")
        pcall(f.RegisterEvent, f, "GLOBAL_MOUSE_DOWN")
        f:SetScript("OnEvent", function(_, event)
            if not U.MissedOn() then return end
            if event == "GLOBAL_MOUSE_DOWN" then J.Click() return end
            U.SafeCall(J.Down)
        end)
    end
end
