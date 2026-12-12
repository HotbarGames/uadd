-- UADD - Forever UwU: its page in the game's options, a nameless canvas it registers at its own load (before UADD
-- loads). Found by its one button's text hash, by a walk of all frames when the game's options window opens (a click,
-- not a busy path; lesson 48). Once found it is a root of the walker (Screen.lua Roots).
--   * A walk goes SLICE frames a frame (lesson 84), never in combat (it goes on after it, lesson 36).
--   * At most MAXWALKS walks that find nothing: the page is made at its load, so a walk that misses it misses it again.
-- Any error is reported and counted (U.Fault); the page then keeps its English.

local _, ns = ...
local U = UADD

local C = {}
ns.Canvas = C

local KEY = "uwu"
local SLICE, MAXWALKS = 500, 3

local canvas
local walks, walking = 0, false

local function Fault(err)
    pcall(U.ReportError, tostring(err))
    pcall(U.Fault, KEY, tostring(err))
end

local function IsCanvas(f)
    if type(f) ~= "table" or (f.IsForbidden and f:IsForbidden()) or not f.GetName or f:GetName() then return false end
    if not f.GetNumChildren or f:GetNumChildren() ~= 1 then return false end
    local b = U.Children(f)[1]
    if not (b and b.GetObjectType and b:GetObjectType() == "Button" and b.GetText) then return false end
    local t = U.Plain(b:GetText())
    return type(t) == "string" and "Code." .. U.Hash(t) == ns.Screen.STUB   -- its button's text hash (Screen.lua)
end

local Step
local function Again(f)
    local ok, err = pcall(Step, f)
    if not ok then walking = false Fault(err) end
end
Step = function(f)
    if canvas or not ns.On() then walking = false return end
    if U.AfterCombat(function() Again(f) end) then return end
    local n = 0
    while f and n < SLICE do
        local ok, yes = pcall(IsCanvas, f)
        if ok and yes then
            canvas, walking = f, false
            ns.Screen.Later()
            return
        end
        n = n + 1
        f = EnumerateFrames(f)
    end
    if not f then walking = false return end
    if C_Timer and C_Timer.After then C_Timer.After(0, function() Again(f) end) else Again(f) end
end

function C.Find()
    if canvas or walking or walks >= MAXWALKS or not ns.On() or type(EnumerateFrames) ~= "function" then return end
    walks, walking = walks + 1, true
    Step(EnumerateFrames())
end
function C.OnOptions()
    local ok, err = pcall(C.Find)
    if not ok then walking = false Fault(err) end
end
function C.Get() return canvas end
C.Is = IsCanvas
