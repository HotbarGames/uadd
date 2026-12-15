-- Lua helpers for flow_fqp_finder.py: Forever Quest Pins' own Quest Finder window (QuestFinder.lua, GPL-3.0), made
-- by its real code (ns.ShowQuestFinder). Its data is empty here, so the rows the step needs are put in the shape its
-- CreateRow and RenderRows give them (1.5.3): a Button in its scrollChild with .title (GameFontNormal), .meta
-- (GameFontHighlightSmall) and a Pin button, .entry set before the texts, the title's font object set again after
-- them, the count line set after the rows, the tooltip filled from the entry on each hover. Each row's texts are built as its code builds them (tags by TagText, colours by
-- ColorText, parts joined by two spaces).
local M = HARNESS.fqp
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
-- Its MetaLine (QuestFinder.lua 579, 1.5.3): a row's pieces joined by two spaces, its grey dot, two spaces.
local function Meta(...) return table.concat({ ... }, "  |cff6b6b6b\194\183|r  ") end
local AV = C("ffd100", "Available")                 -- its ColorText of a status (QuestFinder.lua 402)
local GREY = "9d9d9d"
-- name -> { entry, title, subtitle } as its code (1.5.3) makes them: a breadcrumb group row (QuestFinder.lua
-- 1185-1201: level, status, start zones, "(N locations)", tags, "Leads to"), quest rows (1590-1610: level, status,
-- zone, faction, pre-quests, in dungeon), a chain step (1545-1557), headers (DungeonCountSubtitle 1675), an empty
-- list's header and action (EmptyEntries 1876-1963) and the all-zones cap (LimitAllZoneEntries 1970).
M.fSpec = {
    known = { { kind = "quest", questID = 9101, tooltip = "Chain #1 of 3 |cff9d9d9d(Fizzle Dell)|r\nLeads to Fizzle Dell." },
              "Quix Hunt",
              Meta("[12]", AV, C(GREY, "Blatter Vale"), C(GREY, "(2 locations)"),
                   Tags(C("d9bfff", "Class"), C("f2d872", "Breadcrumb"), C(GREY, "+2")), C(GREY, "Leads to Fizzle Dell")) },
    header = { { kind = "header" }, "Blatter Vale", "Level 10-20" },
    dungeon = { { kind = "header", dungeon = "Fizzle Dell" }, "Fizzle Dell",
                "Level 15  |cff6b6b6b\194\183|r  3 available  |cff6b6b6b\194\183|r  5 quests" },
    step = { { kind = "quest", questID = 9107 }, "Quix Hunt",
             Meta("Step 1 of 3", AV, "[12]", C(GREY, "Blatter Vale")) },
    final = { { kind = "quest", questID = 9108 }, "Quix Hunt",
              Meta("[16]", AV, C(GREY, "Blatter Vale"), C(GREY, "1 pre-quest")) },
    empty = { { kind = "header", empty = true }, 'No matches for "quix".',
              "Clear the search to see the current list again." },
    stranger = { { kind = "quest", questID = 9102 }, "Zorp Trail", Meta("[14]", AV, C(GREY, "Wobble Moor"), C(GREY, "In dungeon")) },
    slow = { { kind = "quest", questID = 9103 }, "Zorp Trail", Meta("[15]", AV, C(GREY, "Slow Fen")) },
    faction = { { kind = "quest", questID = 9104 }, "Quix Hunt", Meta("[20]", AV, C(GREY, "Blatter Vale"), C(GREY, "Horde")) },
    pvp = { { kind = "quest", questID = 9105 }, "Quix Hunt",
            Meta("[20]", AV, C(GREY, "Blatter Vale"), Tags(C("f2d872", "Breadcrumb"), C("ff3f3f", "PvP"))) },
    action = { { kind = "action" }, "Clear search", "" },
    notice = { { kind = "notice" }, "Showing first 800 of 1200 quests. Choose a zone or narrow the search.", "" },
}
M.fOrder = { "known", "header", "dungeon", "step", "final", "empty", "stranger", "slow", "faction", "pvp", "action",
             "notice" }

