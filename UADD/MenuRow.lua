-- ── One handler for a game menu row (MenuUtil rows, docs/LESSONS*.md lesson 38/72) ───────────────────────────────
-- U.MenuRow(button, en, uk): our font on the row's fontString (U.CyrOnLocked, read back), then our word through
-- CharFix (a)+(c) in the file it draws (no switch: a menu row takes only font objects), read back. Returns fs when
-- ours is shown; nil when the row keeps its English (no Cyrillic font, a letter CharFix could not draw, not ours as
-- read back). No uk: the row's English. After Hooks.lua, whose wraps U.CyrOnLocked and U.FontBack are.

local U = UADD
local CYRL = "[\208\209][\128-\191]"

local function Put(fs, t)
    if type(fs.SetTextToFit) == "function" then fs:SetTextToFit(t) else fs:SetText(t) end
end
U.MenuPut = Put

function U.MenuRow(button, en, uk)
    local fs = type(button) == "table" and button.fontString or nil
    if type(fs) ~= "table" then return nil end
    if not uk then Put(fs, en) return nil end
    local was = U.SaveFont and not U.IsCyrFont((fs:GetFont())) and U.SaveFont(fs) or nil     -- lesson 32
    local ok, took = pcall(U.CyrOnLocked, fs)
    if not (ok and took and U.IsCyrFont((fs:GetFont()))) then return nil end     -- no Cyrillic font: English
    local function English()                                                     -- English first, then its font
        Put(fs, en)
        if was then pcall(U.FontBack, fs, was) end
    end
    local s, uses, _ = uk, nil, nil                                              -- `_` too: never the global
    if U.CharFix then s, _, uses = U.CharFix.Fix(uk, (fs:GetFont()), true) end
    for _, u in ipairs(uses or {}) do
        if u[2] == "keep" then English() return nil end                      -- a letter we cannot draw: English
    end
    Put(fs, s)
    if U.Plain(fs:GetText()) ~= s then English() return nil end             -- not ours as read back: whole English
    return fs
end

-- An initializer for one row: draw(button, en, uk) under pcall (U.MenuRow or the module's own around it); an error
-- is reported, counted for `key`, and the row shows its English (never our word in a font without our letters).
function U.MenuDrawer(key, draw, en, uk, wanted)
    return function(button)
        if wanted and not wanted() then return end
        local ok, err = pcall(draw, button, en, uk)
        if ok then return end
        pcall(U.ReportError, tostring(err))
        if U.Fault then pcall(U.Fault, key, tostring(err)) end
        pcall(function()
            local fs = button.fontString
            local t = U.Plain(fs:GetText())
            if type(t) == "string" and t:find(CYRL) and not U.IsCyrFont((fs:GetFont())) then Put(fs, en) end
        end)
    end
end
