-- UADD.KeyJudge: the original-text key judged on each real press, only while `/uadd missed on` (opt-in, owner
-- 2026-12-10). Off it costs one boolean test per key event. Three files: KeyJudgeLook.lua (the look before the
-- switch), this one (the record and the verdicts), KeyJudgePress.lua (a press from the key going down to its close).
-- Each press:
--   before   at the key going down (before the 0.25 s hold switches), a look over every module's windows and the
--            tooltip when its owner is in one (KeyJudgeLook.lua): the shown texts of ours (Cyrillic, in UADD's font),
--            and the selected tab of each shown root and its direct children (lesson 67, Pawn's tab jump);
--   held     0.4 s after the switch: each such text must be English and still in UADD's font (owner, 2026-11-27);
--   back     0.6 s after the release: each must be Ukrainian again in UADD's font; the tabs as before.
-- Only the key's doing fails (a false fail is the worst outcome here). A text is judged against itself: held, it
-- fails only while it still shows the same Ukrainian as before (another Ukrainian: a live label or a reused row,
-- not judged); held English not in our font fails only once the release brings the same Ukrainian back (the same
-- label, so its pair); let go, English fails only when it is the same English seen while held and a module's own
-- test (U.MissedModule spec.test, its keep texts out) says we have the words for it. A tooltip line counts only
-- while the tooltip shows the same owner as before the press. A tab fails only when it is still moved 1 s later
-- and no mouse button went down during the press (a player's tab click).
-- A text that fails is looked at once more 1 s later (texts put back over frames): only a second miss is a fail; a
-- release before that second look counts the press `short` and notes no fail.
-- The looks are spread over frames (STEP units a frame, lesson 84: WalkJob.lua's way); nothing runs in a fight (a
-- fight drops the press), nor while typing, nor while /uadd selftest runs, nor for a switch the key did not make.
--
-- Saved: UADD_DB.health.keyjudge (read by tools/health_watch.py), started again on a new UADD version and wiped by
-- `/uadd missed clear`:
--   v        1;  ver: the UADD version it was recorded on
--   presses  presses judged (the key held long enough to switch, out of combat, while recording)
--   looked   texts of ours seen before the switch, all presses (presses > 0 and looked 0: nothing of ours shown)
--   held     texts looked at while held;  back: texts looked at after the release
--   short    presses let go before the held look (their release is still judged)
--   stopped  presses dropped part-way (a fight, a new press, recording turned off)
--   fails    at most MAX_FAILS { kind, path, font, obj, text, n, at }; the same kind and path again: n + 1
--            kind  "held-uk"   held, the text stays the same Ukrainian
--                  "held-font" held, English not in UADD's font (the same Ukrainian came back after)
--                  "back-en"   let go, the same English stays, and a module has words for it
--                  "back-font" let go, the same Ukrainian not in UADD's font
--                  "page"      a tab group's selected tab moved by the press; path: that frame
--            path: the frame path (U.NameNet.Path); font: the file drawn (GetFont); obj: its font object's name;
--            text: the text then, cut to 60 bytes between letters, kept only when a module has words for its
--            English (never for a chat or unit frame, nor a tooltip showing a unit: another player's words or
--            name); at: time() of the first
--   dropped  fails past MAX_FAILS
--   last     { at, texts, fails } of the latest press

local U = UADD
local F = U.WalkFrames
local J = U.KeyJudgeParts                   -- KeyJudgeLook.lua
local Visible, TextOf, Cyr, OursFont = J.Visible, J.TextOf, J.Cyr, J.OursFont

local MAX_FAILS = 20
local STEP = 250                            -- units a frame (texts judged, or frames and regions looked at)
local HELD_AT, BACK_AT, AGAIN = 0.4, 0.6, 1.0
J.STEP, J.HELD_AT, J.BACK_AT, J.AGAIN = STEP, HELD_AT, BACK_AT, AGAIN

-- Frame names whose texts are other players' words or names: a fail there keeps no text.
local PRIVATE = { "^Chat", "Whisper", "^PlayerFrame", "^TargetFrame", "^TargetofTarget", "^FocusFrame",
                  "^PartyMemberFrame", "^PetFrame", "^Compact", "^NamePlate", "^Nameplate", "UnitFrame", "^Raid",
                  "^Communities", "^FriendsFrame", "^WhoFrame", "^GuildFrame", "^Boss%d" }

function J.Combat()
    local ok, yes = pcall(InCombatLockdown)
    return ok and yes and true or false
end

function J.Typing()
    local ok, focus = pcall(GetCurrentKeyBoardFocus)
    return ok and (U.Secret(focus) or focus ~= nil)     -- a box we may not read (lesson 98): typing, no look
end

local function Cut(t)
    if type(t) ~= "string" then return "" end
    local b = t:byte(61)
    t = t:sub(1, 60)
    if b and b >= 128 and b < 192 then t = t:gsub("[\192-\255][\128-\191]*$", "") end
    return t
end

local function Private(path)
    for seg in path:gmatch("[^%.]+") do
        for _, pat in ipairs(PRIVATE) do
            if seg:find(pat) then return true end
        end
    end
    return false
end

-- ── The record ──────────────────────────────────────────────────────────────────────────────────────────────────
function J.Record()
    local db = U.DB()
    if type(db.health) ~= "table" then db.health = {} end
    local r = db.health.keyjudge
    if type(r) ~= "table" or r.v ~= 1 or r.ver ~= U.version then
        r = { v = 1, ver = U.version, presses = 0, looked = 0, held = 0, back = 0, short = 0, stopped = 0, dropped = 0,
              fails = {} }
        db.health.keyjudge = r
    end
    if type(r.fails) ~= "table" then r.fails = {} end
    return r
end
local Record = J.Record

function J.Bump(r, k, n) r[k] = (tonumber(r[k]) or 0) + (n or 1) end
local Bump = J.Bump

-- A module has words for this English (its spec.test says it translates it, its keep says no keep). Kept per press.
local function Words(p, t)
    if type(t) ~= "string" or t == "" then return false end
    p.words = p.words or {}
    local v = p.words[t]
    if v ~= nil then return v end
    v = false
    for _, spec in pairs(U.MissedSpecs and U.MissedSpecs() or {}) do
        if type(spec) == "table" and type(spec.test) == "function" then
            local ok, yes = pcall(spec.test, t)
            if ok and yes then
                local okK, kept = false, false
                if type(spec.keep) == "function" then okK, kept = pcall(spec.keep, t, t) end
                v = not (okK and kept)
                break
            end
        end
    end
    p.words[t] = v
    return v
end

-- The font a fail names: the file drawn and its font object's name, read when the miss was seen.
local function FontInfo(o)
    local info = {}
    if F.Kind(o) == "FontString" then pcall(function()
        local file = U.Plain((o:GetFont()))
        if file then info.font = file:sub(-80) end
        local fo = o.GetFontObject and o:GetFontObject()
        local name = type(fo) == "table" and fo.GetName and U.Plain(fo:GetName())
        if name then info.obj = name:sub(1, 60) end
    end) end
    return info
end

-- p: the press (its fail count); info: { font, obj } (read now when nil); mine: a module has words for the text's
-- English (its text may be kept); tipUnit: the tooltip shows a unit.
function J.Fail(p, kind, o, t, info, mine, tipUnit)
    local r = Record()
    local ok, path = false, nil
    if U.NameNet and U.NameNet.Path then ok, path = pcall(U.NameNet.Path, o) end
    path = ok and type(path) == "string" and path or "?"
    if p then p.fails = p.fails + 1 end
    for _, e in ipairs(r.fails) do
        if type(e) == "table" and e.kind == kind and e.path == path then Bump(e, "n") return end
    end
    if #r.fails >= MAX_FAILS then Bump(r, "dropped") return end
    info = info or FontInfo(o)
    local keep = mine and not tipUnit and not Private(path)
    r.fails[#r.fails + 1] = { kind = kind, path = path, text = keep and Cut(t) or nil, font = info.font, obj = info.obj,
                              n = 1, at = type(time) == "function" and time() or 0 }
end
local Fail = J.Fail

local function FailText(p, i, kind, t, info)
    local en = t                                        -- the English side of the pair: seen while held
    if Cyr(t) then en = p.en[i] end
    local mine = Words(p, en)
    Fail(p, kind, p.fs[i], t, info, mine, p.tip[i] and J.TipUnit(p))
end

-- ── The verdicts: judge(p, i) -> kind (a miss), false (fine) or nil (not shown now, or not the key's doing) ──────
function J.Held(p, i)
    local fs = p.fs[i]
    if not Visible(fs) or not J.TipSame(p, i) then return nil end
    local t = TextOf(fs)
    if t == nil then return nil end
    if Cyr(t) then
        if t == p.text[i] then return "held-uk", t end
        return nil                                      -- another Ukrainian: a live label, a reused row
    end
    p.en[i] = t
    if not OursFont(fs) then return "held-font", t end
    return false
end

function J.Back(p, i)
    local fs = p.fs[i]
    if not Visible(fs) or not J.TipSame(p, i) then return nil end
    local t = TextOf(fs)
    if t == nil then return nil end
    if not Cyr(t) then
        if t == p.en[i] and Words(p, t) then return "back-en", t end
        return nil                                      -- another English, or one no module has words for
    end
    if t ~= p.text[i] then return nil end
    if not OursFont(fs) then return "back-font", t end
    return false
end

-- held-font waits for the release: a fail only when the same Ukrainian comes back (the same label, its pair).
function J.HeldFail(p, i, kind, t)
    if kind == "held-font" then
        p.heldFont = p.heldFont or {}
        p.heldFont[i] = { t = t, info = FontInfo(p.fs[i]) }
    else
        FailText(p, i, kind, t)
    end
end

function J.BackFail(p, i, kind, t) FailText(p, i, kind, t) end

function J.Confirm(p)
    for i, h in pairs(p.heldFont or {}) do
        if Visible(p.fs[i]) and J.TipSame(p, i) and TextOf(p.fs[i]) == p.text[i] then
            FailText(p, i, "held-font", h.t, h.info)
        end
    end
end

-- The tab groups whose selected tab is not the one before the press.
function J.Moved(list)
    local out = {}
    for _, s in ipairs(list) do
        if Visible(s.f) and J.Tab(s.f) ~= s.tab then out[#out + 1] = s end
    end
    return out
end

function J.TabFails(p, moved)
    for _, s in ipairs(J.Moved(moved)) do
        Fail(p, "page", s.f, "tab " .. tostring(s.tab) .. " -> " .. tostring(J.Tab(s.f)), {}, true)
    end
end
