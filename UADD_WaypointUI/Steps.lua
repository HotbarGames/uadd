-- UADD_WaypointUI: PathLab's route steps on the Navigator (WUINavigationOverlayFrame.ContentFrameLabel, since
-- Waypoint UI 1.7.7). Its step line shows the step's name; PathLab's are Waypoint UI's own texts (its locale keys
-- PATHLAB_BOARD_TRANSPORT, PATHLAB_TAKE_THE_PORTAL, PATHLAB_FLY_TO, PATHLAB_RIDE_TO, PATHLAB_TAKE_THE_TRAM_TO, set
-- in Code/Navigation/Pathlab.lua). Other route addons (Mapzeroth, FarstriderLib) put their own English in the
-- same line, and the title line above it is the destination's name (lesson 13): both are never looked up.
-- So this look knows only those five texts (by the hash of their English, data/text01.lua), never the rest of
-- our words: a step another addon named like one of our settings stays as it is. The slot of the three
-- templates is a flight node's or a stop's game name (tools/wp_rules.py SORTS "n"): ClassicUA / UALL Forever's,
-- else the whole step stays English (lesson 9).
local _, ns = ...
local U = UADD

local STEPS = { ["0cd06a3a"] = true, ["d231a83d"] = true, ["2d45910b"] = true, ["43a16f44"] = true,
    ["72ad289a"] = true }

local function Id(key) return type(key) == "string" and key:match(":(%x+)$") or nil end

-- PathLab's rows of ns.WP only (exact by key, templates by id).
local sub = { exact = {}, templates = {} }
local WP = ns.WP or { exact = {}, templates = {} }
for key, uk in pairs(WP.exact or {}) do
    if STEPS[Id(key)] then sub.exact[key] = uk end
end
for _, t in ipairs(WP.templates or {}) do
    if type(t) == "table" and STEPS[Id(t.id)] then sub.templates[#sub.templates + 1] = t end
end
local W = U.NewWords(sub)
ns.StepWords = W

-- The step line: our Ukrainian, or nil; nil, true: a name ClassicUA / UALL Forever does not know yet.
function ns.Step(en)
    en = U.Plain(en)
    if not en or en == "" or #en > 200 or not U.HasLatin(en) then return nil end
    local ok, uk = pcall(W.Translate, en)
    if not ok then return nil end
    if type(uk) ~= "string" or uk == en then
        return nil, (W.Waited and W.Waited()) and true or nil
    end
    return uk
end
