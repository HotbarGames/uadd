-- When HeaderFont.lua looks at a Questie options tab: after each show while the tab is built, after a search
-- in Questie's own window, and when the game's settings window opens or a category in it is picked. Split out
-- of HeaderFont.lua (it loads first); the look itself is its Apply, the build test its Building.

local _, ns = ...
local H = ns.HeaderFont

local TRIES, STEP = H.TRIES, H.STEP

-- Our font on the Ukrainian buttons of a canvas: HeaderButtons.lua (it loads first).
local function Buttons(canvas) return ns.HeaderButtons(canvas) end

local function Look(canvas, left)
    if not H.Active() then return end
    local ok, done = pcall(H.Apply, canvas)
    if ok and done then
        pcall(Buttons, canvas)
        if ns.ControlFont then UADD.SafeCall(ns.ControlFont.Canvas, canvas) end   -- 12.8's labels
    end
    -- A long tab can take more than TRIES steps to build: while it is still building and shown we
    -- keep looking without counting down (a failed build clears canvas.content, so this ends).
    local building = ok and done and H.Building(canvas) and canvas:IsShown()
    if building then
        C_Timer.After(STEP, function() Look(canvas, left) end)
    elseif ok and not done and left > 0 then
        C_Timer.After(STEP, function() Look(canvas, left - 1) end)
    end
end
H.Look = Look

-- The look at once, with no wait: a tab's controls just showed (HeaderBorn.lua, its scroll box's OnShow). In combat
-- too (ControlFont puts ours on a Ukrainian text at once; give-backs wait). Later looks skip what this one did.
function H.LookNow(canvas)
    if not H.Active() then return end
    pcall(H.Apply, canvas)
    pcall(Buttons, canvas)
    if ns.ControlFont then UADD.SafeCall(ns.ControlFont.Canvas, canvas) end
end

-- Questie 12.13's search (SetSearchText) builds each shown popup tab again while the old content stays
-- shown, then swaps the new content and controls in (QuestieOptionsEngine.lua:532-574): no OnShow, and
-- canvas.UpdateScrollLayout stays set. So we look at such a tab every step until its new content is in,
-- and a few steps more for the controls it gets later (a failed build: TRIES steps at most).
-- Questie 12.16's search builds nothing: it shows and hides the built controls and calls
-- canvas.UpdateLayout on each visible tab (QuestieOptionsEngine.lua:475-510). Nothing new to wait
-- for, so one look now (a search runs on every key typed: no loop per key).
local function Rebuilt(canvas, old, left, after)
    if not H.Active() or not canvas:IsShown() then return end
    local swapped = rawget(canvas, "content") ~= old
    pcall(H.Apply, canvas)
    pcall(Buttons, canvas)
    if ns.ControlFont then UADD.SafeCall(ns.ControlFont.Canvas, canvas) end
    if swapped then after = after - 1 else left = left - 1 end
    if left > 0 and after > 0 then C_Timer.After(STEP, function() Rebuilt(canvas, old, left, after) end) end
end

function H.Searched()
    if not H.Active() then return end
    for key in pairs((H.Engine() or {}).tabs or {}) do
        local canvas = rawget(_G, "QuestieOptionsTab_Popup_" .. tostring(key))
        if type(canvas) == "table" and canvas.IsShown and canvas:IsShown() then
            local once = rawget(canvas, "UpdateLayout") ~= nil      -- 12.16: nothing is built again
            Rebuilt(canvas, rawget(canvas, "content"), once and 1 or TRIES, 5)
        end
    end
end

-- Questie may make a settings canvas after its OnReady, when we scanned. So we scan again each
-- time the game's settings window opens or a category in it is picked: a few name lookups, no
-- ticker. A canvas shown by that pick gets its look right there.
local panelHooked = false
function H.HookPanel()
    local panel = rawget(_G, "SettingsPanel")
    if panelHooked or type(panel) ~= "table" or not panel.HookScript then return end
    panelHooked = true
    local function Rescan() if H.Active() then UADD.SafeCall(H.Scan, true) end end
    panel:HookScript("OnShow", Rescan)
    if type(panel.SelectCategory) == "function" then hooksecurefunc(panel, "SelectCategory", Rescan) end
end
