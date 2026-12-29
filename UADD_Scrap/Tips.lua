-- UADD - Scrap: its tooltips, on the game's GameTooltip: its buttons at the merchant and the bank, its window (a tag's
-- row, an item dropped on the list, the list menu's button), its settings and welcome window, its menus' rows.
--   * Some lines are added by the game's own code for it (a menu row's tooltip) and some by the Sushi library, which
--     may run from another addon's folder. So the file that added a line says nothing: the owner decides, read once a
--     fill by a post-hook on GameTooltip:SetOwner (each line then reads one flag; lessons 12, 84). Every other
--     tooltip of the game leaves there.
--   * An item's row in its window shows the item's own tooltip: not Scrap2's words, so left alone.
--   * A tag's row says which tag it is (row.tag), so the player's tag stays as typed whatever its name (lesson 13).
--   * Hold key and off: a shown line of ours gets its English back, and ours again on release (lesson 88).
-- Any error: the line as it came.

local _, ns = ...
local U = UADD
local find = string.find

local Tp = {}
ns.Tips = Tp

local KEY, FROM, CYR = "scrap", "AddOns[/\\]", "[\208-\210]"      -- FROM: any addon's call; the owner is the test
local W = ns.Words
local TW = {}
local over, owner, hooked, waited = false, nil, false, false
local mineOf = setmetatable({}, { __mode = "k" })            -- an owner -> { its parent then, is it Scrap2's }
local back, nback = {}, 0                                    -- ours -> the English it came from, for a shown line

-- Asked anew: a menu opened or a window was walked (pooled rows change hands).
function Tp.Forget() for o in pairs(mineOf) do mineOf[o] = nil end end

local function Mine(o)
    local p = U.ParentOf(o)
    local m = mineOf[o]
    if m and m[1] == p then return m[2] end
    local yes = ns.Screen.Owned(o) or ns.Menu.Owned(o)
    if yes and type(rawget(o, "id")) == "number" and ns.Screen.InItems(o) then yes = false end
    mineOf[o] = { p, yes }
    return yes
end

-- Its line hooks go on at its first own tooltip, before the fill's first line: who opens none pays nothing a line.
local lines
local function OnOwner(_, o)
    if U.IsSecret(o) or type(o) ~= "table" or not ns.On() then return end
    if Mine(o) then
        over, owner = true, o
        lines.Install()
    end
end

-- Before U.TipLines' own hooks; once (a post-hook stays). An error: the flag stays false (English).
local function OwnerHook()
    local tip = rawget(_G, "GameTooltip")
    if hooked or type(tip) ~= "table" or type(tip.SetOwner) ~= "function" then return end
    hooked = true
    hooksecurefunc(tip, "SetOwner", function(...) over, owner = false, nil U.SafeCall(OnOwner, ...) end)
end

function TW.Maybe(en) return over and W.Maybe(en) end

function TW.Translate(en)
    waited = false
    if not over then return nil end
    local tag = owner and rawget(owner, "tag")
    local uk, wait
    if type(tag) == "table" and U.Plain(tag.name) == en then
        uk = ns.Tags.Of(tag)
    else
        uk, wait = W.Translate(en)
    end
    waited = wait == true and not uk
    if uk then
        if nback >= 100 then back, nback = {}, 0 end
        if back[uk] == nil then nback = nback + 1 end
        back[uk] = en
    end
    return uk
end
function TW.Waited() return waited end

lines = U.TipLines({ tips = { "GameTooltip" }, from = FROM, words = TW, missed = KEY,
    wanted = function() return over and ns.WordsWanted() end })

function Tp.Install()
    if not ns.On() then return end
    OwnerHook()
end

-- The lines shown now: the English of each of ours, or ours again while our font is still on it.
function Tp.Sync()
    local tip = rawget(_G, "GameTooltip")
    if not over or type(tip) ~= "table" or type(tip.NumLines) ~= "function" then return end
    local want, flip = ns.WordsWanted(), {}
    for uk, en in pairs(back) do flip[want and en or uk] = want and uk or en end
    for i = 1, math.min(tonumber(tip:NumLines()) or 0, 30) do
        for _, side in ipairs({ "Left", "Right" }) do
            local fs = rawget(_G, "GameTooltipText" .. side .. i)
            local t = fs and U.Plain(fs:GetText())
            local to = t and flip[t]
            if to and (not find(to, CYR) or U.IsCyrFont((fs:GetFont()))) then fs:SetText(to) end
        end
    end
end

function Tp.Remove()
    Tp.Sync()
    lines.Restore()
end
function Tp.Count() return lines.Count() end
Tp.Words = TW
