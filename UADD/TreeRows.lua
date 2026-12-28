-- ── Our names of an addon's settings pages, on the rows of the game's Options list ────────────────────────────────
-- (docs/LESSONS3.md lesson 30). A module renames its pages' categories itself; the row that shows a name is the
-- game's, in the game's Latin font: our word there would be boxes (lesson 32). Here, once for every module:
--   U.TreeRows.Name(key, cat, en, uk)   the category's two names, each time the module turns it (both ways)
--   U.TreeRows.Show(key, on)            are that module's names ours now: on, off, the hold key; rows on screen follow
--   U.TreeRows.Rows(key)                its rows on screen: row -> category (for a self-test)
-- The font follows what the label shows (lesson 45), whatever the module's state and in a fight too: a label is no
-- protected frame, and until the fight's end a name may still be ours with its module off. A label that takes no
-- font of ours shows the English. A row used again for another page: that page's module, or the game's own font.
--   * One hook on the list's Update (rows drawn), one on the window's OnShow (rows drawn another way), one each on a
--     label's SetText and SetFontObject (the game sets a font object at each hover and pick). None works while the
--     window is closed.
--   * State only in weak tables here: never a field on a row, a label or a category (the addon's pages may hold
--     secure rows; a field of ours would taint).
--   * Not U.Safe (lesson 19): the hooks also put the English back, so they run after an off for errors too. An
--     error is reported and counted for the module whose row it was.

local U = UADD
local T = {}
U.TreeRows = T

local CYR = "[\208-\210]"
local function Weak(mode) return setmetatable({}, { __mode = mode or "k" }) end
local names = Weak()                        -- category -> { key =, en =, uk = }
local on = {}                               -- module key -> its names are ours now
local rows = Weak()                         -- labels in our font -> their own font
local heard, rowOf = Weak(), Weak("kv")     -- labels with our hooks; label -> its row

local function Field(t, k)
    local v = type(t) == "table" and t[k]
    return type(v) == "table" and v or nil
end

-- The list on screen; nil: the window is closed.
local function List()
    local P = Field(_G, "SettingsPanel")
    local box = Field(Field(P, "CategoryList"), "ScrollBox")
    if not box or type(box.ForEachFrame) ~= "function" or not P:IsShown() then return nil end
    return box
end

-- The names of the page a row shows now, when a module gave them; and its category.
local function Of(row)
    local data = type(row.GetElementData) == "function" and row:GetElementData()
    local cat = Field(Field(data, "data"), "category")
    return cat and names[cat], cat
end

local function Failed(key, err)
    err = tostring(err)
    pcall(U.ReportError, err)
    if key and type(U.Fault) == "function" then pcall(U.Fault, key, err) end
end

local function Turn(fs, n)
    if n then
        local ok, took = pcall(U.CyrFix, fs, rows)
        if not (ok and took) then fs:SetText(n.en) end
        if not ok then error(took, 0) end
    elseif U.IsCyrFont((fs:GetFont())) then
        U.CyrUnfix(fs, rows)
    else
        rows[fs] = nil                      -- the game has given it another font object since
    end
end

-- A label with a word of ours: our font on it, or its English. With another text: its own font back.
local facing = false
local function Face(fs)
    if facing then return end               -- our own calls in Turn
    local row = rowOf[fs]
    local n = row and Of(row)
    local ours = n and U.Plain(fs:GetText()) == n.uk
    if not ours and not rows[fs] then return end
    facing = true
    local ok, err = pcall(Turn, fs, ours and n or nil)
    facing = false
    if not ok then Failed(n and n.key, err) end
end
local function Heard(fs)
    local ok, err = pcall(Face, fs)
    if not ok then Failed(nil, err) end
end

local function Draw(row)
    local n, fs = Of(row), Field(row, "Label")
    if not n or not fs then return end
    rowOf[fs] = row
    if not heard[fs] then
        heard[fs] = true
        hooksecurefunc(fs, "SetText", Heard)
        hooksecurefunc(fs, "SetFontObject", Heard)       -- a file set by hand: the core's own hook
    end
    local want = on[n.key]
    if U.Plain(fs:GetText()) == (want and n.en or n.uk) then fs:SetText(want and n.uk or n.en) end
    Face(fs)
end

local function Paint()
    local box = next(names) ~= nil and List()
    if not box then return end
    box:ForEachFrame(function(row) U.SafeCall(Draw, row) end)
    local list = {}                         -- a row given to another page while the key was held kept our font
    for fs in pairs(rows) do list[#list + 1] = fs end
    for _, fs in ipairs(list) do Heard(fs) end
end
local function Drawn()
    local ok, err = pcall(Paint)
    if not ok then Failed(nil, err) end
end

local drawn, shown = false, false
local function Hook()                       -- post-hooks on plain frames: also in a fight
    local P = Field(_G, "SettingsPanel")
    local box = Field(Field(P, "CategoryList"), "ScrollBox")
    if not drawn and box and type(box.Update) == "function" then       -- opened, scrolled or unfolded
        drawn = true
        hooksecurefunc(box, "Update", Drawn)
    end
    if not shown and P then shown = U.HookScript(P, "OnShow", Drawn) end
end

function T.Name(key, cat, en, uk)
    if type(cat) ~= "table" or type(en) ~= "string" or type(uk) ~= "string" then return end
    if en == uk or not uk:find(CYR) then return end
    local n = names[cat]
    if n and n.key == key and n.en == en and n.uk == uk then return end
    names[cat] = { key = key, en = en, uk = uk }
end

function T.Show(key, want)
    on[key] = want and true or nil
    if next(names) == nil then return end
    Hook()
    Drawn()
end

function T.Rows(key)
    local out, box = {}, List()
    if not box then return out end
    box:ForEachFrame(function(row)
        local n, cat = Of(row)
        if n and n.key == key and Field(row, "Label") then out[row] = cat end
    end)
    return out
end
