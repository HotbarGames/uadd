-- The tab name of a Questie options tab gets our font in the same SetText that puts it there, before it is drawn.
--
-- Questie 12.16 builds a tab over several frames (a coroutine). The tab name comes first: a FontString in
-- Game13Font on canvas.content, the frame made just before it (QuestieOptionsEngine.lua:181-196, 281-285), and
-- it is shown at once. HeaderFont.lua's look after each show comes 0.1 s later, so for a few frames the name
-- showed in Game13Font: «Загальн□ налаштування» (boxes). So, as OpenMap's Born.lua: each new FontString on a tab's
-- content frame has its SetText hooked at birth, and that hook puts our font on the tab name at once.
-- Every CreateFontString of the game passes here (core U.OnNewFontString, under U.SafeCall, lesson 35): with the
-- module off, or on a frame met before, it leaves at a table look-up; the game's busy frames by their name only
-- (U.GameMade); any other frame once, by its parent's content field and name. No walk: only that frame's regions.

local _, ns = ...
local U = UADD
local B = {}
ns.HeaderBorn = B

local PREFIX = "QuestieOptionsTab_"           -- QuestieOptionsEngine.lua:165,"QuestieOptionsTab_<mode>_<key>"
local canvasOf = setmetatable({}, { __mode = "k" })   -- frame -> its canvas when it is a tab's content, else false
local hookedText = setmetatable({}, { __mode = "k" }) -- FontString -> true once its SetText is hooked
local isOn, onText                            -- set by B.Install: is the module on; fn(canvas) on a SetText

local function CanvasOf(f)
    local canvas = f:GetParent()
    if type(canvas) ~= "table" or rawget(canvas, "content") ~= f then return false end
    local name = U.Plain(canvas:GetName())
    if not name or name:sub(1, #PREFIX) ~= PREFIX or rawget(_G, name) ~= canvas then return false end
    return canvas
end

local function OnNewText(f)
    if not (isOn and isOn()) or type(f) ~= "table" then return end
    local canvas = canvasOf[f]
    if canvas == nil then
        canvas = false
        if not U.GameMade(f) then
            local ok, c = pcall(CanvasOf, f)
            canvas = ok and c or false
        end
        canvasOf[f] = canvas
    end
    if not canvas then return end
    for _, r in ipairs(U.Regions(f)) do
        if not hookedText[r] and r:GetObjectType() == "FontString" then
            hookedText[r] = true
            hooksecurefunc(r, "SetText", function() U.SafeCall(onText, canvas) end)
        end
    end
end
B.OnNewText = OnNewText   -- for the checks

local hooked = false
-- on: true while the module is on. fn(canvas): our font on that canvas's tab name (HeaderFont.lua's Apply).
function B.Install(on, fn)
    isOn, onText = on, fn
    if not hooked then hooked = U.OnNewFontString(OnNewText) end
end
