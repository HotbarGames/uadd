-- Lua helpers for flow_gq_orders.py: the installed addon's own Orders.lua and a few of its Log.lua functions, run at
-- test time in the stand-in (GearQuestStandInReal, read by Stand2.lua). Reached from Python as HARNESS.gqo. No English
-- of GearQuest here: the professions are its own list (Orders.PRIMARY) by number; their words are made up and come
-- through UADD.UALL.Text (lesson 20).
local H = HARNESS
local O = {}
H.gqo = O

-- Profession 1 and 2 have a word, 3 has none, 4 is "not now" the first `slow` times.
O.words = { "Зорпівництво та ковальство", "Зорпівська шкіряна справа", nil, "Зорпобудування" }
O.slow, O.throws = 1, false
local function P() return GearQuest.Orders.PRIMARY end
function O.name(i) return P()[i] end

function O.noface() UADD.CyrFix = function() return false end end

function O.setup()
    local R = UADD and UADD.UALL
    if R then
        local own = R.Text
        R.Text = function(en, ...)
            for i = 1, 4 do
                if en == P()[i] then
                    if O.throws then error("no word") end
                    if i == 4 and O.slow > 0 then O.slow = O.slow - 1 return nil, true end
                    return O.words[i]
                end
            end
            return own(en, ...)
        end
    end
    local log, L = GearQuest.Log, GearQuest.L
    log.ReadProfessionRanks = function() return { [P()[1]] = 150 }, true end
    log.EntryRequiresInstance = function() return false end
    log.BossDungeonKey = function(_, e) return e.dungeon end
    GearQuest.GetSourceLabel = function() return L[GearQuestStandInFeed.source] end
end

-- Its page, `width` wide: two orders for profession 1, one for 2. English fits on one line, ours needs two.
function O.open(width)
    GearQuestForeverDB = GearQuestForeverDB or {}
    GearQuestForeverDB.craftingOrders = {
        { itemId = 1, profession = P()[1], who = "Zorpa", name = "Zorp Helm", skill = 5 },
        { itemId = 2, profession = P()[1], who = "Zorpa", name = "Gizmo Ring" },
        { itemId = 3, profession = P()[2], who = "Zorpa", name = "Gizmo Ring" },
    }
    local f = O.frame
    if not f then
        f = CreateFrame("Frame", "GearQuestOrdersHost", UIParent)
        f.logPage = CreateFrame("Frame", nil, f)
        O.frame = f
    end
    GearQuest.Orders:Ensure(f)
    GearQuest.Orders.page:SetWidth(width)
    GearQuest.Orders:ApplyPage(f, "orders")
end
function O.hide() GearQuest.Orders.page:Hide() end
function O.click(i)
    local b = GearQuest.Orders.page.profButtons[i]
    b:GetScript("OnClick")(b)
    return GearQuest.Orders.profession
end

local function Face(fs)
    if not UADD then return "own" end
    if UADD.CyrHolds(fs) then return "cyr" end
    return UADD.IsCyrFont((fs:GetFont())) and "half" or "own"
end
local function Y(f, point)
    for i = 1, f:GetNumPoints() do
        local p, _, _, x, y = f:GetPoint(i)
        if p == point then return x .. "," .. y end
    end
    return "none"
end

-- One line per button (number|text|face|label width|button width|x|y|gold|its profession is its own), then the places.
function O.read()
    local page, out = GearQuest.Orders.page, {}
    for i, b in ipairs(page.profButtons) do
        if b:IsShown() then
            local fs = b:GetFontString()
            local _, _, _, x, y = b:GetPoint(1)
            local r, g, blue = fs:GetTextColor()
            out[#out + 1] = table.concat({ i, fs:GetText() or "", Face(fs), fs:GetStringWidth(), b:GetWidth(), x, y,
                (r == 1 and blue == 0) and "gold" or (r == 1 and g == 1 and blue == 1) and "white" or "?",
                b.profession == P()[i] and "same" or "changed" }, "|")
        end
    end
    local c, s = page.columns, page.scroll
    return table.concat(out, "\n"), table.concat({ Y(c, "TOPLEFT"), Y(c, "TOPRIGHT"), Y(s, "TOPLEFT"),
        Y(s, "BOTTOMRIGHT") }, " ")
end

-- Its lines with a name in them, one a line: the skill a craft needs (professions 1 to 3), a source mark's tip
-- (professions 1 and 3, a dungeon), its price tip's rows, and whether its data kept the English after the tip.
function O.lines()
    local log, out = GearQuest.Log, {}
    for i = 1, 3 do out[#out + 1] = log:ProfessionSkillLine(P()[i], 150) end
    for _, i in ipairs({ 1, 3 }) do
        out[#out + 1] = log:SourceMarkLabel({ sourceType = "profession", profession = P()[i] })
    end
    out[#out + 1] = log:SourceMarkLabel({ sourceType = "boss_drop", dungeon = "Zorp Halls" })
    local lines = { { name = "Zorp Helm", count = 3 }, { name = "Gizmo Ring", count = 2 }, { name = "Zorp Helm" } }
    local own = rawget(GameTooltip, "AddDoubleLine")
    rawset(GameTooltip, "AddDoubleLine", function(_, left) out[#out + 1] = left end)
    O.priced = O.priced or CreateFrame("Button", nil, UIParent)
    O.priced.cost = { any = true, lines = lines }
    local ok, err = pcall(GearQuest.Orders.ShowPriceTip, GearQuest.Orders, O.priced, false)
    rawset(GameTooltip, "AddDoubleLine", own)
    GameTooltip:Hide()
    out[#out + 1] = ok and lines[1].name or tostring(err)
    return (table.concat(out, "\n"))
end

function O.boxes()
    local n = 0
    for _ in pairs(H.cyrBoxes(200) or {}) do n = n + 1 end
    return n
end
