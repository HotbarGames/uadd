-- /uadd selftest and /uadd audit (UADD/SelfTest.lua): how UADD opens Mastercraft's windows and pages by itself, and
-- puts them back. Only an allow-list of clicks: its own slash command with no word (the window's toggle), with
-- "suggestions" (the one page with no menu row) and with "trade" (the trade board's toggle); and the OnClick of the
-- menu rows of its main window (MastercraftFrame.nav) whose page id is in ALLOW. Nothing else is clicked: no craft,
-- buy, queue, track, reset or checkbox, no other button of the window.
-- Never: in a fight (each step asks first), a protected frame, the compact view (its slash command would turn the
-- compact view off in its saved settings: then nothing opens and the audit says why), a profession window (opening
-- one casts: the recipe panel is read only when the player has one open, else listed as not opened), the item
-- tracker (its toggle saves whether it shows), the trade board when its settings turn it off.
-- Close puts back the page the player had (its menu row, or "suggestions"), the trade board shown or not, and the
-- main window shown or not. Mastercraft saves none of these, so a /reload mid-run needs no recover.
local _, ns = ...
local U = UADD
if type(U.SelfTestRecipe) ~= "function" then return end

-- The pages of its main window's menu, by Mastercraft's own page ids (code names, not its words).
local ALLOW = { home = true, alts = true, codex = true, cooldowns = true, crafters = true, forever = true,
                gold = true, professions = true, settings = true }
local SUGGEST, TRADE = "suggestions", "trade board"

local function InCombat()
    local ok, yes = pcall(InCombatLockdown)
    return ok and yes and true or false
end

local function Shown(f)
    if type(f) ~= "table" or type(f.IsShown) ~= "function" then return false end
    local ok, v = pcall(f.IsShown, f)
    return ok and v and true or false
end

local function Protected(f)
    if type(f) ~= "table" or type(f.IsProtected) ~= "function" then return false end
    local ok, v = pcall(f.IsProtected, f)
    return not ok or (v and true or false)
end

local function Main() return rawget(_G, "MastercraftFrame") end
local function Board() return rawget(_G, "MastercraftTradeBoard") end

local function Settings()
    local db = rawget(_G, "MastercraftDB")
    return type(db) == "table" and type(db.settings) == "table" and db.settings or nil
end

local function Compact()
    local s = Settings()
    return s ~= nil and s.compact == true
end

local function Slash(word)
    if InCombat() then return false end
    local list = rawget(_G, "SlashCmdList")
    local fn = type(list) == "table" and list.MASTERCRAFT
    if type(fn) ~= "function" then return false end
    return pcall(fn, word)
end

-- The menu rows: { id = page id, b = row button, page = its page's frame or nil }; rows of ALLOW only, unless `all`
-- (to know which page shows: a row added in a later Mastercraft is never clicked, but it is not taken for another).
local function Nav(all)
    local out, f = {}, Main()
    local nav = type(f) == "table" and rawget(f, "nav")
    for _, b in ipairs(type(nav) == "table" and nav or {}) do
        local tab = type(b) == "table" and rawget(b, "tab")
        local id = type(tab) == "table" and tab.id
        if type(id) == "string" and (all or ALLOW[id]) then
            out[#out + 1] = { id = id, b = b, page = type(tab.container) == "table" and tab.container or nil }
        end
    end
    return out
end

-- The page shown now: a menu row's page, or "suggestions" when the window is built and no row's page shows.
local function Current()
    local rows = Nav(true)
    if #rows == 0 then return nil end
    for _, r in ipairs(rows) do
        if Shown(r.page) then return r.id end
    end
    return SUGGEST
end

local function Row(id)
    for _, r in ipairs(Nav()) do
        if r.id == id then return r end
    end
end

-- Its own menu row's OnClick (a sound and the page): only a row of ALLOW, shown, not protected, never in a fight.
local function Click(id)
    local r = Row(id)
    if not r or not Shown(r.b) or Protected(r.b) or InCombat() then return false end
    local ok, fn = pcall(r.b.GetScript, r.b, "OnClick")
    if not ok or type(fn) ~= "function" then return false end
    return pcall(fn, r.b, "LeftButton")
end

local function Go(id)
    if id == SUGGEST then
        if Current() == SUGGEST then return true end     -- its toggle would close the window
        return Slash(SUGGEST)
    end
    return Click(id)
end

U.SelfTestRecipe("mastercraft", {
    on = function() return ns.On() end,
    open = function()
        local state = { shown = Shown(Main()), tab = Current(), board = Shown(Board()), compact = Compact() }
        if state.compact then return state, function() return true end end
        if not state.shown and not InCombat() then Slash("") end
        return state, function() return Shown(Main()) end
    end,
    frames = function()
        local out = {}
        for _, f in ipairs({ Main(), Board(), rawget(_G, "MastercraftRecipePanel"), rawget(_G, "MastercraftCompact") }) do
            if Shown(f) and not Protected(f) then out[#out + 1] = f end
        end
        return out
    end,
    pages = function(state)
        local out = {}
        if type(state) ~= "table" or state.compact or not Shown(Main()) then return out end
        if state.tab == nil then state.tab = Current() end   -- the window was not built: the page it opened on
        for _, r in ipairs(Nav()) do
            if Shown(r.b) then out[#out + 1] = r.id end      -- a page whose module is off has its row hidden
        end
        out[#out + 1] = SUGGEST
        local s = Settings()
        if not (s and s.tradeBoard == false) then out[#out + 1] = TRADE end
        return out
    end,
    page = function(id)
        if InCombat() then return nil end
        if id == TRADE then
            if not Shown(Board()) then Slash("trade") end
            return function() return Shown(Board()) end
        end
        if not Go(id) then return nil end
        return function() return Current() == id end
    end,
    unopened = function(state)
        local out = {}
        if type(state) == "table" and state.compact then
            out[#out + 1] = "main window (compact view on: /mc would turn it off)"
        end
        if not Shown(rawget(_G, "MastercraftRecipePanel")) then
            out[#out + 1] = "recipe panel (open a profession window first)"
        end
        local s = Settings()
        if s and s.tradeBoard == false then out[#out + 1] = "trade board (off in its settings)" end
        out[#out + 1] = "item tracker (its toggle saves whether it shows)"
        return out
    end,
    close = function(state)
        if type(state) ~= "table" or state.compact then return end
        if not state.board and Shown(Board()) then pcall(Board().Hide, Board()) end
        if Shown(Main()) and state.tab ~= nil and Current() ~= state.tab then Go(state.tab) end
        local f = Main()
        if not state.shown and Shown(f) then pcall(f.Hide, f) end
    end,
})
