-- /uadd selftest and /uadd audit (UADD/SelfTest.lua): how UADD opens Last Target's window by itself, and puts it back.
-- Pages: its two tabs and its guide. Only its own toggle (/lasttarget show) and its own tab buttons, never in a fight
-- (the core sees to that). Its guide follows a saved mark (LastTargetDB.learned) when the window is drawn again: the
-- mark is switched for the one page and put back. The tab it saves goes back by a click on the old one.
local _, ns = ...
local U = UADD
if type(U.SelfTestRecipe) ~= "function" then return end

local function Call(o, method, ...)
    local fn = type(o) == "table" and o[method]
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, o, ...)
    if ok then return v end
    return nil
end

local function Window() return rawget(_G, "LastTargetWindow") end
local function Shown() return Call(Window(), "IsShown") and true or false end
local function Saved()
    local saved = rawget(_G, "LastTargetDB")
    return type(saved) == "table" and saved or {}
end

local function Toggle()
    local fn = SlashCmdList and SlashCmdList.LASTTARGET
    if type(fn) == "function" then pcall(fn, "show") end
end

-- Its two tabs, in the order they were made: a button with a label and a line under it (Widgets.lua LT.Tab).
local function Tabs()
    local out, window = {}, Window()
    for _, child in ipairs(window and U.Children(window) or {}) do
        if type(child) == "table" and rawget(child, "label") and rawget(child, "line") then out[#out + 1] = child end
    end
    return out
end

local TAB = { saved = 1, seen = 2 }
local function Click(name) Call(Tabs()[TAB[name]], "Click") end

local function Restore(was)
    if Saved().learned ~= was.learned then Saved().learned = was.learned end
    if Shown() then Click(was.tab == "seen" and "seen" or "saved") end
    Saved().tab = was.tab
    if Shown() ~= (was.shown == true) then Toggle() end
    Saved().opened = was.opened                      -- opening its window marks it as found by the player
end

U.SelfTestRecipe("ltg", {
    on = function() return ns.On() end,
    open = function()
        local was = { shown = Shown(), tab = Saved().tab, learned = Saved().learned, opened = Saved().opened }
        if not was.shown then Toggle() end
        return was, Shown
    end,
    frames = function() return { Window() } end,
    pages = function() return { "saved", "seen", "guide" } end,
    page = function(id, was)
        if id == "guide" then
            Saved().learned = nil
            Click("saved")                       -- draws the window again, now with the guide beside it
        else
            Saved().learned = was.learned
            Click(id)
        end
        return Shown
    end,
    unopened = function()
        return {
            "Options > AddOns > Last Target: three lines, their tooltips and the language list",
            "minimap icon: its tooltip; the bubble beside it (only until the window was opened once)",
            "chat replies while the window is closed",
        }
    end,
    close = function(was) if type(was) == "table" then Restore(was) end end,
    saved = function(was) return { shown = was.shown, tab = was.tab, learned = was.learned, opened = was.opened } end,
    recover = function(was)
        if type(was) == "table" then Restore({ tab = was.tab, learned = was.learned, opened = was.opened }) end
    end,
})
