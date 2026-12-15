-- Lua helpers for flow_fqp_finder.py, after flow_fqp_finder.lua (its rows, M.fOrder, M.fRows): what its Quest
-- Finder window shows. Its rows and their Pin buttons hovered (their tooltip lines), and every text of the window
-- with the font it is drawn in.
local M = HARNESS.fqp
local CYR = "[\208-\211]"
local function Panel() return rawget(_G, "ForeverQuestPinsQuestFinder") end

-- Hover one row's Pin button (enabled, or not with M.pinOff): its tooltip lines, "\n"-joined.
function M.fPinTip(name, off)
    for i, n in ipairs(M.fOrder) do
        if n == name then
            local pin = M.fRows[i].pin
            M.pinOff = off or nil
            GameTooltip:Hide()
            pin:GetScript("OnEnter")(pin)
            M.pinOff = nil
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
            return UADD.IsCyrFont((r.title:GetFont())), UADD.IsCyrFont((r.meta:GetFont()))
        end
    end
end
