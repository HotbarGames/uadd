-- UADD - WhatTheWhisper: our Cyrillic file on its own font objects while the font picked in its settings has none
-- (docs/LESSONS18.md lesson 114).
--
-- Its Font setting sets the file of its 12 font objects (its Theme.fonts), and every text of its windows follows one
-- of them. Its own font (Manrope, in its folder) has our letters, and so has Arial Narrow; Friz Quadrata, Morpheus,
-- Skurri and the rest have none: a pick of one turned every Ukrainian text of its windows into boxes, for good.
--   * A post-hook on each object's setters puts our file there in the same call, at the size and flags just set, so
--     no frame is drawn with boxes. In a fight too: a font object is not protected.
--   * Its own file (`kept`, always the one it set last) goes back when ours leaves its windows: off, another language
--     picked in its list. In a fight that waits with the words (Module.lua), so the font waits too: `on` is what the
--     windows show now, not what is wanted. The hold key keeps our font, only the text changes (lesson 32).
--   * A file that has our letters is left alone. Where our file does not take, its own stays: the core's box guard.

local _, ns = ...
local U = UADD
local F = {}
ns.Fonts = F

local OWN = "\\whatthewhisper\\media\\fonts\\"      -- the files it brings: all have our letters
local kept = {}                                     -- its font object -> { file, size, flags } it set, while ours is on
local hooked = {}
local on, busy = false, false

local function Draws(path)
    if U.IsCyrFont(path) then return true end
    return type(path) == "string" and path:lower():gsub("/", "\\"):find(OWN, 1, true) ~= nil
end

local function Put(o, path, size, flags)
    busy = true
    pcall(o.SetFont, o, path, size, flags)
    busy = false
end

local function Check(o)
    if busy then return end
    kept[o] = nil                                   -- it set a font now: that one is its own
    if not on then return end
    local path, size, flags = o:GetFont()
    local ours = U.CyrFontPath()
    if Draws(path) or not (path and ours) then return end
    Put(o, ours, size, flags or "")
    if U.IsCyrFont((o:GetFont())) then
        kept[o] = { path, size, flags or "" }
    else
        Put(o, path, size, flags or "")
    end
end
local function After(o) U.SafeCall(Check, o) end

local function Hook(o)
    if hooked[o] then return end
    hooked[o] = true
    for _, m in ipairs({ "SetFont", "SetFontObject", "CopyFontObject" }) do
        if type(o[m]) == "function" then hooksecurefunc(o, m, After) end
    end
end

-- After our words went into its table or out of it, before its redraw (Module.lua Apply; no frame is drawn between):
-- ours on its objects, or its own files back. Its objects are made at its login and stay the same ones.
function F.Sync()
    on = ns.On() and ns.Lang.Mine() and ns.Swap.Active() == "enUS"
    local a = ns.Swap.Addon()
    local list = a and type(a.Theme) == "table" and a.Theme.fonts
    if type(list) ~= "table" then return end
    for _, o in pairs(list) do
        if type(o) == "table" and type(o.SetFont) == "function" and type(o.GetFont) == "function" then
            local was = kept[o]
            if on then
                Hook(o)
                if not was then After(o) end
            elseif was then
                kept[o] = nil
                Put(o, was[1], was[2], was[3])
            end
        end
    end
end
