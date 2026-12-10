-- Lua side of tools/harness/load_bench.py's "walk" scenario (run after load_bench.lua): a module's window of n
-- frames (40 shown panels of rows, each frame with a text; every 4th row's text is a word of ours), walked by the
-- core walker (UADD/Walk.lua, WalkJob.lua) from its root on the next frame, as its OnShow asks. All English here
-- is made up (no addon's text).
local LB = HARNESS.loadbench
local find = string.find
local function Cyr(t) return type(t) == "string" and find(t, "[\208-\210]") ~= nil end

local WALK_WORDS = { ["Wobble gizmo"] = "\208\147\209\150\208\183\208\188\208\190" }   -- made up ("Гізмо")
function LB.walkSetup(n)
    local root = CreateFrame("Frame", "BenchWalkRoot", UIParent)
    local panels, rows = 40, math.floor((n - 41) / 40)
    LB.walkTexts = {}
    for p = 1, panels do
        local panel = CreateFrame("Frame", nil, root)
        for r = 1, rows do
            local row = CreateFrame("Button", nil, panel)
            local fs = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            fs:SetText(r % 4 == 0 and "Wobble gizmo" or ("Quix row " .. p .. "." .. r))
            if r % 4 == 0 then LB.walkTexts[#LB.walkTexts + 1] = fs end
        end
    end
    LB.walkOn = true
    LB.walker = UADD.Walk({ key = "benchwalk", title = "Bench walk", On = function() return LB.walkOn end,
        roots = { "BenchWalkRoot" }, Lookup = function(en) return WALK_WORDS[en] end, font = true })
    LB.walker.Later()
    return panels * (rows + 1) + 1
end
-- How many of the window's words of ours show Ukrainian now.
function LB.walkDone()
    local n = 0
    for _, fs in ipairs(LB.walkTexts) do if Cyr(fs:GetText()) then n = n + 1 end end
    return n, #LB.walkTexts
end
