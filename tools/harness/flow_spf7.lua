-- Step 22 of flow_spf.py: the journey tracker's right-click menu (UADD_ShortestPathForever ForeverMenu.lua), drawn in
-- ForeverCore's own frames (stand-in spf/ShortestPathForever/Menu.lua), with the module's real data. Its rows as SPF's
-- UI/Tracker.lua and ForeverCore's TrackerHost.lua make them (GPL-3.0-or-later: their English may be here): the title
-- (ours already), Guide me, the Use Hearthstone checkbox, Lock the tracker, the Tracker submenu and its submenus.
-- Runs after flow_spf.lua (HARNESS.spf.h).
local H = HARNESS
local M, R = H.spf, H.spf.R
local h = M.h
local Res = h.Res

local TITLE = "Подорож 2:18, 3.9к ярд."
local ROOT = { "Guide me", "Use Hearthstone", "Show on map", "Clear journey", "Hide the journey tracker",
    "Lock the tracker", "Tracker" }
local SUB = { "Tracker position", "Tracker background", "Hide this section" }
local BACK = { "Off", "25%" }
local SURE = { ["Lock the tracker"] = "Закріпити трекер", ["Off"] = "Вимкнено", ["Tracker background"] = "Фон трекера" }

local function UK(en)
    if en == "25%" then return en end            -- not a word of ours: left as it is
    local ns = h.ns
    return ns.SPF["Code." .. UADD.Hash(en)]
end

local function Entries(state)
    local function Check(text, key)
        return { text = text, kind = "checkbox", isSelected = function() return state[key] end,
            onClick = function() state[key] = not state[key] end }
    end
    local function Radio(text, v)
        return { text = text, kind = "radio", isSelected = function() return state.back == v end,
            onClick = function() state.back = v end }
    end
    local list = { { text = TITLE, kind = "title" } }
    list[#list + 1] = { text = ROOT[1], onClick = function() state.guided = true end }
    list[#list + 1] = Check(ROOT[2], "hearth")
    for i = 3, 5 do list[#list + 1] = { text = ROOT[i] } end
    list[#list + 1] = Check(ROOT[6], "lock")
    list[#list + 1] = { text = ROOT[7], entries = {
        { text = SUB[1], entries = { Radio("Under the quest tracker", 1), Radio("Left of the quest tracker", 2) } },
        { text = SUB[2], entries = { Radio(BACK[1], 0), Radio(BACK[2], 25) } },
        { text = SUB[3], disabled = true },
    } }
    return list
end

-- The shown rows of a level: { text, cyr font, fits (measured with the text it shows), row }
local function Shown(n)
    local f = h.S.MenuLevel(n)
    local out = {}
    if not (f and f:IsShown()) then return out end
    for _, row in ipairs(f.rows) do
        if row:IsShown() then
            local fs = row:GetFontString()
            local w = fs:GetUnboundedStringWidth()
            out[#out + 1] = { fs:GetText(), h.CyrFont(fs), w <= f.bodyWidth and math.abs(w - row.measured) < 0.5, row }
        end
    end
    return out
end
local function Texts(rows) local t = {} for i, r in ipairs(rows) do t[i] = tostring(r[1]) end return table.concat(t, " | ") end
local function Want(list, ours)
    local t = {}
    for i, en in ipairs(list) do t[i] = ours and (UK(en) or "?") or en end
    return table.concat(t, " | ")
end
local function Click(n, i)
    local s = Shown(n)[i]
    local fn = s and s[4]:IsEnabled() and s[4]:GetScript("OnClick")   -- the harness's Click is empty: its script
    if fn then H.call("menu row click", fn, s[4], "LeftButton") end
    M.wait(0.1)
end

R[22] = function()
    local out = {}
    local errs, boxes = #H.errors, h.Boxes()
    local state = { hearth = false, lock = false, back = 50 }
    local S = h.S
    local sure = true
    for en, uk in pairs(SURE) do if UK(en) ~= uk then sure = false end end
    Res(out, "the data has the menu's words (Закріпити трекер, Фон трекера, Вимкнено)", sure, UK("Lock the tracker"))
    S.ContextMenu(Entries(state))
    M.wait(0.1)
    local rows = Shown(1)
    local fonts, fits = true, true
    for i = 2, #rows do fonts = fonts and rows[i][2] fits = fits and rows[i][3] end
    Res(out, "its menu: the title as it is, every row ours, whole",
        Texts(rows) == TITLE .. " | " .. Want(ROOT, true), Texts(rows))
    Res(out, "each row in our Cyrillic font, measured with ours (the level fits it)", fonts and fits,
        tostring(fonts) .. " " .. tostring(fits))
    Click(1, 3)
    Res(out, "a checkbox row still toggles and closes the menu", state.hearth == true and not S.MenuLevel(1):IsShown(),
        tostring(state.hearth))
    S.ContextMenu(Entries(state))
    M.wait(0.1)
    Click(1, 8)
    local sub = Shown(2)
    Res(out, "the submenu row opens its level; its rows ours", S.MenuLevel(1):IsShown() and Texts(sub) == Want(SUB, true),
        Texts(sub))
    Click(2, 2)
    local back = Shown(3)
    Res(out, "its own submenu: ours; a value row (25%) as it is", Texts(back) == Want(BACK, true) and back[1][2],
        Texts(back))
    Click(3, 1)
    Res(out, "a radio row still picks", state.back == 0, tostring(state.back))
    S.ContextMenu(Entries(state))
    M.wait(0.1)
    M.key(true)
    local held = Shown(1)
    M.key(false)
    local again = Shown(1)
    Res(out, "the original-text key held: its English; on release ours",
        Texts(held) == TITLE .. " | " .. Want(ROOT) and Texts(again) == TITLE .. " | " .. Want(ROOT, true),
        Texts(held) .. " || " .. Texts(again))
    M.key(true)
    S.ContextMenu(Entries(state))
    M.wait(0.1)
    held = Shown(1)
    M.key(false)
    again = Shown(1)
    Res(out, "opened while held: its English; on release ours",
        Texts(held) == TITLE .. " | " .. Want(ROOT) and Texts(again) == TITLE .. " | " .. Want(ROOT, true),
        Texts(held) .. " || " .. Texts(again))
    h.Uadd("off")
    local off = Shown(1)
    S.ContextMenu(Entries(state))
    M.wait(0.1)
    local reopened = Shown(1)
    local latin = true
    for i = 2, #reopened do latin = latin and not reopened[i][2] end
    Res(out, "off: the open menu and a new one are its English, in its own font",
        Texts(off) == TITLE .. " | " .. Want(ROOT) and Texts(reopened) == Texts(off) and latin,
        Texts(off) .. " || " .. Texts(reopened))
    h.Uadd("on")
    S.ContextMenu(Entries(state))
    M.wait(0.1)
    Res(out, "on again: a new menu is ours", Texts(Shown(1)) == TITLE .. " | " .. Want(ROOT, true), Texts(Shown(1)))
    S.MenuClose()
    Res(out, "no error and no box on the way", #H.errors == errs and h.Boxes() == boxes,
        (#H.errors - errs) .. " errors, " .. (h.Boxes() - boxes) .. " boxes")
    return out
end
