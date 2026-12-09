-- Fonts for our words in TellMeWhen's windows. TellMeWhen sets the texts itself, from L (ours since Swap.lua),
-- so here the font follows the text (lesson 45); only a label it sets to a game global again and again (Game.lua
-- LABELS) gets our word here too. A line that shows Cyrillic gets UADD's Cyrillic font
-- (U.CyrFix: its own font saved first, read back: lessons 2, 18, 32), any other its own font back (U.CyrUnfix).
--   * Labels in its options (GameFont* objects without Ukrainian letters on Forever) and its buttons
--     (TellMeWhen_ButtonTemplate: every state of the button, U.ButtonCyr / U.ButtonBack, lesson 46).
--   * Its dropdown rows (TMWUIDropDownMenu) set their font by path at every open, after the text: the SetFont
--     hook puts ours back on a Cyrillic row each time (lesson 33).
--   * Text boxes are never touched (the player types there), nor its icons on screen (the player's own texts).
--   * Hooks go on only while the module is on (lesson 37); after an off they only give fonts back. Each runs under
--     ns.Guard (lesson 19). No walk in combat (lesson 36): Module.lua waits for the fight's end.
-- Tooltips (GameTooltip) are the core's (UADD/Hooks.lua).

local _, ns = ...
local U = UADD
local F = {}
ns.Fonts = F

local ROOTS = { "TellMeWhen_IconEditor", "TMWDropDowns", "TellMeWhen_SimpleDialog", "TellMeWhen_MetaIconOptions" }
local DEPTH, MAX = 14, 4000

local kept = setmetatable({}, { __mode = "k" })     -- FontString -> its own font (U.SaveFont), while ours is on
local hooked = setmetatable({}, { __mode = "k" })   -- FontString -> true (hooks on)
local buttons = setmetatable({}, { __mode = "k" })  -- Button -> its label
local busy = false

local CYR = "[\208\209]"
local function Shows(fs)
    local ok, t = pcall(fs.GetText, fs)
    return ok and type(t) == "string" and t:find(CYR) ~= nil
end

local function Kind(f)
    local ok, k = pcall(f.GetObjectType, f)
    return ok and k or nil
end

-- One line as the text asks now. Off: only give back, and only once its English is back: a line that still shows
-- ours (an off in combat, where the redraw waits for the fight's end) keeps our font until then (lesson 45).
-- A game global it sets again on each refresh (a dropdown's shown pick: NONE, a sound channel): ours at once, while
-- our words are wanted, only at that global's own spot (Game.lua: never a name the player typed, lesson 13). Held and
-- off it sets its English itself; Redraw.lua gives back what is shown. A line we swapped here that still shows ours
-- gets its English back here too while held or off, also a hidden one Redraw.lua does not walk (lesson 23: only ours).
local swapped = setmetatable({}, { __mode = "k" })  -- FontString -> the label of ours put there by Live
local function Live(fs)
    local ok, t = pcall(fs.GetText, fs)
    if not ok then return end
    if not ns.WordsWanted() then
        local en = swapped[fs] and swapped[fs] == t and ns.Game.BackAt(fs, t)
        swapped[fs] = nil
        if en then pcall(fs.SetText, fs, en) end
        return
    end
    local ua = ns.Game.LabelAt(fs, t)
    if ua and pcall(fs.SetText, fs, ua) then swapped[fs] = ua end
end

local function Follow(fs)
    if busy then return end
    busy = true
    local ok, err = pcall(Live, fs)                  -- an error there must not leave busy set (no line followed again)
    if Shows(fs) then
        if ns.On() then pcall(U.CyrFix, fs, kept) end
    else
        pcall(U.CyrUnfix, fs, kept)
    end
    busy = false
    if not ok then error(err, 0) end                 -- still counted by ns.Guard
end

local function FollowButton(b)
    local fs = buttons[b]
    if not fs then return end
    Follow(fs)
    if Shows(fs) then
        if ns.On() then pcall(U.ButtonCyr, b) end
    else
        pcall(U.ButtonBack, b)
    end
end

local OnText = ns.Guard(function(fs) Follow(fs) end)
local OnButton = ns.Guard(function(b) FollowButton(b) end)

local function Hook(fs)
    if hooked[fs] or not ns.On() or U.Locked(fs) then return end
    hooked[fs] = true
    hooksecurefunc(fs, "SetText", OnText)
    if fs.SetFormattedText then hooksecurefunc(fs, "SetFormattedText", OnText) end
    if fs.SetFont then hooksecurefunc(fs, "SetFont", OnText) end
    if fs.SetFontObject then hooksecurefunc(fs, "SetFontObject", OnText) end
end

local function HookButton(b)
    if buttons[b] or not ns.On() then return end
    local ok, fs = pcall(b.GetFontString, b)
    if not ok or type(fs) ~= "table" then return end
    buttons[b] = fs
    Hook(fs)
    hooksecurefunc(b, "SetText", OnButton)
    if b.SetFormattedText then hooksecurefunc(b, "SetFormattedText", OnButton) end
end

local function Walk(f, depth, seen)
    if depth > DEPTH or seen.n >= MAX or type(f) ~= "table" then return end
    seen.n = seen.n + 1
    local kind = Kind(f)
    if not kind or kind == "EditBox" or kind == "GameTooltip" then return end
    if kind == "Button" or kind == "CheckButton" then
        if type(f.GetFontString) == "function" then HookButton(f) FollowButton(f) end
    end
    for _, r in ipairs(U.Regions(f)) do
        if Kind(r) == "FontString" then Hook(r) if hooked[r] then Follow(r) end end
    end
    for _, c in ipairs(U.Children(f)) do Walk(c, depth + 1, seen) end
end

local function Roots()
    local list = {}
    for _, name in ipairs(ROOTS) do
        local f = rawget(_G, name)
        if type(f) == "table" then list[#list + 1] = f end
    end
    return list
end
F.Roots = Roots

-- A frame made later under one of the roots (a dropdown row, an editor panel): walked when born. U.OnNewFrame
-- gives CreateFrame's (kind, name, parent), never the frame: it runs for every frame of the game, so the cheap
-- tests go first (lesson 12) and each parent's answer is kept until the next Install.
local rootSet = setmetatable({}, { __mode = "k" })
local underSeen = setmetatable({}, { __mode = "k" })
local function Under(f)
    local first = f
    if underSeen[first] ~= nil then return underSeen[first] end
    local yes = false
    for _ = 1, 10 do
        if type(f) ~= "table" or type(f.GetParent) ~= "function" then break end
        if rootSet[f] then yes = true break end
        local ok, p = pcall(f.GetParent, f)
        if not ok then break end
        f = p
    end
    underSeen[first] = yes
    return yes
end
-- The new frame: by its name when it has one and sits under that parent, else the parent's last child.
local function Born(name, parent)
    local f = name and rawget(_G, name)
    if type(f) == "table" and type(f.GetParent) == "function" then
        local ok, p = pcall(f.GetParent, f)
        if ok and p == parent then return f end
    end
    local kids = U.Children(parent)
    return kids[#kids]
end
local OnNew = ns.Guard(function(_, name, parent)
    if type(parent) ~= "table" and type(parent) ~= "string" then return end
    if not ns.On() or not next(rootSet) then return end
    if type(parent) == "string" then parent = U.Plain(parent) and rawget(_G, parent) end
    if type(parent) ~= "table" or not Under(parent) then return end
    local f = Born(U.Plain(name), parent)
    if type(f) == "table" then Walk(f, 0, { n = MAX - 50 }) end   -- a frame just made: its own few, never more
end)

local newHook = false
function F.Install()
    if not ns.On() then return end
    for k in pairs(underSeen) do underSeen[k] = nil end
    for _, r in ipairs(Roots()) do rootSet[r] = true end
    if not newHook then newHook = U.OnNewFrame(OnNew) end
end

-- Every known line as its text asks now; a walk from the roots first while on (new frames since).
function F.Sync()
    if ns.On() then
        F.Install()
        for _, r in ipairs(Roots()) do Walk(r, 0, { n = 0 }) end
    end
    for b in pairs(buttons) do U.SafeCall(FollowButton, b) end
    for fs in pairs(hooked) do U.SafeCall(Follow, fs) end
end

-- Off: every font of ours back (also while the key is held) where the English is back. A line that still shows
-- ours (an off in combat: the redraw waits) keeps our font; Fonts.Sync after the fight gives it back.
function F.Restore()
    U.FontsForced(function()
        for b, fs in pairs(buttons) do
            if not Shows(fs) then pcall(U.ButtonBack, b) end
        end
        for fs in pairs(kept) do
            if not Shows(fs) then pcall(U.CyrUnfix, fs, kept) end
        end
    end)
end

function F.Count()
    local n = 0
    for _ in pairs(kept) do n = n + 1 end
    return n
end
