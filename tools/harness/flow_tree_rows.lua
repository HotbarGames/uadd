-- Steps of flow_tree_rows.py: the rows of the game's Options list (UADD/TreeRows.lua, lesson 30). The list, as the client
-- draws it: a row's label is written from the category's name when the list draws the row, gets the game's font object of
-- its state then and at each hover and pick, and a row is used again for another page. Run in a started game.
local H, U = HARNESS, UADD
local M = {}
H.treeRows = M
local panel = SettingsPanel
local CYR = "[\208\209][\128-\191]"
local LATIN = "Fonts\\SKURRI.TTF"                 -- a font without our letters, on the game's texts
local rows, shown, still = {}, {}, false
local side = CreateFrame("Frame", nil, panel)       -- real frames, so the modules' walkers meet them too
local box = CreateFrame("Frame", nil, side)

local function State(r, lit) r.Label:SetFontObject(lit and GameFontHighlight or GameFontNormal) end
local function Row(i)
    local r = CreateFrame("Button", nil, box)
    r.Label = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    r.GetElementData = function() return { data = { category = shown[i] } } end
    rows[i] = r
    return r
end
box.ForEachFrame = function(_, fn) for i, r in ipairs(rows) do if shown[i] then fn(r) end end end
function box:Update()
    for i, cat in ipairs(shown) do
        local r = rows[i] or Row(i)
        r.Label:SetText(cat:GetName())
        if not still then State(r, false) end
    end
end
panel.CategoryList, side.ScrollBox = side, box
for _, o in ipairs({ GameFontNormal, GameFontHighlight }) do
    local _, size, flags = o:GetFont()
    o:SetFont(LATIN, size, flags)
end

local function Wait(s) for _ = 1, math.ceil(s / 0.05) do H.step(0.05) end end
local function Uadd(msg) H.call("/uadd " .. msg, SlashCmdList.UADD, msg) end
local function Key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    Wait(0.5)
end
local function Draw(list) shown = list box:Update() end
local function Text(i) return rows[i].Label:GetText() end
local function Font(i) return (rows[i].Label:GetFont()) end
local function Fake(name)
    return { name = name, GetName = function(s) return s.name end, SetName = function(s, n) s.name = n end }
end
local function Names(list) local t = {} for i, c in ipairs(list) do t[i] = c:GetName() end return t end

-- What is wrong with the rows on screen: each must show `want` in a font of its letters: ours, or the game's own.
local function Bad(want, own)
    for i in ipairs(shown) do
        local t, f = Text(i), Font(i)
        if t ~= want[i] then return ("row %d: %s, wanted %s"):format(i, t, want[i]) end
        if t:find(CYR) and not U.IsCyrFont(f) then return ("boxes: %s in %s"):format(t, f) end
        if own and not t:find(CYR) and f ~= LATIN then return ("row %d: %s in %s"):format(i, t, f) end
    end
end
-- The same after each hover and pick.
local function Mouse(want, own)
    for _, lit in ipairs({ true, false }) do
        for i in ipairs(shown) do State(rows[i], lit) end
        local bad = Bad(want, own)
        if bad then return (lit and "hover " or "left ") .. bad end
    end
end

