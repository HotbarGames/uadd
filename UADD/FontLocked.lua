-- UADD core: U.Locked, a menu region we may not change a font on by hand (split out of Font.lua; used by
-- FontObject.lua, Font.lua, ButtonFont.lua and the walker).

local U = UADD

-- ── Menu regions (docs/LESSONS3.md lesson 38) ─────────────────────────────────────────────────────
-- The game's menus (MenuUtil.CreateContextMenu, the new dropdowns: Blizzard_Menu) lend their
-- FontStrings out with a new metatable. Even READING "SetFont" from one reports "Use of function
-- 'SetFont' is disallowed", and so does calling what it gives back, inside pcall too. Such a region's
-- metatable has a TABLE __newindex (writes go to a side table); a plain FontString's has none. Only
-- SetFontObject may change its font, and the menu puts its own font back when the menu closes.
function U.Locked(fs)
    if type(fs) ~= "table" then return false end
    local ok, mt = pcall(getmetatable, fs)
    if not ok or type(mt) ~= "table" then return false end
    local okN, ni = pcall(rawget, mt, "__newindex")
    return okN and type(ni) == "table"
end
