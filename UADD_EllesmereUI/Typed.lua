-- UADD - EllesmereUI: names the player typed that reach its own L (lesson 13 again).
-- Its Shown Communities picker (EllesmereUI_Communities.lua PickerItems, on the Chat and Minimap options pages) lists
-- the player's communities as rows of a checkbox dropdown, and the dropdown draws each row and its summary through
-- EllesmereUI.L (EllesmereUIOptions/EllesmereUI_Widgets_CheckboxDropdowns.lua). A community named like one of its
-- texts would show our Ukrainian, and every other name would be noted as missed. Known by source, never by words:
--   * the names its C.List gives now (it reads C_Club; PickerItems, GatherOnline and CountOnline all call it through
--     the table, so a dropdown built while we were off still passes here): L gives such a name as it is;
--   * the picker's own frames (C.BuildPicker puts its dropdown in rgn._control; the dropdown keeps its menu in
--     _ddMenu): only there does the walker leave such a name as typed. Anywhere else the same text is a label of the
--     addon, so hold and off still give its English back (Screen.lua).
-- The set is the last two lists' names, so a community the player left is forgotten.
-- Both wraps as Wrappers.lua's (lesson 37 again): only while on; the addon's own function kept (`orig`); off puts
-- back the function right under ours, only while ours is on top; never ours saved as theirs; and a call of ours made
-- from under ours (another addon's wrapper left over ours across off and on) goes straight to the addon's own, so a
-- wrapper pair can never loop into a stack overflow.

local _, ns = ...
local U = UADD

local T = {}
ns.Typed = T

local ROWS, UP = 200, 8                          -- rows read per list; parents climbed to find a picker
local NAMES = { "List", "BuildPicker" }
local cur, old = {}, {}                          -- names of the last list, and of the one before
local pickers = setmetatable({}, { __mode = "k" })   -- its picker dropdowns (rgn._control after C.BuildPicker)
local orig, under, mine, isMine = {}, {}, {}, {}
local depth = { List = 0, BuildPicker = 0 }

local function Comm()
    local eui = rawget(_G, "EllesmereUI")
    local c = type(eui) == "table" and rawget(eui, "Communities")
    return type(c) == "table" and c or nil
end

local function Fault(err)
    pcall(U.ReportError, tostring(err))
    if type(U.Fault) == "function" then pcall(U.Fault, "eui", tostring(err)) end
end

local function Note(list)
    if type(list) ~= "table" then return end
    local fresh = {}
    for i = 1, ROWS do
        local club = list[i]
        if club == nil then break end
        local n = type(club) == "table" and U.Plain(rawget(club, "name"))
        if n and n ~= "" then fresh[n] = true end
    end
    old, cur = cur, fresh
end

local function Picked(_, rgn)
    local dd = type(rgn) == "table" and rawget(rgn, "_control")
    if type(dd) == "table" then pickers[dd] = true end
end

local AFTER = { List = Note, BuildPicker = Picked }

-- The function under ours. Inside a call of ours (another addon's wrapper over ours calls us again): the addon's own.
local function Below(name)
    local fn = under[name]
    if depth[name] > 1 or type(fn) ~= "function" or isMine[fn] then fn = orig[name] end
    if isMine[fn] then return nil end
    return fn
end

-- Its own result, whole; ours only looks at it (an error of ours is reported, never passed on; theirs goes on).
local function Call(name, ...)
    depth[name] = depth[name] + 1
    local fn = Below(name)
    if type(fn) ~= "function" then
        depth[name] = depth[name] - 1
        if name == "List" then return {} end
        return nil
    end
    local ok, r = pcall(fn, ...)
    local top = depth[name] == 1
    depth[name] = depth[name] - 1
    if not ok then error(r, 0) end
    if top then
        local okA, err = pcall(AFTER[name], r, ...)
        if not okA then Fault(err) end
    end
    return r
end

mine.List = function(...) return Call("List", ...) end
mine.BuildPicker = function(...) return Call("BuildPicker", ...) end
for _, name in ipairs(NAMES) do isMine[mine[name]] = true end

-- Is this text a name the player typed (one of their communities)? s: a plain string (the caller tested it).
function T.Is(s)
    return cur[s] == true or old[s] == true
end

-- Is fs a label of its community picker (the dropdown's button or its menu) that shows such a name? s: fs's text.
function T.Row(fs, s)
    if not T.Is(s) or next(pickers) == nil then return false end
    local menus = {}
    for dd in pairs(pickers) do
        local m = rawget(dd, "_ddMenu")
        if type(m) == "table" then menus[m] = true end
    end
    local f = fs
    for _ = 1, UP do
        local ok, p = pcall(f.GetParent, f)
        if not ok or type(p) ~= "table" then return false end
        if pickers[p] or menus[p] then return true end
        f = p
    end
    return false
end

function T.Install()
    if not ns.On() then return end
    local c = Comm()
    if not c then return end
    for _, name in ipairs(NAMES) do
        local fn = rawget(c, name)
        if type(fn) == "function" and not isMine[fn] then
            if orig[name] == nil then orig[name] = fn end
            under[name] = fn
            c[name] = mine[name]
        end
    end
end

function T.Remove()
    local c = Comm()
    if not c then return end
    for _, name in ipairs(NAMES) do
        if rawget(c, name) == mine[name] then
            local fn = under[name]
            if type(fn) ~= "function" or isMine[fn] then fn = orig[name] end
            if type(fn) == "function" then c[name] = fn end
        end
    end
end

function T.Forget() cur, old = {}, {} end        -- for the checks
function T.OnTop(name) local c = Comm() return c ~= nil and rawget(c, name or "List") == mine[name or "List"] end
