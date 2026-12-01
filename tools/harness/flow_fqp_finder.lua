-- Lua helpers for flow_fqp_finder.py: Forever Quest Pins' own Quest Finder window (QuestFinder.lua, GPL-3.0), made
-- by its real code (ns.ShowQuestFinder). Its data is empty here, so the rows the step needs are put in the shape its
-- CreateRow and RenderRows give them: a Button in its scrollChild with .title (GameFontNormal) and .subtitle
-- (GameFontHighlightSmall), .entry set before the texts, the count line set after the rows, the tooltip filled
-- from the entry on each hover. Each row's texts are built as its code builds them (tags by TagText, colours by
-- ColorText, parts joined by two spaces).
local M = HARNESS.fqp
local CYR = "[\208-\211]"
local DOT = " |cff6b6b6b\194\183|r "
local function NS() return HARNESS.ns.UADD_ForeverQuestPins end
local function Panel() return rawget(_G, "ForeverQuestPinsQuestFinder") end

-- Made-up names (none is real): what the stubbed routes answer. "Slow Fen" answers "wait" while M.slow is set.
local MORE = { ["Fizzle Dell"] = "Шипуча Долина", ["Slow Fen"] = "Повільне Болото" }
M.slow = false
function M.fStub()
    M.known(true)
    for en, uk in pairs(MORE) do M.know(en, uk) end
    UADD.UALL.Zone = function(z)
        if z == "Slow Fen" and M.slow then return nil, true end
        return M.names[z]
    end
end

function M.fOpen() ForeverQuestPins.ShowQuestFinder() return Panel() ~= nil and Panel():IsShown() end
function M.fTab(i)
    local tab = rawget(_G, "ForeverQuestPinsQuestFinderTab" .. i)
    local click = tab and tab:GetScript("OnClick")
    if click then click(tab) end
end
function M.fTabText(i)
    local tab = rawget(_G, "ForeverQuestPinsQuestFinderTab" .. i)
    local fs = tab and (tab.Text or tab:GetFontString())
    return fs and fs:GetText(), fs and UADD.IsCyrFont((fs:GetFont())) or false
end
function M.fCount() local p = Panel() return p and p.count:GetText() end

local function Tags(...) return table.concat({ ... }, DOT) end
local function C(hex, t) return "|cff" .. hex .. t .. "|r" end
-- name -> { entry, title, subtitle } as its code would make them.
M.fSpec = {
    known = { { kind = "quest", questID = 9101, tooltip = "Chain #1 of 3 |cff9d9d9d(Fizzle Dell)|r\nLeads to Fizzle Dell." },
              "Quix Hunt",
              "[12] Blatter Vale |cff9d9d9d(2 locations)|r  |cff9d9d9dLeads to Fizzle Dell|r  "
                  .. Tags(C("d9bfff", "Class"), C("f2d872", "Breadcrumb")) },
    header = { { kind = "header" }, "Blatter Vale", "Level 10-20" },
    dungeon = { { kind = "header", dungeon = "Fizzle Dell" }, "Fizzle Dell",
                "Level 15  |cff6b6b6b\194\183|r  3 available  |cff6b6b6b\194\183|r  5 quests" },
    stranger = { { kind = "quest", questID = 9102 }, "Zorp Trail", "[14] Wobble Moor  |cff9d9d9dIn dungeon|r" },
    slow = { { kind = "quest", questID = 9103 }, "Zorp Trail", "[15] Slow Fen" },
    faction = { { kind = "quest", questID = 9104 }, "Quix Hunt",
                "[20] Blatter Vale  " .. Tags(C("f2d872", "Breadcrumb"), C("bfbfbf", "Horde")) },
    pvp = { { kind = "quest", questID = 9105 }, "Quix Hunt", "[20] Blatter Vale  " .. Tags(C("ff3f3f", "PvP")) },
}
M.fOrder = { "known", "header", "dungeon", "stranger", "slow", "faction", "pvp" }

