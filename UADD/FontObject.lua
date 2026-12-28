-- Font objects we may put on a text (docs/LESSONS4.md lesson 47).
-- SetFontObject makes a text, or a font object, inherit from the object given, and the client follows that chain
-- in its own code: a chain that comes back on itself never ends, a stack overflow that kills the game (no pcall
-- catches it). An edit box's GetFontObject gave a nameless font record of the client's own (BugSack's text area,
-- 2026-11-26), and that record put back on the box inherited from itself. So an object goes on a text only when the
-- client knows it by name (the global of its name is this object, as ours are), it is not the text, and its chain
-- ends within DEEP steps, never on a repeat, the text or the text's own nameless record. One set at a time per text:
-- a hook that sets the same text again inside it gets false. Any doubt: false, nothing set.
-- Every put-back of a saved object goes through here (U.FontBack, ButtonFont.lua, the modules' Fonts.lua):
-- tools/test_shared_state.py ("put object") fails a module that calls SetFontObject with a saved one itself.

local U = UADD

-- ── The hold key keeps our font (the owner, 2026-11-27; docs/LESSONS5.md "Lesson 32 again, the hold key") ──────
-- While the English shows for the hold key (U.originalShown, reverse mode too), no font is given back (Font.lua Back,
-- ButtonFont.lua U.ButtonBack): our file has Latin letters, so only the text changes, and every record stays for a
-- later off. Every off path gives the fonts back inside U.FontsForced: the core's module toggle and off for errors
-- (Core.lua, Safe.lua), the box guard's give-up and TellAgain, a font that did not take, the guard's repair, a
-- tooltip cleared or filled again (Lines.lua, AceFont.lua), a popup hidden (Popups.lua).
-- A line of a tooltip that has no lines now or is hidden (ClearLines, SetOwner, Hide) is the game's again: its font
-- goes back also while held, so each module's own OnTooltipCleared needs no forced scope (lesson 18). Read only held.
local forced = 0
local function TipLine(t) return t:GetObjectType() == "GameTooltip" and (t:NumLines() == 0 or not t:IsShown()) end
function U.FontsKept(fs)
    if U.originalShown ~= true or forced ~= 0 then return false end
    if fs == nil or U.Locked(fs) then return true end     -- a menu row (lesson 38): no read on it, no tooltip line
    if type(fs.GetParent) ~= "function" then return true end
    local ok, cleared = pcall(function() return TipLine(fs:GetParent()) end)
    return not (ok and cleared)
end
local function Unforce(ok, ...)
    forced = forced - 1
    if not ok then error((...), 0) end           -- the same error text: Safe.lua finds its module by it
    return ...
end
-- fn(...) with every give-back really done, also while the key is held. Its error goes on to the caller.
function U.FontsForced(fn, ...)
    forced = forced + 1
    return Unforce(pcall(fn, ...))
end

local DEEP = 10
local setting = setmetatable({}, { __mode = "k" })

local function Named(o)
    local ok, yes = pcall(function()
        local n = o:GetName()
        return type(n) == "string" and n ~= "" and rawget(_G, n) == o
    end)
    return ok and yes == true
end

local function Up(o)
    local ok, up = pcall(function() return o.GetFontObject and o:GetFontObject() or nil end)
    if not ok then return false end
    if type(up) == "string" then up = rawget(_G, up) end
    return up
end

-- true: `o` may go on `fs` (fs nil: a button's state object, ButtonFont.lua).
function U.FontObjectOK(fs, o)
    if type(o) ~= "table" or o == fs or type(o.GetFont) ~= "function" or not Named(o) then return false end
    local seen, p, cur = { [o] = true }, o, nil
    for i = 1, DEEP do
        local up = Up(p)
        if up == nil then return true end
        if i == 1 then                            -- read only once o follows an object: ours follows none (no U.Locked)
            cur = fs ~= nil and not U.Locked(fs) and Up(fs) or nil      -- a menu row (lesson 38): no read on it
            if cur ~= nil and (cur == false or Named(cur)) then cur = nil end   -- a named one it follows: no record
        end
        if type(up) ~= "table" or seen[up] or up == fs or up == cur then return false end
        seen[up], p = true, up
    end
    return false
end

-- The object fs follows, as one that may go back on it: the first in its chain that U.FontObjectOK takes. Second
-- result true: it follows an object, but none in its chain may go back (the font then stays as it is).
function U.SafeFontObject(fs)
    local o = Up(fs)
    if o == nil then return nil, false end
    local seen = {}
    for _ = 1, DEEP do
        if type(o) ~= "table" or seen[o] or o == fs then break end
        if U.FontObjectOK(fs, o) then return o, false end
        seen[o] = true
        o = Up(o)
        if o == nil then break end
    end
    return nil, true
end

-- SetFontObject only with an object U.FontObjectOK takes, never inside another set of the same text: true when set.
-- `checked` true: the caller ran U.FontObjectOK(fs, o) just now and set nothing since (Font.lua ObjectOn), so the
-- same check is not run twice (each runs U.Locked; a cost on every Attune pick).
function U.SetFontObject(fs, o, checked)
    if type(fs) ~= "table" or setting[fs] or not (checked == true or U.FontObjectOK(fs, o)) then return false end
    setting[fs] = true
    local ok, err = pcall(fs.SetFontObject, fs, o)
    setting[fs] = nil
    if not ok then error(err, 0) end
    return true
end

-- ── Our object under a line's own file (docs/LESSONS5.md "Lesson 32 again, our object under its own file") ──────
-- Our objects (Font.lua CyrObject marks each). U.SaveFont never saves one as a line's own (a button copy is
-- mapped to its base by U.FontBase first): DJ's journal labels kept UADD_CyrFont3 as "own" after off.
local ourSet = setmetatable({}, { __mode = "k" })
function U.MarkOurObject(o) ourSet[o] = true end
function U.OurObject(o) return o ~= nil and ourSet[o] == true end

-- ── Our objects keep our file (docs/LESSONS18.md lesson 114) ────────────────────────────────────────────────────
-- An addon that puts one font on all of the game's text sets its file on every object GetFonts() lists, ours too, and
-- every text that follows one turns into boxes at once: no hook of a text sees it. So each object of ours is made by
-- U.KeepFont: a post-hook on that object's own setters puts our file, size and flags back in the same call. Their
-- code setting it again inside our put-back is not answered (p.busy), so it is one call of ours for one of theirs.
--   * U.KeptFont(o): the read-back when a kept object is used again (false: ours does not hold, the text stays
--     English). U.FontTick, once a second, also in a fight: one GetFont of each object of ours, so all of it holds
--     too where the hook does not run (only the client shows that it does) or a setter is not one of SETTERS.
--   * One of ours hit = a sweep: objects a module made by its own name (UADD_DJFont1) get our file from the next
--     frame, and the modules draw once more (U.TellAgain): a text of ours on the addon's or the game's own object
--     that had Cyrillic till then gets ours now. After the fight; again at most every GAP s, twice as long each time,
--     from GAP again after CALM s with no sweep. Till that redraw U.OwnFonts (OwnFont.lua) does those texts.
local pins = setmetatable({}, { __mode = "k" })       -- our object -> { path, size, flags, file, at, how, busy, lost }
local SETTERS, GAP, GAP_MAX, CALM = { "SetFont", "SetFontObject", "CopyFontObject" }, 10, 600, 60
local RETRY = 30                                      -- a lost object: the tick tries again only every RETRY s
local queued, nextAt, gap, ticks, lastAt = false, 0, GAP, 0, 0

-- As it read back when ours went on (file, at, how): the client may write a path or a size another way than we do.
local function Holds(p, file, size, flags)
    return p.file ~= nil and file == p.file and (flags or "") == p.how and math.abs((tonumber(size) or 0) - p.at) < 0.05
end

local function PutFile(o, p)
    p.busy = true
    local ok, err = pcall(o.SetFont, o, p[1], p[2], p[3])
    p.busy = nil
    if not ok then error(err, 0) end
    local file, size, flags = o:GetFont()
    local yes = U.IsCyrFont(file)                     -- read back (lesson 2)
    p.file, p.at, p.how = yes and file or nil, tonumber(size) or 0, flags or ""
    return yes
end

local function Adopt()                                -- a module's own named object: ours from now on too
    local path = U.CyrFontPath()
    if not path or type(GetFonts) ~= "function" then return end
    for _, name in ipairs(GetFonts()) do
        local o = type(name) == "string" and name:find("^UADD_") and name ~= "UADD_ProbeFont" and rawget(_G, name)
        if type(o) == "table" and not pins[o] and o.GetFont then
            local p, size, flags = o:GetFont()
            if not U.IsCyrFont(p) then U.KeepFont(o, path, tonumber(size) or 12, flags or "") end
        end
    end
end

local function Redraw()
    if not queued then return end                     -- a sooner one drew already
    if U.AfterCombat(Redraw) then return end
    queued, nextAt, gap = false, GetTime() + gap, math.min(gap * 2, GAP_MAX)
    U.TellAgain()                                     -- while the key is held: nothing, its release draws ours anew
end

local function Swept()
    local now = GetTime()
    local calm = now - lastAt > CALM                  -- from the last sweep, never from the last redraw
    lastAt = now
    if calm then gap, nextAt = GAP, 0 end
    if queued and not calm or not (C_Timer and C_Timer.After) then return end
    queued = true
    if U.ChatTableTick then U.SafeCall(U.ChatTableTick) end
    C_Timer.After(0, function()
        if U.ChatTableTick then U.SafeCall(U.ChatTableTick) end
        U.SafeCall(Adopt)
        local wait = nextAt - GetTime()
        if wait > 0 then C_Timer.After(wait, Redraw) else Redraw() end
        -- what no redraw in this frame did, hidden texts too: a font of their own now, one by one (OwnFont.lua)
        U.SafeCall(U.OwnFonts, true)
    end)
end

local function Restore(o, p)
    if Holds(p, o:GetFont()) then return end
    local ok, yes = pcall(PutFile, o, p)
    if ok and yes then p.lost = nil elseif p.lost then return else p.lost = true end   -- lost (a throw too): said once
    Swept()
    if not ok then error(yes, 0) end
end

local function OnSet(o)
    local p = pins[o]
    if not p or p.busy then return end
    local ok, err = pcall(Restore, o, p)
    if not ok then pcall(U.ReportError, tostring(err)) end
end

-- Our file on our own object, now and after any later call of others on it: true when it took. Ours asked again with
-- another size or flags (ButtonFont.lua): those are kept from then on.
function U.KeepFont(o, path, size, flags)
    local p = pins[o]
    if p then
        p[1], p[2], p[3] = path, size, flags
    else
        p = { path, size, flags }
        pins[o] = p
        for _, m in ipairs(SETTERS) do
            if type(o[m]) == "function" then pcall(hooksecurefunc, o, m, OnSet) end
        end
    end
    return PutFile(o, p)
end

function U.KeptFont(o)
    if pins[o] and Holds(pins[o], o:GetFont()) then return true end
    OnSet(o)
    return U.IsCyrFont((o:GetFont()))
end

function U.FontTick()
    ticks = ticks + 1
    for o, p in pairs(pins) do
        if not p.lost or ticks % RETRY == 0 then OnSet(o) end
    end
    U.SafeCall(U.OwnFonts, queued or GetTime() < nextAt)   -- every text while a redraw waits, or would wait
end

-- Our object did not take (the line keeps a file set by hand over any object, lesson 44): the object it had before
-- goes back, so ours never stays under its file to be saved later as its own. It had none: no object
-- (SetFontObject(nil) keeps the file, client_facts.py nilKeepsFile, nilClearsObject). Never on a menu row.
function U.FontUndo(fs, before, btn)
    if U.Locked(fs) then return end
    if before == nil then pcall(fs.SetFontObject, fs, nil) return end
    if btn then U.LabelOn(fs, before) else U.ObjectOn(fs, before) end
end

-- Ours is on when the file drawn is ours. Our object under the line's own file set by hand draws nothing of ours
-- (the client keeps that file over any object): that line is its own again, so its record may go (Attune's nodes
-- and LiteMount's labels kept records after off). Our object counts alone only on a line with no file.
-- Walk.lua: forget a record only once ours is off the line.
function U.FontOursOn(fs)
    local p = fs:GetFont()
    if p ~= nil then return U.IsCyrFont(p) end
    local o = fs.GetFontObject and fs:GetFontObject() or nil
    local n = type(o) == "table" and o.GetName and o:GetName()
    return type(n) == "string" and n:find("^UADD_CyrFont") ~= nil
end

-- A record with no object of its own (U.SaveFont): our object, if still on, comes off before its file goes back.
function U.FontOursOff(fs)
    if U.Locked(fs) then return end                     -- a menu row (lesson 38): not even a read of its object
    local o = fs.GetFontObject and fs:GetFontObject() or nil
    if not U.OurObject(o) then return end
    local btn = U.LabelButton(fs)
    local own = btn and U.FontBase(btn:GetNormalFontObject())
    if type(own) == "string" then own = rawget(_G, own) end
    if own and U.LabelOn(fs, own) then return end
    pcall(fs.SetFontObject, fs, nil)
end
