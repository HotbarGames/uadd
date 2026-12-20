-- UADD - OneForAll: its nameless windows on UIParent (Lesson 2 again): no walk root meets them, so each of their texts
-- is caught at birth (Born.lua: a nameless frame on UIParent that keeps its rows in `rows`, or its dungeon map panel
-- marked `_ofaNoBG`, made by its own files) and given to the walker (Screen.lua: its hooks, words, font, hold key, off).
--   * Its shared drop-down list (UI/Widgets.lua UI.OpenDropDown), its cascade menus (UI.OpenCascadeMenu), its "never
--     suggested" lists (UI/QoL.lua showNeverList), its dungeon map settings (UI/DungeonMap.lua buildPop) and its info
--     bar's menus (UI/InfoBar.lua newMenu). Each label is measured right after it is set (lesson 102): the walker's
--     SetText hook puts ours in first, so the window grows to ours.
--   * Ours after the window was measured (the hold key let go, an "on" while it is open): an open list widens to its
--     rows (Refit, one column only); the dungeon map panel to its check box labels (Widen). Never narrower.
--   * The player's own names stay as typed (lesson 13): one of the player's gear sets, weight profiles, Pawn scales.
--   * Its never list: the title "<title>  |  <n items>" (both parts ours: Spaced); a row's item by its row's id through
--     the Item route (Row, lesson 56). "|c..+ <ours>|r" (its "+ New profile"): Plus.
-- Any error leaves the English as it was (the walker's hooks run under its Guard).

local _, ns = ...
local U = UADD
local find, sub, max, ceil = string.find, string.sub, math.max, math.ceil
local W = ns.Words
local P = W.P
local CYR = "[\208-\210]"

local Mn = {}
ns.Menus = Mn

-- Plain tables (the client never frees a frame; its windows reuse their rows): few.
local tops = {}                 -- its windows met (each a nameless child of UIParent)
local texts = {}                -- their texts, given to the walker

local function Top(fs)
    local ui, f = rawget(_G, "UIParent"), fs
    for _ = 1, 5 do
        local p = f:GetParent()
        if p == nil then return nil end
        if p == ui then return f end
        f = p
    end
end

-- A text of its windows, new (Born.lua). Our own row in its language list is not its (Language.lua makes it).
function Mn.Take(fs)
    if texts[fs] or (ns.Lang and ns.Lang.making) then return end
    texts[fs] = true
    local top = Top(fs)
    if top then tops[top] = true end
    if ns.On() then ns.Screen.W.Hook(fs) end
end

-- Lesson 13: in its menus, a name the player gave (a gear set, a weight profile, a Pawn scale) stays as typed.
function Mn.Typed(fs, s)
    if not texts[fs] then return false end
    return W.IsSet ~= nil and W.IsSet(s) or W.GearTyped ~= nil and W.GearTyped(s) or false
end

-- Its never list's row: the item's name (GetItemInfo of the row's id), else "Item <id>", then maybe a grey tail
-- "  |cffb8b0a0<count or nothing>|r". The item through the Item route (ClassicUA first), "Item <id>" by our words, the
-- tail kept; any other tail, a name that is not the row's item's, or no source's word: the whole row English.
local GREY = "  |cffb8b0a0"
function Mn.Row(fs, s)
    if not texts[fs] or #s > 200 then return nil end
    local ok, r = pcall(fs.GetParent, fs)
    local id = ok and type(r) == "table" and rawget(r, "text") == fs and type(rawget(r, "x")) == "table" and rawget(r, "id")
    if type(id) ~= "number" then return nil end
    local head, tail = s, ""
    local a = find(s, GREY, 1, true)
    if a then
        head, tail = sub(s, 1, a - 1), sub(s, a)
        local inner = sub(tail, #GREY + 1, -3)
        if sub(tail, -2) ~= "|r" or not (inner == "" or find(inner, "^x%d+$")) then return false end
    end
    if head == "Item " .. id then
        local uk = W.Translate(head)
        return uk and (uk .. tail) or false
    end
    local okn, name = pcall(GetItemInfo, id)
    if not okn or name ~= head or #head > 80 or find(head, "[|%[%(%)\n]") or find(head, "^%s") or find(head, "%s$") then
        return false
    end
    P.asked = true                                 -- a game name, as in Hand
    local okI, uk = pcall(P.Item, head, id)
    if not okI or type(uk) ~= "string" or uk == head or not find(uk, CYR) or find(uk, "|", 1, true) then return false end
    return uk .. tail
end

-- "<ours>  |  <ours>" (its never list's title and count); "|c<colour>+ <ours>|r" (its "+ New profile").
local SEP = "  |  "
local function Spaced(s)
    if #s > 160 then return nil end
    local a = find(s, SEP, 1, true)
    if not a or find(s, SEP, a + #SEP, true) then return nil end
    local l = W.Atom(sub(s, 1, a - 1))
    local r = l and W.Atom(sub(s, a + #SEP))
    return r and (l .. SEP .. r) or nil
end
local function Plus(s)
    if #s > 120 then return nil end
    local c, x = s:match("^(|c%x%x%x%x%x%x%x%x)%+ ([^|]+)|r$")
    local uk = x and W.Atom(x)
    return uk and (c .. "+ " .. uk .. "|r") or nil
end
local Joined = W.Joined
function W.Joined(s)
    return Joined(s) or Spaced(s) or Plus(s) or nil
end

-- Its dungeon map panel: as wide as its widest check box label (its own measure, UI/DungeonMap.lua refreshPop).
-- A size the client gives: a plain number, else nil (a secret one, lesson 98: the window keeps its own width).
local function Num(v)
    if type(v) ~= "number" or U.Secret(v) then return nil end
    return v
end
local function Shown(f) return f ~= nil and U.Yes(f:IsShown()) end

local function Widen(top)
    local w, tw = 0, Num(top:GetWidth())
    if not tw then return end
    for _, fs in ipairs(U.Regions(top)) do
        if fs:GetObjectType() == "FontString" then
            local _, rel = fs:GetPoint(1)
            if type(rel) == "table" and type(rel.GetObjectType) == "function" and rel:GetObjectType() == "CheckButton" then
                local bw, sw = Num(rel:GetWidth() or 22), Num(fs:GetStringWidth() or 0)
                if not (bw and sw) then return end
                w = max(w, bw + 8 + sw)
            end
        end
    end
    local want = ceil(w + 26)
    if want > tw then top:SetWidth(want) end
end

-- An open list of one column: as wide as its widest row of ours (its own measure: text + 22 + 24 with an arrow or a
-- cross, else 10, + 8). Its never list (rows with no tick) keeps its own width: its row texts have theirs.
local function Refit(top)
    if not Shown(top) then return end
    if rawget(top, "_ofaNoBG") == true then return Widen(top) end
    local rows = rawget(top, "rows")
    local h, tw = Num(top:GetHeight()), Num(top:GetWidth())
    if type(rows) ~= "table" or not (h and tw) then return end
    local n, need = 0, 0
    for i = 1, 60 do
        local r = rows[i]
        if r == nil then break end
        if Shown(r) then
            local fs, arrow, del = rawget(r, "text"), rawget(r, "arrow"), rawget(r, "del")
            if type(fs) ~= "table" or rawget(r, "check") == nil then return end
            local sw = Num(fs:GetStringWidth() or 0)
            if not sw then return end
            n = n + 1
            local pad = (Shown(arrow) or Shown(del)) and 24 or 10
            need = max(need, sw + 22 + pad + 8)
        end
    end
    if n == 0 or math.abs(h - (n * 22 + 8)) > 1 or need <= tw then return end
    need = ceil(need)
    for i = 1, #rows do rows[i]:SetWidth(need - 8) end
    top:SetWidth(need)
end

-- On, off, the hold key (Born.Sync): each text as it should be now (the walker's Hook: hooks one met while off, then
-- ours or the English), then each open window holds its texts.
function Mn.Sync()
    local S = ns.Screen
    if not (S and S.W) then return end
    for fs in pairs(texts) do S.W.Hook(fs) end
    for top in pairs(tops) do Refit(top) end
end

Mn.Refit, Mn.Spaced, Mn.Plus = Refit, Spaced, Plus      -- for the checks