-- One module: its key and its categories (nil: every one whose name it turned).
function M.module(key, list)
    local out, alien = {}, Fake("Wobbly gizmos")
    local function Res(name, bad) out[#out + 1] = { name, not bad, bad or "" } end
    H.combat = false
    Uadd(key .. " off") Wait(2)
    list = list or H.settingsCategories()
    local was = Names(list)
    Uadd(key .. " on") Wait(2)
    local cats, en, uk = {}, {}, {}
    for i, c in ipairs(list) do
        local now = c:GetName()
        if now ~= was[i] and now:find(CYR) then cats[#cats + 1], en[#en + 1], uk[#uk + 1] = c, was[i], now end
    end
    Res("names", #cats == 0 and "no page name of its is ours" or nil)
    if #cats == 0 then return out end
    M.names = table.concat(uk, ", ")
    panel:Show()
    Draw(cats)
    Res("drawn", Bad(uk))
    Res("hover", Mouse(uk))
    local mixed, wantUk, wantEn = {}, {}, {}
    for i = 1, #cats do mixed[i], wantUk[i], wantEn[i] = alien, "Wobbly gizmos", "Wobbly gizmos" end
    mixed[#cats + 1], wantUk[#cats + 1], wantEn[#cats + 1] = cats[1], uk[1], en[1]
    Draw(mixed)
    Res("used again", Bad(wantUk, true))
    Draw(cats)
    Key(true)
    local held = Bad(en)
    Key(false)
    Res("held", held or Bad(uk))
    H.combat = true
    Draw(cats)
    local bad = Bad(uk) or Mouse(uk)
    still = true                                  -- the list writes a row's words only, its font object stays
    Draw(mixed)
    bad = bad or Bad(wantUk, true)
    Draw(cats)
    Res("fight", bad or Bad(uk))
    Uadd(key .. " off")
    bad = Bad(en, true)
    Draw(cats)
    bad = bad or Bad(en, true)
    Draw(mixed)
    bad = bad or Bad(wantEn, true)
    still = false
    Draw(cats)
    Res("off in a fight", bad or Bad(en, true) or Mouse(en, true))
    H.combat = false
    Wait(2.5)                                     -- the window stays open: nothing else asks for the names
    local left
    for i, c in ipairs(cats) do if c:GetName() ~= en[i] then left = c:GetName() end end
    Res("off after the fight", left and "still ours: " .. left or Bad(en, true))
    Uadd(key .. " on") Wait(2)
    Draw(cats)
    Res("on again", Bad(uk))
    panel:Hide()
    return out
end

-- The core alone: two made-up modules on one list.
function M.core()
    local out, T = {}, U.TreeRows
    local function Res(name, bad) out[#out + 1] = { name, not bad, bad or "" } end
    -- the same Ukrainian for two English names: each row's own English comes back
    local a, b, c, plain = Fake("Zork options"), Fake("Quix"), Fake("Zork general"), Fake("Plonk")
    local wants = {}
    local function Turn(key, on)
        wants[key] = on
        for _, x in ipairs({ { "one", a, "Zork options", "Загальне" }, { "one", b, "Quix", "Квікс" }, { "two", c, "Zork general", "Загальне" } }) do
            if x[1] == key then T.Name(key, x[2], x[3], x[4]) x[2]:SetName(on and x[4] or x[3]) end
        end
        T.Show(key, on)
    end
    local hooks, reads, count, hook = {}, 0, 0, hooksecurefunc
    hooksecurefunc = function(t, name, fn)
        local by = debug.getinfo(2, "S")           -- the core's other files hook a label of ours too, once each
        if type(name) == "string" and type(t) == "table" and by and by.source:find("TreeRows", 1, true) then
            count = count + 1
            hooks[t] = hooks[t] or {}
            hooks[t][name] = (hooks[t][name] or 0) + 1
        end
        return hook(t, name, fn)
    end
    local each = box.ForEachFrame
    box.ForEachFrame = function(...) reads = reads + 1 return each(...) end

    panel:Hide()
    Turn("one", true) Turn("two", true)
    Draw({ a, b, c, plain })
    Res("closed: no row is read", reads > 0 and reads .. " times" or nil)
    panel:Show()
    Res("opened: rows drawn another way", Bad({ "Загальне", "Квікс", "Загальне", "Plonk" }, true))
    Draw({ c, plain, a, b }) Draw({ a, c, b, plain })
    Res("two modules: rows used again for each other's pages", Bad({ "Загальне", "Загальне", "Квікс", "Plonk" }, true)
        or Mouse({ "Загальне", "Загальне", "Квікс", "Plonk" }, true))
    local twice
    for t, names in pairs(hooks) do for name, n in pairs(names) do if n > 1 then twice = name .. " " .. n .. " times" end end end
    -- the plain row has shown one of ours by now: 4 labels of 2 hooks, the list's one
    Res("one hook per label and one on the list", twice or count ~= 9 and count .. " hooks" or nil)
    Turn("one", false)
    Res("one off: its rows English, the other's ours", Bad({ "Zork options", "Загальне", "Quix", "Plonk" }, true))
    Turn("two", false)
    Res("both off: each row's own English", Bad({ "Zork options", "Zork general", "Quix", "Plonk" }, true))
    Turn("one", true) Turn("two", true)
    -- held: a row given to another page keeps our font till the key is up
    Key(true)
    Turn("one", false) Turn("two", false)
    still = true                                   -- the list writes a row's words only, its font object stays
    Draw({ plain, a, b, c })
    still = false
    Key(false)
    Turn("one", true) Turn("two", true)
    Res("a row used again while held", Bad({ "Plonk", "Загальне", "Квікс", "Загальне" }, true))
    shown = { plain, a, b, plain }                 -- one row written again by itself, the list not drawn
    rows[4].Label:SetText("Plonk")
    Res("a row written by itself", Bad({ "Plonk", "Загальне", "Квікс", "Plonk" }, true))
    Draw({ plain, a, b, c })
    local path = U.CyrFontPath
    U.CyrFontPath = function() return nil end      -- no font of ours to be had
    for i in ipairs(shown) do State(rows[i], true) end
    local bad = Bad({ "Plonk", "Zork options", "Quix", "Zork general" }, true)
    Draw({ a, b, c, plain })
    bad = bad or Bad({ "Zork options", "Quix", "Zork general", "Plonk" }, true)
    U.CyrFontPath = path
    Res("no font of ours: each row's own English", bad)
    Draw({ a, b, c, plain })
    Res("a font again: ours", Bad({ "Загальне", "Квікс", "Загальне", "Plonk" }, true))
    local field
    for _, r in ipairs(rows) do for k in pairs(r) do if k ~= 0 and k ~= "Label" and k ~= "GetElementData" and not tostring(k):find("^__") then field = tostring(k) end end end
    for _, x in ipairs({ a, b, c }) do for k in pairs(x) do if k ~= "name" and k ~= "GetName" and k ~= "SetName" then field = tostring(k) end end end
    Res("no field of ours on a row or a category", field)
    hooksecurefunc, box.ForEachFrame = hook, each
    panel:Hide()
    return out
end
