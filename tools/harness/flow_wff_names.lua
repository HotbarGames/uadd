-- The "names" check of flow_wff.py (Names.lua, Screen.lua; lesson 13): a player named like a row of ours keeps the name
-- as typed in each name position, taken by its place, never by its words. The name (a rank row), the loserboard
-- template and a champion placeholder are the addon's real rows, read by Python from the installed addon at run time
-- and passed in (never written here); the rest is made up. M.names(name, board, place, ...) returns a list of {name, ok,
-- detail}; ...: real print templates that end in a free name slot, filled by core U.Shapes (UADD/Shapes.lua Resolver).
local H = HARNESS
local M = H.wff

local GOLD = "|cffffc15a"
local OTHER = "Quix"                   -- a name that is no row of ours

local function Key(en) return "Code." .. UADD.Hash(en) end
local function Cyr(s) return type(s) == "string" and s:find("[\208-\210]") ~= nil end

function M.names(name, board, place, ...)
    local ns, out, Res = H.ns.UADD_WoWForeverFitness, {}, M.Res
    local W = ns.Words
    if type(ns.WFF[Key(name)]) ~= "string" or type(ns.WFF[Key(board)]) ~= "string" or type(ns.WFF[Key(place)]) ~= "string" then
        return Res(out, "our rows are in the data", false, name)
    end
    local function T(en) W.Forget() return W.Translate(en) end
    local function Swap(s, who) return s and (s:gsub(OTHER, who)) or nil end

    -- a board line: rank, name, " - ", a number; ours as for any other name, the name kept
    local forms = {
        { "another player's line", function(n) return board:format("|cffc0c0c0#2|r", n, "3") end },
        { "the player's own line, in gold", function(n) return board:format(GOLD .. "#1|r", GOLD .. n .. "|r", "3") end },
        { "a numbered line", function(n) return board:format("4.", n, "12") end },
        { "a board of lines", function(n) return board:format(GOLD .. "#1|r", n, "3") .. "\n" .. board:format("4.", "Zed", "9") end },
    }
    for _, f in ipairs(forms) do
        local want = Swap(T(f[2](OTHER)), name)
        local got = T(f[2](name))
        Res(out, "board, " .. f[1] .. ": ours, the name as typed", Cyr(want) and got == want, tostring(got))
    end
    local odd = GOLD .. "#1|r " .. name .. " - 1.50 wobbles"
    Res(out, "board, a line with no template of ours: English", T(odd) == nil, tostring(T(odd)))

    -- prints that end in a free name slot ("... for %s."), read by core U.Shapes: ours, the name as typed
    local COIN = "5|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"   -- a money value for a `v` slot before the name
    for i, p in ipairs({ ... }) do
        local two = select(2, p:gsub("%%s", "")) == 2
        local function F(who) if two then return p:format(COIN, who) end return p:format(who) end
        local want = Swap(T(F(OTHER)), name)
        local got = T(F(name))
        Res(out, "print " .. i .. " with a free name slot: ours, the name as typed", Cyr(want) and got == want, tostring(got))
    end

    -- labels that show only a name, told by their frame
    local main = WFF_MainFrame
    _G.guildChampionName = CreateFrame("Frame", nil, main):CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local kos = _G.WFF_KOSToast or CreateFrame("Frame", "WFF_KOSToast", UIParent)
    kos.name = kos:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    local hm = _G.WFF_HeatMapFrame or CreateFrame("Frame", "WFF_HeatMapFrame", UIParent)
    hm.nameText = CreateFrame("Frame", nil, hm):CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    _G.accountDebtScrollFrame = CreateFrame("ScrollFrame", nil, main)
    local header = CreateFrame("Frame", nil, _G.accountDebtScrollFrame):CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    local plain = CreateFrame("Frame", nil, main):CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    M.wait(0.3)
    W.Forget()
    local shown = {
        { "a champion card's name", _G.guildChampionName, name },
        { "the kill-on-sight toast's name", kos.name, GOLD .. name .. "|r" },
        { "the heat map's list of names", hm.nameText, name },
        { "the account debt card's name header", header, GOLD .. name .. "|r" },
    }
    for _, s in ipairs(shown) do s[2]:SetText(s[3]) end
    plain:SetText(GOLD .. name .. "|r")
    M.wait(0.3)
    for _, s in ipairs(shown) do
        Res(out, "label, " .. s[1] .. ": the name as typed", s[2]:GetText() == s[3], s[2]:GetText())
    end
    Res(out, "label, the same word on another label: ours (no name position)", plain:GetText() == GOLD .. ns.WFF[Key(name)] .. "|r", plain:GetText())
    _G.guildChampionName:SetText(place)
    M.wait(0.3)
    Res(out, "label, a champion card's own placeholder: ours", _G.guildChampionName:GetText() == ns.WFF[Key(place)], _G.guildChampionName:GetText())
    _G.guildChampionName, _G.accountDebtScrollFrame = nil, nil
    kos.name, hm.nameText = nil, nil
    return out
end
