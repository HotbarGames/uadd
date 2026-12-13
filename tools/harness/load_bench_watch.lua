-- The passive watch (UADD/Watch.lua) and the name net (NameNet.lua) over a made-up module's window and a popup it
-- opened (a lent root), for load_bench.py's "watch" scenario: "/uadd missed on", 10 s of frames (five net passes:
-- each text judged once, on its 2nd look), off again. 150 texts: two of three Ukrainian, one of three English the
-- module's test knows. Every text here is made up. Needs flow_att.lua's StaticPopup1..4 (a HELPERS file).
local H = HARNESS
local LB = H.loadbench
local made = false

local function Setup()
    if made then return end
    made = true
    local root = CreateFrame("Frame", "LBWatchRoot", UIParent)
    for i = 1, 150 do
        local fs = root:CreateFontString("LBWatchText" .. i, "ARTWORK", "GameFontNormal")
        fs:SetText(i % 3 == 0 and ("Made-up row " .. i) or ("Рядок " .. i))
        fs:Show()
    end
    root:Show()
    UADD.MissedModule("lbwatch", { addon = "LBWatch", roots = { "LBWatchRoot" },
        test = function(t) return t:find("^Made%-up row") ~= nil end })
    if UADD.Popups and UADD.Popups.Register then UADD.Popups.Register("lbwatch", { names = { LBWATCH_ASK = true } }) end
    StaticPopupDialogs.LBWATCH_ASK = { text = "Made-up row 0?", button1 = "Так", button2 = "Ні" }
    if StaticPopup_Show then StaticPopup_Show("LBWATCH_ASK") end
end

-- The net's 2 ms budget is read on the real clock, inside a frame's texts too (lesson 91): in this slow emulator a step
-- would read only a few texts, so the count would follow the PC's speed. Here a step reads its whole pass, as a fast
-- client would; tools/test_namenet_slice.py checks the slicing itself.
function LB.watch()
    Setup()
    local N = UADD.NameNet
    local budget = N and N.BUDGET_MS
    if N then N.BUDGET_MS = 1e9 end
    SlashCmdList.UADD("missed on")
    H.pump(600, function() return false end, 1 / 60)
    SlashCmdList.UADD("missed off")
    if N then N.BUDGET_MS = budget end
end

-- What the watch did: texts looked at, judged, noted; the popup's text read by the net (its lent root).
function LB.watchStats()
    local s = UADD.Watch and UADD.Watch.stats or {}
    local w = UADD_DB.health and UADD_DB.health.watch
    local popup = false
    if w and w.list then for _, e in pairs(w.list) do if e.mod == "lbwatch" and e.path:find("StaticPopup") then popup = true end end end
    return s.looks or 0, s.judged or 0, s.notes or 0, popup
end