-- Its CreateRow (QuestFinder.lua 885-962): .title, .meta (its subtitle), a Pin button whose OnEnter writes "Pin".
local function NewRow(parent)
    local row = CreateFrame("Button", nil, parent, "BackdropTemplate")
    row.title = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.meta = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.pin = CreateFrame("Button", nil, row, "BackdropTemplate")
    row.pin:SetScript("OnEnter", function(self)
        local entry = self:GetParent().entry
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if M.pinOff then
            GameTooltip:SetText(entry.title or "Pin", 1, 0.82, 0)
            if entry.tooltip then GameTooltip:AddLine(entry.tooltip, 1, 1, 1, true) end
        else
            GameTooltip:SetText("Pin", 1, 0.82, 0)
            GameTooltip:AddLine("Click to set a Blizzard map pin.", 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    return row
end
-- Its SetRowText (QuestFinder.lua 741-790): title, then meta, then the title's font object again.
local function SetRow(row, title, meta)
    row.title:SetText(title)
    row.meta:SetText(meta)
    row.title:SetFontObject("GameFontNormal")
end

local function OnEnter(self)                        -- its CreateRow's OnEnter (QuestFinder.lua 975-1005)
    local e = self.entry
    if type(e) ~= "table" or e.kind == "action" or (e.kind == "header" and not e.dungeon) then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(e.title or "")
    if e.subtitle and e.subtitle ~= "" then GameTooltip:AddLine(e.subtitle) end
    if e.tooltip then GameTooltip:AddLine(e.tooltip) end
    if e.kind == "header" and e.dungeon then
        GameTooltip:AddLine(e.expanded and "Click to collapse this dungeon." or "Click to expand this dungeon.")
    end
    GameTooltip:Show()
end

local function Row(parent)
    local row = NewRow(parent)
    row:SetScript("OnEnter", OnEnter)
    return row
end

-- Its rows after the real ones (its pool grows the same way), filled as RenderRows fills them, then the count.
M.fRows = {}
function M.fFill()
    local p = Panel()
    local sc = p.scrollChild
    for i, name in ipairs(M.fOrder) do
        local row = M.fRows[i]
        if not row then
            row = Row(sc)
            M.fRows[i] = row
        end
        local s = M.fSpec[name]
        local e = {}
        for k, v in pairs(s[1]) do e[k] = v end
        e.title, e.subtitle = s[2], s[3]
        row.entry = e
        SetRow(row, s[2], s[3])
        row:Show()
    end
    p.count:SetText(#M.fOrder .. " quests")
end

function M.fRow(name)
    for i, n in ipairs(M.fOrder) do
        if n == name then
            local r = M.fRows[i]
            return r.title:GetText(), r.meta:GetText()
        end
    end
end
-- One more row in the "known" shape, filled as RenderRows fills it, then the count: its (title, subtitle) right
-- after. With M.fExtraNow: the same row's texts later.
function M.fExtra()
    local p = Panel()
    local row = M.fExtraRow
    if not row then
        row = Row(p.scrollChild)
        M.fExtraRow = row
    end
    local s = M.fSpec.known
    row.entry = { kind = "quest", questID = 9106, title = s[2], subtitle = s[3] }
    SetRow(row, s[2], s[3])
    row:Show()
    p.count:SetText((#M.fOrder + 1) .. " quests")
    return M.fExtraNow()
end
function M.fExtraNow() return M.fExtraRow.title:GetText(), M.fExtraRow.meta:GetText() end
-- A brand-new row drawn once: the most times one text's own font was saved (U.SaveFont). Over 1: our font went on
-- twice, its own SetFontObject hook fixing again inside our fix (a stray record; review of 1.5.3).
function M.fSaves()
    local p, n, most = Panel(), {}, 0
    local real = UADD.SaveFont
    UADD.SaveFont = function(fs, ...)
        n[fs] = (n[fs] or 0) + 1
        if n[fs] > most then most = n[fs] end
        return real(fs, ...)
    end
    local ok, err = pcall(function()
        local row, s = Row(p.scrollChild), M.fSpec.known
        row.entry = { kind = "quest", questID = 9106, title = s[2], subtitle = s[3] }
        SetRow(row, s[2], s[3])
        row:Show()
        p.count:SetText((#M.fOrder) .. " quests")
        row:Hide()
    end)
    UADD.SaveFont = real
    if not ok then error(err, 0) end
    return most
end
function M.fCombat(on) HARNESS.combat = on and true or false end

-- Its texts set again as its refresh sets them (a hook must act, or after off do nothing).
function M.fRedo(name)
    for i, n in ipairs(M.fOrder) do
        if n == name then
            local r, s = M.fRows[i], M.fSpec[name]
            SetRow(r, s[2], s[3])
        end
    end
end

-- Its count line shown? (UpdateCount, QuestFinder.lua 1863: hidden on the Available tab with a zone.)
function M.fCountShown() local p = Panel() return p and p.count:IsShown() and true or false end

-- Its rows hovered and its window's fonts read: flow_fqp_finder_look.lua.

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
        { { kind = "header", empty = true }, 'No matches for "' .. long .. '".', "No matches for \"a\" \"b\"." },
        { { kind = "header", empty = true }, 'No matches for "|cffff0000x|r".', "No matches for \"\n\"." },
        { { kind = "quest" }, "Step 99999999999999999999 of -1", "[1]  |cff9d9d9d+|r  |cff9d9d9d(0 locations)|r" },
    }
    for _, s in ipairs(odd) do
        local row = Row(p.scrollChild)
        row.entry = s[1]
        if type(s[1]) == "table" then s[1].title, s[1].subtitle = s[2], s[3] end
        SetRow(row, s[2], s[3])
        M.fRows[#M.fRows + 1] = row
    end
    M.fTab(1)              -- its own refresh sets its count (as its events do later, since 1.5.2), then our scan
    for _, r in ipairs(M.fRows) do
        pcall(r:GetScript("OnEnter"), r) GameTooltip:Hide()
        pcall(r.pin:GetScript("OnEnter"), r.pin) GameTooltip:Hide()
    end
    for i = #M.fOrder + 1, #M.fRows do M.fRows[i].entry = nil M.fRows[i].title:SetText("Zorp Trail") end
end

-- A key its Quest Finder draws (ns.UK_FINDER): the halves check sends it through ns.Finder.Line (M.half "finder").
function M.isFinder(en) return NS().UK_FINDER[en] ~= nil end
-- Its template's slot kinds in FinderWords.lua (v, r, z, q, p), or nil.
function M.finderKinds(en) return NS().FinderWords.Kinds(en) end