local function OnEnter(self)                        -- its CreateRow's OnEnter
    local e = self.entry
    if type(e) ~= "table" or (e.kind == "header" and not e.dungeon) then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(e.title or "")
    if e.subtitle and e.subtitle ~= "" then GameTooltip:AddLine(e.subtitle) end
    if e.tooltip then GameTooltip:AddLine(e.tooltip) end
    GameTooltip:Show()
end

-- Its rows after the real ones (its pool grows the same way), filled as RenderRows fills them, then the count.
M.fRows = {}
function M.fFill()
    local p = Panel()
    local sc = p.scrollChild
    for i, name in ipairs(M.fOrder) do
        local row = M.fRows[i]
        if not row then
            row = CreateFrame("Button", nil, sc, "BackdropTemplate")
            row.title = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            row.subtitle = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row:SetScript("OnEnter", OnEnter)
            M.fRows[i] = row
        end
        local s = M.fSpec[name]
        local e = {}
        for k, v in pairs(s[1]) do e[k] = v end
        e.title, e.subtitle = s[2], s[3]
        row.entry = e
        row.title:SetText(s[2])
        row.subtitle:SetText(s[3])
        row:Show()
    end
    p.count:SetText(#M.fOrder .. " quests")
end

function M.fRow(name)
    for i, n in ipairs(M.fOrder) do
        if n == name then
            local r = M.fRows[i]
            return r.title:GetText(), r.subtitle:GetText()
        end
    end
end
-- One more row in the "known" shape, filled as RenderRows fills it, then the count: its (title, subtitle) right
-- after. With M.fExtraNow: the same row's texts later.
function M.fExtra()
    local p = Panel()
    local row = M.fExtraRow
    if not row then
        row = CreateFrame("Button", nil, p.scrollChild, "BackdropTemplate")
        row.title = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.subtitle = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row:SetScript("OnEnter", OnEnter)
        M.fExtraRow = row
    end
    local s = M.fSpec.known
    row.entry = { kind = "quest", questID = 9106, title = s[2], subtitle = s[3] }
    row.title:SetText(s[2])
    row.subtitle:SetText(s[3])
    row:Show()
    p.count:SetText((#M.fOrder + 1) .. " quests")
    return M.fExtraNow()
end
function M.fExtraNow() return M.fExtraRow.title:GetText(), M.fExtraRow.subtitle:GetText() end
function M.fCombat(on) HARNESS.combat = on and true or false end

-- Its texts set again as its refresh sets them (a hook must act, or after off do nothing).
function M.fRedo(name)
    for i, n in ipairs(M.fOrder) do
        if n == name then
            local r, s = M.fRows[i], M.fSpec[name]
            r.title:SetText(s[2])
            r.subtitle:SetText(s[3])
        end
    end
end

-- Hover one row: its tooltip lines, "\n"-joined.
function M.fTip(name)
    for i, n in ipairs(M.fOrder) do
        if n == name then
            local r = M.fRows[i]
            GameTooltip:Hide()
            r:GetScript("OnEnter")(r)
            local out = {}
            for j = 1, GameTooltip:NumLines() or 0 do
                local fs = rawget(_G, "GameTooltipTextLeft" .. j)
                out[#out + 1] = fs and fs:GetText() or ""
            end
            GameTooltip:Hide()
            return table.concat(out, "\n")
        end
    end
end

-- A row hovered and left so (its tooltip stays shown); its lines now, "\n"-joined.
function M.fHover(name)
    for i, n in ipairs(M.fOrder) do
        if n == name then local r = M.fRows[i] GameTooltip:Hide() r:GetScript("OnEnter")(r) end
    end
end
function M.fTipNow()
    local out = {}
    for j = 1, GameTooltip:IsShown() and GameTooltip:NumLines() or 0 do
        local fs = rawget(_G, "GameTooltipTextLeft" .. j)
        out[#out + 1] = fs and fs:GetText() or ""
    end
    return table.concat(out, "\n")
end

-- Every text of its window and how it is drawn: (texts, Cyrillic ones in a font with no Cyrillic, "|"-joined;
-- its dot drawn in our font, "|"-joined; how many Cyrillic, how many in our font).
function M.fFonts()
    local bad, dots, cyr, ours = {}, {}, 0, 0
    local n = 0
    local function Visit(f, depth)
        if type(f) ~= "table" or depth > 8 then return end
        for _, r in ipairs(UADD.Regions(f)) do
            if r.GetObjectType and r:GetObjectType() == "FontString" then
                local t = r:GetText()
                if t and t ~= "" then
                    n = n + 1
                    local inCyr = UADD.IsCyrFont((r:GetFont()))
                    if inCyr then ours = ours + 1 end
                    if t:find(CYR) then
                        cyr = cyr + 1
                        if not inCyr then bad[#bad + 1] = t end
                    end
                    if inCyr and t:find("\194\183", 1, true) then dots[#dots + 1] = t end
                end
            end
        end
        for _, c in ipairs(UADD.Children(f)) do Visit(c, depth + 1) end
    end
    Visit(Panel(), 0)
    return n, table.concat(bad, " | "), table.concat(dots, " | "), cyr, ours
end
-- One row's title and subtitle in our font? (two booleans)
function M.fRowFont(name)
    for i, n in ipairs(M.fOrder) do
        if n == name then
            local r = M.fRows[i]
            return UADD.IsCyrFont((r.title:GetFont())), UADD.IsCyrFont((r.subtitle:GetFont()))
        end
    end
end

-- Chaos (chaos_mods.py): more rows in its shape with odd entries and texts, then its count; tooltips hovered.
function M.fChaos()
    local p = Panel()
    local long = string.rep("Blatter Vale, ", 120) .. "Blatter Vale"
    local odd = {
        { nil, "Quix Hunt", "[12] Blatter Vale" },
        { 5, "Zorp Trail", "Leads to " .. long },
        { { kind = "quest", questID = "x" }, "Quix Hunt", string.rep("[1] ", 300) },
        { { kind = "header", dungeon = true }, string.rep("Fizzle Dell", 40), "Level 99999999999999999999" },
        { { kind = "quest", questID = 1 / 0 }, "", "|cff9d9d9d(3 locations)|r" },
        { { kind = {} }, "12345", "  |cff6b6b6b\194\183|r  |cff6b6b6b\194\183|r  " },
        { { kind = "quest", tooltip = "\n\n\n\n\n\n\n\n\n\nLeads to Blatter Vale." }, "Quix Hunt|r",
          "Chain #1 of 3 |cff9d9d9d(" .. long .. ")|r" },
        { { kind = "header" }, "Blatter Vale\nWobble Moor", "No breadcrumbs in Blatter Vale, Wobble Moor." },
    }
    for _, s in ipairs(odd) do
        local row = CreateFrame("Button", nil, p.scrollChild, "BackdropTemplate")
        row.title = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row.subtitle = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row:SetScript("OnEnter", OnEnter)
        row.entry = s[1]
        if type(s[1]) == "table" then s[1].title, s[1].subtitle = s[2], s[3] end
        row.title:SetText(s[2])
        row.subtitle:SetText(s[3])
        M.fRows[#M.fRows + 1] = row
    end
    p.count:SetText("7 quests")
    for _, r in ipairs(M.fRows) do pcall(r:GetScript("OnEnter"), r) GameTooltip:Hide() end
    for i = #M.fOrder + 1, #M.fRows do M.fRows[i].entry = nil M.fRows[i].title:SetText("Zorp Trail") end
end

-- A key its Quest Finder draws (ns.UK_FINDER): the halves check sends it through ns.Finder.Line (M.half "finder").
function M.isFinder(en) return NS().UK_FINDER[en] ~= nil end
