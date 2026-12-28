-- ── One core point where each text UADD wrote stays whole (box fix, 2026-12-04) ─────────────────────────────────
-- Only the FontStrings UADD wrote, never the game's FontString methods: a hook there would run on every SetText of
-- the game (unit frames, nameplates, raid addons: thousands a second, lesson 12) and be shared state (lesson 35).
--   * Every text our font took on (U.CyrOnLocked, U.CyrOnOwn, wrapped below) gets a post-hook on SetFont and
--     SetFontObject: when the addon's later call put a file on it that is not known to have the Cyrillic letters it
--     shows (UADD.GlyphHas, the client's table; a player's own font file is not in it: ours goes on, though that one
--     may have them), our font goes on again at once (U.CyrOnLocked, else our file at its size), and the addon's new
--     font is kept for U.FontBack (lesson 32: saved while ours is not on). The hook goes on one frame later, after the
--     module's own font hooks: OpenMap's reads "Cyrillic now" as the addon's own choice and forgets its record, so ours
--     must run after it. A font set within that frame is looked at then. Never on a game tooltip's line (lesson 18:
--     never a file by hand). A text on the addon's own Cyrillic font has the hook too (OwnFont.lua Note).
--     BoxGuard.lua still looks each second (BoxChars, repair, give up).
--   * U.Glue (CharFix on the addon's later SetText) only by the module's own U.Glue.Watch or U.Hooks.Watch: a module
--     that compares its text at off (lesson 23) must see its own Ukrainian, so it is never swapped behind its back.
--   * Never a loop: our own calls run under `busy`, and a text whose font we lose within our own call again and again in
--     one frame gives up (MAX, U.BoxGiveUp). A font that takes hardly counts: an addon that looks for a size that fits
--     sets many in one frame. The same font set by hand every frame costs one SetFont of ours each time (H.Same).
--   * A file the addon set by hand gets our file by hand (it stays over any object, lesson 44), never an object of ours:
--     each size would make one, and all of UADD has 64.
--   * Never taint: hooksecurefunc on the object only. Off: the module puts its English back first (lesson 45), so
--     no Cyrillic is left and the hook does nothing; each addon's font goes back by U.FontBack as before.
--   * Errors: pcall, U.ReportError, U.Fault for its module; a text after FAULTS errors, all after ALL: the hook does
--     nothing (lesson 19).
-- U.TipFix(fs, uk, mod): a tooltip line's Ukrainian (Lines.lua Put) with CharFix (a)+(c), never a font switch
-- (lesson 18), as U.Glue.Once. A game menu's row: MenuRow.lua.

local U = UADD
local H = {}
U.Hooks = H

local MAX, FAULTS, ALL = 8, 5, 50
local function Weak() return setmetatable({}, { __mode = "k" }) end
local hooked, keys, tries, faults, latest, frame = Weak(), Weak(), Weak(), Weak(), Weak(), Weak()
local busy, own, total, taking = false, 0, 0, 0
local CYRL = "[\208\209][\128-\191]"

local function Norm(p) return type(p) == "string" and (p:gsub("/", "\\")):lower() or nil end

-- fs shows a Cyrillic letter its drawn file is not known to have (a file the table does not know: it may lack it).
-- `hand`: the file was set by hand, and that drops a game family's Cyrillic member.
local function Lacks(fs, hand)
    local t = U.Plain(fs:GetText())
    local c = type(t) == "string" and t:match(CYRL)
    if not c then return false end
    local path = fs:GetFont()
    if type(path) ~= "string" or U.IsCyrFont(path) then return false end
    if not hand and U.Glue and U.Glue.FamilyCyr(fs, t, true) then return false end    -- a family's Cyrillic member draws it
    if type(UADD.GlyphHas) ~= "function" or not U.CharFix then return false end
    return UADD.GlyphHas(Norm(path), U.CharFix.Decode(c)) ~= true
end
H.Lacks = Lacks

-- The font `was` (U.SaveFont) is on fs now: an addon that sets the same one again and again.
function H.Same(fs, was)
    local path, size, flags = fs:GetFont()
    return path == was.path and size == was.size and (flags or "") == (was.flags or "")
end

-- Our file on fs by hand, at its size and flags. An addon's own hook on this text may answer with its file inside our
-- call: read back, then by the SetFont all texts share, which no hook on this one text hears. True: ours is on.
function H.ByHand(fs)
    local path, _, size, flags = U.CyrFontPath and U.CyrFontPath(), fs:GetFont()
    if not path or U.Locked(fs) then return false end
    local was = busy
    busy, size, flags = true, tonumber(size) or 12, flags or ""
    pcall(U.SetFontSelf, fs, path, size, flags)
    if not U.IsCyrFont((fs:GetFont())) then
        tries[fs] = (tries[fs] or 0) + 2                        -- a fight: it may nest
        local mt = getmetatable(fs)
        local at = type(mt) == "table" and mt.__index
        local set = type(at) == "function" and at(fs, "SetFont") or type(at) == "table" and at.SetFont
        if type(set) == "function" then pcall(set, fs, path, size, flags) end
    end
    busy = was
    if not U.IsCyrFont((fs:GetFont())) then return false end
    if U.FontWatch then U.FontWatch(fs) end                     -- ours read back at a new size: lesson 48
    return true
end

local Queue
local function GiveUp(fs)
    if latest[fs] and U.SaveFont then latest[fs] = U.SaveFont(fs) end
    if U.BoxGiveUp then U.BoxGiveUp(fs) end
    if Lacks(fs, true) then Queue(fs, "last") end               -- no English came of it: ours a frame later, once a frame
end

-- MAX a frame, not a life: a size slider sets a font hundreds of times. Within one frame an addon's hook that reads
-- its font back and sets it again would nest with ours without end. `hand`: the file it set by hand; true: a look a
-- frame later, by hand or by an object (Turn).
local function Again(fs, hand)
    local now = GetTime and GetTime() or 0
    if frame[fs] ~= now then frame[fs], tries[fs] = now, nil end
    local n, byhand = (tries[fs] or 0) + 0.05, type(hand) == "string"
    tries[fs] = n
    if n > MAX then return GiveUp(fs) end
    busy = true
    local lent, waits = false, false
    if U.OwnHand then lent, waits = U.OwnHand(fs, hand) end     -- a text of OwnFont.lua's: its record is there
    if not lent then
        local was = latest[fs]
        if not (hand and was and H.Same(fs, was)) then
            if U.SaveFont then latest[fs] = U.SaveFont(fs) end      -- the addon's new font, for U.FontBack
            was = latest[fs]
            local ok = not byhand and pcall(U.CyrOnLocked, fs)
            if ok and U.IsCyrFont((fs:GetFont())) then was = nil end
        end
        if was then was.byhand = true H.ByHand(fs) end          -- its own file goes back by path then (Font.lua Back)
    end
    busy = false
    if not waits and Lacks(fs, true) then GiveUp(fs) end
end

-- The addon's font needs none of ours (it has our letters, or the text is English): ours is off, so the one kept for
-- U.FontBack is old. Not when it read our own file back.
local function Newer(fs)
    local path = fs:GetFont()
    if not U.SaveFont or Norm(path) == Norm(U.CyrFontPath()) or U.FontOurs and U.FontOurs(fs) then return end
    latest[fs] = U.SaveFont(fs)
end

local function OnFont(fs, hand)
    if busy or own > 0 or total >= ALL or (faults[fs] or 0) >= FAULTS then return end
    local ok, err = pcall(function()
        if not Lacks(fs, hand) then
            if U.OwnNew then U.OwnNew(fs) end                   -- OwnFont.lua's record of it is old too
            if latest[fs] then Newer(fs) end
            return
        end
        if U.BoxBad and U.BoxBad(fs) then return Queue(fs, "last") end
        Again(fs, hand)
    end)
    if ok then return end
    busy, faults[fs], total = false, (faults[fs] or 0) + 1, total + 1
    pcall(Queue, fs, "last")                                    -- the text may be half done: looked at a frame later
    pcall(U.ReportError, tostring(err))
    pcall(U.Fault, keys[fs], tostring(err))
end
H.OnFont = OnFont

-- The label's one SetFontObject hook also ends FontReadBack's hand mark (U.FontHandOff: an object put on since).
local function OnObject(fs, o)
    if o ~= nil and U.FontHandOff then U.FontHandOff(fs, o) end
    OnFont(fs)
end

local function HookFont(fs)
    if hooked[fs] then return end
    hooked[fs] = true
    pcall(hooksecurefunc, fs, "SetFont", OnFont)
    pcall(hooksecurefunc, fs, "SetFontObject", OnObject)
end
function H.Hooked(fs) return hooked[fs] == true end
function H.Taking() return taking > 0 end

-- A module's own call, after its own hooks: U.Glue (CharFix on its later SetText) and the font hook at once.
function H.Watch(fs, key)
    if type(fs) ~= "table" or U.Locked(fs) or (fs.IsForbidden and fs:IsForbidden()) then return end
    if key then keys[fs] = key end
    if U.Glue then U.Glue.Watch(fs, key) end
    HookFont(fs)
end

function H.Busy() return busy end

-- A game tooltip's line (Lines.lua, OpenMap's shared lines): no hook of ours, no file by hand (lesson 18).
local function TipLine(fs)
    local p = fs.GetParent and fs:GetParent()
    return type(p) == "table" and type(p.GetObjectType) == "function" and p:GetObjectType() == "GameTooltip"
