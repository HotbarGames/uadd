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
