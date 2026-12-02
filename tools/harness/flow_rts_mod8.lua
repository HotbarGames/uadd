-- H2, part 8: step 20 (2026-12-03, the owner's shots: the Stats screen's Life page all English). Run after
-- flow_rts_mod7.lua.
-- 20: a made-up Life pane (a pane with its title, a body under it, left and right texts on the body, as the addon
--     builds it): a profession with its gain and a standing with the gain mark are ours (UADD_RoadToSixty/Life.lua);
--     an unknown profession, a coloured name on the left, the same word outside the body or on a pane with no title
--     stay English (lesson 13: by place, never by words); the plural-s lines are ours (Life.lua's L.Plural through
--     Words.lua); held and off: English; on again: ours. Mutants "lifeplace", "lifehook" (flow_rts_mod8.py).
-- Made-up texts only, but the title, a profession, a standing and three short plural lines (their shapes are the
-- hash keys).
local H = HARNESS
local R = H.rtsmod
local M = H.rts
local Res = R._.Res
local ns = H.ns.UADD_RoadToSixty

local function Look() ns.Screen.Later() M.wait(0.3) ns.Screen.Sync() M.wait(0.1) end

local function Pane(root, titled)
    local box = CreateFrame("Frame", nil, root)
    if titled then
        local title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetText("Life")
    end
    local body = CreateFrame("Frame", nil, box)
    local function Line(t, j)
        local fs = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetJustifyH(j)
        fs:SetText(t)
        return fs
    end
    return box, body, Line
end

R[20] = function()
    local out = {}
    local root = rawget(_G, "RoadToSixtyJourneyFrame")
    if type(root) ~= "table" then return Res(out, "the map window is there", false, "no RoadToSixtyJourneyFrame") end
    local GAIN, MARK, GREEN = " |cff40e060+5|r", "|cff40e060+|r ", "|cff00ff00"
    local box, _, Line = Pane(root, true)
    local prof = Line("Alchemy" .. GAIN, "LEFT")
    local rep = Line(MARK .. GREEN .. "Friendly|r", "RIGHT")
    local odd = Line("Wobblecraft", "LEFT")
    local name = Line(GREEN .. "Friendly|r", "LEFT")
    local groups = Line("|cff9999993 groups|r", "RIGHT")
    local one = Line("1 player killed", "LEFT")
    local many = Line("21 players killed", "LEFT")
    local outside = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    outside:SetJustifyH("LEFT")
    outside:SetText("Alchemy")
    local _, _, Line2 = Pane(root, false)
    local untitled = Line2("Alchemy", "LEFT")
    local tile = root:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tile:SetText("4 battlegrounds")
    local honor = Line("|cff9999991,234 honor|r", "RIGHT")
    Look()
    local function All()
        return table.concat({ prof:GetText(), rep:GetText(), groups:GetText(), one:GetText(), many:GetText(),
            tile:GetText(), honor:GetText() }, " | ")
    end
    local want = table.concat({ "Алхімія" .. GAIN, MARK .. GREEN .. "Дружній|r", "|cff9999993 групи|r",
        "Гравців убито: 1", "Гравців убито: 21", "4 поля бою", "|cff9999991,234 честі|r" }, " | ")
    local en = table.concat({ "Alchemy" .. GAIN, MARK .. GREEN .. "Friendly|r", "|cff9999993 groups|r",
        "1 player killed", "21 players killed", "4 battlegrounds", "|cff9999991,234 honor|r" }, " | ")
    local on = All()
    Res(out, "Life page: a profession, a standing, the plural-s lines are ours", on == want, on)
    local stay = table.concat({ odd:GetText(), name:GetText(), outside:GetText(), untitled:GetText() }, " | ")
    Res(out, "Life page: an unknown profession, a name on the left, the word off the body or its pane: English",
        stay == "Wobblecraft | " .. GREEN .. "Friendly|r | Alchemy | Alchemy", stay)
    M.key(true) M.wait(0.1)
    local held = All()
    M.key(false) M.wait(0.1)
    local rel = All()
    SlashCmdList.UADD("rts off") M.wait(0.3)
    local off = All()
    SlashCmdList.UADD("rts on") M.wait(0.3) Look()
    local again = All()
    Res(out, "Life page held and off: English; released and on again: ours",
        held == en and rel == want and off == en and again == want,
        table.concat({ held, rel, off, again }, " || "))
    for _, f in ipairs({ prof, rep, odd, name, groups, one, many, outside, untitled, tile, honor }) do f:Hide() end
    return out
end