end

local function NoHook(fs)
    return type(fs) ~= "table" or U.Locked(fs) or (fs.IsForbidden and fs:IsForbidden()) or TipLine(fs)
end
-- A text on the addon's own Cyrillic font (OwnFont.lua Note): the font hook at once, no take of ours to wait for.
function H.Font(fs) if not NoHook(fs) then HookFont(fs) end end

-- The wrap's font hook goes on one frame later: after the hooks the module puts on right after its take. A font the
-- addon set in between is looked at then (`look`; "hook": ours was given back meanwhile, so it is not the addon's).
-- "last": a text we gave up on that still shows Ukrainian in a font without it.
local later, queued = Weak(), false
local function Turn(fs, what)
    if what == "last" then
        if not Lacks(fs, true) then return end
        local was = U.SaveFont and U.SaveFont(fs)               -- what is on it now: newer than any kept
        if was then was.byhand, latest[fs] = true, was end
        H.ByHand(fs)
    elseif not hooked[fs] then
        HookFont(fs)
        if what == "look" then OnFont(fs, true) end
    end
end
function Queue(fs, what)
    if not (C_Timer and C_Timer.After) then if what ~= "last" then HookFont(fs) end return end
    later[fs] = what
    if queued then return end
    queued = true
    C_Timer.After(0, function()
        queued = false
        local list = later
        later = Weak()
        for f, w in pairs(list) do pcall(Turn, f, w) end
    end)
end
local function Later(fs)
    if NoHook(fs) then return false end
    if not hooked[fs] then Queue(fs, "look") end
    return true
end

-- UADD's own font calls are never the addon's: while one runs (`own`), OnFont does nothing, so a module's off gives
-- each addon its own font back whatever its order (U.FontBack, U.CyrUnfix, U.ButtonBack). Each text our font takes
-- on gets the font hook (Font.lua's two entry points; the lead may move this into Font.lua). U.FontBack gives the
-- addon's newest font (`latest`, set by OnFont) over the module's older record.
local function Own(ok, ...)
    own = own - 1
    if not ok then error((...), 0) end
    return ...
end
-- `taking`: a take runs; a hand mark it makes waits for its end (U.FontHandTaken: hooked here, or by FontReadBack).
local function Done(fs, ok, ...)
    taking = taking - 1
    if not ok and U.FontHandTaken then pcall(U.FontHandTaken, fs, false) end
    return ok, ...
end
local function Took(fs, ...)
    local adopted = false
    if (...) and not busy then
        local ok, yes = pcall(Later, fs)
        adopted = ok and yes == true
    end
    if U.FontHandTaken then pcall(U.FontHandTaken, fs, adopted) end
    return ...
end
for _, name in ipairs({ "FontBack", "CyrUnfix", "ButtonBack", "FontCopyOn", "CyrOnLocked", "CyrOnOwn" }) do
    local base, take = U[name], name:find("^CyrOn") ~= nil
    if type(base) == "function" then
        U[name] = function(fs, ...)
            own = own + 1
            if take then
                taking = taking + 1
                return Took(fs, Own(Done(fs, pcall(base, fs, ...))))
            end
            if type(fs) == "table" and later[fs] == "look" then later[fs] = "hook" end
            if name == "FontBack" and type(fs) == "table" and latest[fs] then
                local was = latest[fs]
                Own(pcall(base, fs, was, select(2, ...)))
                if not U.IsCyrFont((fs:GetFont())) or H.Same(fs, was) then latest[fs] = nil end    -- given back (held: kept)
                return
            end
            return Own(pcall(base, fs, ...))
        end
    end
end

-- ── A tooltip line (Lines.lua Put): (a)+(c) in the file it draws, no font switch; a letter lost: as it came ──────
function U.TipFix(fs, uk, mod)
    local CF = U.CharFix
    if not CF or not CF.Need(uk) then return uk end
    local ok, s, _, uses = pcall(function()
        local path = fs:GetFont()
        if not U.IsCyrFont(path) then return uk end
        return CF.Fix(uk, path, true)
    end)
    if not ok then
        pcall(U.ReportError, tostring(s))
        return uk
    end
    pcall(CF.Note, uses, mod, (fs:GetFont()))
    return type(s) == "string" and s or uk
end
