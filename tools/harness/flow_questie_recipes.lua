-- Lua helpers for flow_questie_recipes.py: the tracked recipes in Questie's tracker. Reached from Python as
-- HARNESS.qrecipes. Run before the game starts.
local H = HARNESS
local M = {}
H.qrecipes = M

-- The proof that the flow has teeth: with M.cut set, UADD_Questie's Recipes.lua runs with one fix taken out (in
-- memory only). Each: the exact text and what goes in its place.
local CUTS = {
    hook = { "if drawing and line and On() then U.SafeCall(Pin, line) end", "" },
    reagent = { "body:sub(1, #name + 2) == name .. \": \"", "false" },
    count = { "if count:match(\"^%d+/%d+$\") then", "if true then" },
    memo = { "if m and m[1] == text then", "if false then" },
    hold = { "U.OnOriginal(function() U.SafeCall(R.Redraw) end, \"Questie\")", "" },
    off = { "    U.SafeCall(R.Redraw)\n    return done", "    return done" },
    arg = { "local text = U.Plain(fs:GetText())          -- not `set`", "local text = U.Plain(set)" },
    fix = { "if not U.OwnCyr(fs) and not U.CyrFix(fs, kept) then", "if false then" },
    later = { "if wait then Later() end", "" },
}
M.cut, M.wasCut = nil, false
local runFile = H.runFile
function H.runFile(addon, path, code)
    local c = M.cut and CUTS[M.cut]
    if addon == "UADD_Questie" and c and path == "Recipes.lua" then
        local a, b = code:find(c[1], 1, true)
        if a then code, M.wasCut = code:sub(1, a - 1) .. c[2] .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end

-- Two tracked recipes: a real one (UALL Forever has its name and its reagents) and a made-up one with one made-up
-- reagent and one real. Ids are the game's where real.
local ITEMS = { [14048] = "Bolt of Runecloth", [3577] = "Gold Bar", [14341] = "Rune Thread",
    [990001] = "Zzyzx Harness Cog" }
local function Slot(id, need) return { required = true, quantityRequired = need, reagents = { { itemID = id } } } end
local RECIPES = {
    [18414] = { name = "Brightcloth Robe", reagentSlotSchematics = { Slot(14048, 5), Slot(3577, 2), Slot(14341, 1) } },
    [990002] = { name = "Zzyzx Harness Gizmo", reagentSlotSchematics = { Slot(990001, 3), Slot(14341, 1) } },
}
M.have = { [990001] = 2 }
M.tracked = {}

local function Pool() return QuestieLoader:ImportModule("TrackerLinePool") end
local function Lines()
    local out, pool, i = {}, Pool(), 1
    while pool.GetLine(i) do out[#out + 1] = pool.GetLine(i) i = i + 1 end
    return out
end

-- UALL Forever's hook as it would be if it read recipe lines too: pinned on every label at the start (before ours),
-- it writes its own word on the real recipe's title while M.uall is set.
M.uallWord = "\208\160\208\190\208\177\208\176 UALL"     -- "Роба UALL"
local function Stand(fs)
    if not M.uall or M.standBusy then return end
    if fs:GetText() == "|cFFFFFF00Brightcloth Robe|r" then
        M.standBusy = true
        fs:SetText("|cFFFFFF00" .. M.uallWord .. "|r")
        M.standBusy = false
    end
end

-- The game's recipe API, then the stand-in on each tracker label. stub: UADD's name routes answer from `stub`
-- (a game without UALL Forever); each name in `wait` answers "not now" that many times first.
function M.setup(stub, wait)
    C_TradeSkillUI = C_TradeSkillUI or {}
    C_TradeSkillUI.GetRecipesTracked = function() return M.tracked end
    C_TradeSkillUI.GetRecipeSchematic = function(id) return RECIPES[id] end
    ItemUtil = ItemUtil or {}
    ItemUtil.GetCraftingReagentCount = function(id) return M.have[id] or 0 end
    local byId = C_Item.GetItemNameByID
    C_Item.GetItemNameByID = function(id) return ITEMS[id] or byId(id) end
    for _, line in ipairs(Lines()) do hooksecurefunc(line.label, "SetText", Stand) end
    if stub then
        M.waits = wait or {}
        local function Route(en)
            local n = M.waits[en]
            if n and n > 0 then M.waits[en] = n - 1 return nil, true end
            return stub[en], false
        end
        UADD.UALL.Spell, UADD.UALL.Item = Route, Route
    end
    return #Lines()
end

-- Tracks the recipes (both, or none) and draws the tracker. Returns the recipe lines.
function M.draw(on)
    M.tracked = on and { 18414, 990002 } or {}
    H.flow.drawTracker(true)
    return M.lines()
end

-- The shown recipe lines (title and reagents, the header not): texts, and whether each is in a Cyrillic font.
function M.lines()
    local texts, cyr = {}, {}
    for _, line in ipairs(Lines()) do
        if line:IsShown() and line.Recipe then
            texts[#texts + 1] = line.label:GetText() or ""
            cyr[#cyr + 1] = UADD.IsCyrFont((line.label:GetFont())) and true or false
        end
    end
    return texts, cyr
end

-- Odd lines on a recipe line (made-up English next to a known name, odd counts, a long text): the count of those that
-- did not stay exactly as they were (Recipes.Line gives nil for each), and the first such.
function M.odd()
    local recipe = { Name = "Brightcloth Robe", Reagents = { { ItemId = 14341, Name = "Rune Thread" } } }
    local cases = { "|cFFEEEEEERune Thread: wobbly gizmo", "|cFFEEEEEERune Thread: 0/1 extra", "Rune Thread: 0/1\nwobbly",
        "Rune Thread wobbly: 0/1", "wobbly Rune Thread: 0/1", "|cFFFFFF00Brightcloth Robe extra|r", "Rune Thread: 1.5/2",
        "Rune Thread: -1/2", "|cFFFFFF00wobbly|cFFFFFF00Brightcloth Robe|r", "Rune Thread: " .. ("9"):rep(5000) .. "/1" }
    local bad, first = 0, nil
    for _, s in ipairs(cases) do
        local ok, out = pcall(H.ns.UADD_Questie.Recipes.Line, s, recipe)
        if not ok or out ~= nil then bad, first = bad + 1, first or (s:sub(1, 60) .. " -> " .. tostring(out)) end
    end
    return bad, first
end

-- No Cyrillic font takes while `on` (UADD.CyrFix and the core font hook's two ways say no and change nothing); the
-- real ones back after.
local real
function M.noFont(on)
    local U = UADD
    real = real or { U.CyrFix, U.CyrOnLocked, U.Hooks.ByHand }
    local function No() return false end
    U.CyrFix, U.CyrOnLocked, U.Hooks.ByHand = on and No or real[1], on and No or real[2], on and No or real[3]
end

function M.asked() return H.ns.UADD_Questie.Recipes.asked end
function M.redraw(n)
    for _ = 1, n do
        QuestieLoader:ImportModule("QuestieTracker"):Update()
        H.flow.wait(0.15)
    end
    return M.lines()
end

function M.hold(down)
    H.flow.key(UADD.OriginalKey and UADD.OriginalKey() or "SHIFT", down)
    H.flow.wait(0.5)
    return M.lines()
end

function M.wait(s) H.flow.wait(s) return M.lines() end
