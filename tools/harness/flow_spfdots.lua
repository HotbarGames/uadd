-- The client's game font families on Shortest Path Forever's panel rows and its map pin tooltip (the game's
-- tooltip, modelled below), for flow_spfdots.py (docs/LESSONS8.md
-- lesson 70; the owner's shot of 2026-12-02: «Асоран▯ Зазубрена Стріла»). GameFontHighlight and
-- GameFontHighlightSmall are families: a line with Cyrillic is drawn in their Cyrillic member, FRIZQT___CYR.TTF, our
-- file, which has no middle dot; a Latin line in their Latin file, which has it. What GetFont names then is not
-- known from the client (client_facts.py measured it with no text: the Latin file), so this game runs in one of
-- two modes: "latin" (GetFont keeps the Latin file, as the rest of the harness) or "member" (GetFont names the member,
-- as flow_dj_pvp_member.lua, set after each SetText, SetFormattedText and SetFontObject). Either way a shown
-- Cyrillic text on such a family with no hand-set file and a glyph the member lacks is a hit (Hit, H.boxGlyph's rule).
-- Loaded before the addons: the cut (H.spfcut) and the wrappers must be in before any text is hooked.
local H = HARNESS
local W = H.Widget
local M = { mode = "latin", drawn = 0 }
H.spfdots = M
local CYR = "Fonts\\FRIZQT___CYR.TTF"

local cut = { wasCut = false }       -- a mutant: cut.old taken out of UADD's cut.file before it runs
H.spfcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if cut.file and addon == "UADD" and path == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end

for _, n in ipairs({ "GameFontHighlight", "GameFontHighlightSmall", "GameTooltipText", "GameTooltipHeaderText" }) do
    local o = rawget(_G, n)
    if type(o) == "table" then rawset(o, "__cyrMember", true) end
end

-- The game's tooltip as the client fills it (wow_frames.lua makes its lines; its AddLine there only counts): SetText
-- puts the title on line 1 and AddLine the next line, inside the client (the class setter: no SetText hook of a line
-- sees it; the family model below does); SetOwner and ClearLines empty the lines. GameTooltip_SetTitle and
-- GameTooltip_AddColoredLine as the client's SharedTooltipTemplates.lua has them. Set before UADD hooks AddLine.
local tip = GameTooltip
local function TipFs(i) return rawget(_G, "GameTooltipTextLeft" .. i) end
local function Empty(self)
    for i = 1, 8 do
        local fs = TipFs(i)
        if fs then W.SetText(fs, nil) W.Hide(fs) end
    end
    self.__lines = 0
end
local function Put(self, n, t)
    local fs = TipFs(n)
    if not fs then return end
    self.__lines = n
    W.SetText(fs, t)
    W.Show(fs)
end
local setOwner, clearLines = tip.SetOwner, tip.ClearLines
rawset(tip, "SetOwner", function(self, ...) setOwner(self, ...) Empty(self) end)
rawset(tip, "ClearLines", function(self, ...) clearLines(self, ...) Empty(self) end)
rawset(tip, "SetText", function(self, t) Empty(self) Put(self, 1, t) end)
rawset(tip, "AddLine", function(self, t) Put(self, (self.__lines or 0) + 1, t) end)
GameTooltip_SetTitle = function(tooltip, text) tooltip:SetText(text) end
GameTooltip_AddColoredLine = function(tooltip, text, color, wrap)
    local r, g, b = 1, 1, 1
    if type(color) == "table" and color.GetRGB then r, g, b = color:GetRGB() end
    tooltip:AddLine(text, r, g, b, wrap ~= false)
end

local function Family(o)
    for _ = 1, 6 do
        if type(o) ~= "table" then return nil end
        if rawget(o, "__cyrMember") and type(rawget(o, "__font")) == "table" then return o end
        o = rawget(o, "__fontObject")
    end
    return nil
end

local function Cyr(t) return type(t) == "string" and t:find("[\208\209\210][\128-\191]") ~= nil end

-- What the client draws now: a Cyrillic text on a family (no hand-set file) in the member; a glyph it lacks: a hit.
-- Asked when looked at, so a text drawn before UADD loaded (H.boxGlyph needs UADD's list) counts too.
local function Hit(fs)
    local fam, f, t = Family(rawget(fs, "__fontObject")), rawget(fs, "__font"), rawget(fs, "__text")
    if rawget(fs, "__hand") or not fam or type(f) ~= "table" or not Cyr(t) then return nil end
    return H.boxGlyph({ __text = t, __font = { CYR, f[2], f[3] } }) or nil
end

local function Member(fs)
    if type(fs) ~= "table" or rawget(fs, "__type") ~= "FontString" or rawget(fs, "__hand") then return end
    local fam, f = Family(rawget(fs, "__fontObject")), rawget(fs, "__font")
    if not fam or type(f) ~= "table" then return end
    local cyr = Cyr(rawget(fs, "__text"))
    if M.mode == "member" then fs.__font = { cyr and CYR or fam.__font[1], f[2], f[3] } end
    if cyr then M.drawn = M.drawn + 1 end
end

for _, m in ipairs({ "SetText", "SetFormattedText", "SetFontObject" }) do
    local was = W[m]
    if was then
        W[m] = function(self, ...)
            local r = { was(self, ...) }
            if type(self) == "table" then
                pcall(Member, rawget(self, "__type") == "FontString" and self or rawget(self, "__fs"))
            end
            return unpack(r)
        end
    end
end

-- ── probes ────────────────────────────────────────────────────────────────────────────────────────
local DOT, COMMA = " \194\183 ", ", "
local NAME, ITEM, TITLE, SHOP = "Асоран", "Зазубрена Стріла", "General Goods Vendor", "Торговець"
local function S() return SpfDotsStandIn end

-- Shown rows' details as "text|hit|swapped English" lines, and hits on any shown row text (label too).
local function Rows()
    local out, hits = {}, 0
    for _, row in ipairs(S().rows) do
        if row:IsShown() then
            local d = row.Detail
            out[#out + 1] = tostring(d:GetText()) .. "|" .. tostring(Hit(d) or "-") .. "|"
                .. tostring(UADD.Glue.Swapped(d) or "-")
            for _, fs in ipairs({ row.Label, d }) do if Hit(fs) then hits = hits + 1 end end
        end
    end
    return out, hits
end
local function Want(got, want, hits)
    local ok = #got == #want and hits == 0
    for i = 1, #want do ok = ok and got[i] == want[i] end
    return ok, "hits " .. hits .. ": " .. table.concat(got, " / ") .. "  WANT " .. table.concat(want, " / ")
end

-- 1: the row drawn while the addon loaded, before UADD: swapped to ", ", its English kept for the swap.
function M.step1()
    local got, hits = Rows()
    local ok, why = Want(got, { NAME .. COMMA .. TITLE .. "|-|" .. NAME .. DOT .. TITLE }, hits)
    return ok and M.drawn > 0, "drawn " .. M.drawn .. "; " .. why
end

-- 2: rows the panel makes after UADD loaded: Cyrillic ones swapped, a Latin one exact (its member has the dot).
function M.step2()
    S().Fill({ { "Vendor", NAME, ITEM }, { "Vendor", NAME, TITLE }, { "Trainer", "Thrall", "Warchief" },
        { "Inn", NAME } })
    local got, hits = Rows()
    return Want(got, { NAME .. COMMA .. ITEM .. "|-|" .. NAME .. DOT .. ITEM,
        NAME .. COMMA .. TITLE .. "|-|" .. NAME .. DOT .. TITLE, "Thrall" .. DOT .. "Warchief|-|-", NAME .. "|-|-" }, hits)
end

-- 3: refilled: a row that showed our swap gets a Latin line (exact, dot and all, nothing swapped kept); a row
-- filled by SetFormattedText: swapped.
function M.step3()
    S().Fill({ { "Trainer", "Thrall", "Warchief" }, { "Vendor", NAME, TITLE }, { "Vendor", "Thrall", "Warchief" } })
    S().Formatted(3, NAME, SHOP)
    local got, hits = Rows()
    return Want(got, { "Thrall" .. DOT .. "Warchief|-|-", NAME .. COMMA .. TITLE .. "|-|" .. NAME .. DOT .. TITLE,
        NAME .. COMMA .. SHOP .. "|-|" .. NAME .. DOT .. SHOP }, hits)
end

-- 4: another addon's line of the same kind: never touched (no hook on texts that are not this addon's).
function M.step4()
    local t = NAME .. DOT .. TITLE
    S().other:SetText(t)
    local got = S().other:GetText()
    S().other:SetText("")          -- its box is not ours to fix: gone before boxes.lua looks (H.step)
    S().other:GetParent():Hide()
    return got == t and UADD.Glue.Swapped(S().other) == nil, tostring(got)
end

-- 5: odd values on a row: each text whole, as set or only its glue swapped; nothing thrown.
function M.step5()
    local d, bad = S().rows[1].Detail, {}
    local long = string.rep(NAME .. DOT, 60) .. "Warchief"
    for _, v in ipairs({ "", "\194\183", NAME .. "\194\183", DOT, 12, long, "|cffffffff" .. NAME .. "|r" .. DOT .. TITLE,
        NAME .. "  \194\183  " .. TITLE }) do
        local ok, err = pcall(d.SetText, d, v)
        local got, want = d:GetText(), type(v) == "number" and tostring(v) or v
        if not ok or (got ~= want and got ~= UADD.Glue.Swap(want)) then
            bad[#bad + 1] = tostring(err or got):sub(1, 60)
        end
    end
    local ok, err = pcall(d.SetText, d, nil)
    if not ok then bad[#bad + 1] = "nil: " .. tostring(err) end
    return #bad == 0, table.concat(bad, " / ")
end

-- 6: its map pin tooltip (a line of the game's tooltip, filled inside the client): a Cyrillic line swapped, a Latin
-- one exact (its member has the dot), a name alone as set, no hit; odd lines added: whole, as set or only their glue
-- swapped, nothing thrown. The tooltip is emptied and hidden after (boxes.lua looks at H.step).
function M.step6()
    local got, hits, bad = {}, 0, {}
    for _, e in ipairs({ { NAME, TITLE }, { "Thrall", "Warchief" }, { NAME }, { NAME, ITEM } }) do
        S().PinTip("Vendor", e[1], e[2])
        local fs = TipFs(2)
        local hit = Hit(fs)
        if hit then hits = hits + 1 end
        got[#got + 1] = tostring(fs:GetText()) .. "|" .. tostring(hit or "-")
    end
    local long = string.rep(NAME .. DOT, 60) .. "Warchief"
    for _, v in ipairs({ "", "\194\183", NAME .. "\194\183", DOT, 12, long, "|cffffffff" .. NAME .. "|r" .. DOT .. TITLE,
        NAME .. "  \194\183  " .. TITLE }) do
        GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
        local ok, err = pcall(GameTooltip.AddLine, GameTooltip, v)
        local t, want = TipFs(1):GetText(), type(v) == "number" and tostring(v) or v
        if not ok or (t ~= want and t ~= UADD.Glue.Swap(want)) or Hit(TipFs(1)) then
            bad[#bad + 1] = tostring(err or t):sub(1, 60)
        end
    end
    local ok, err = pcall(GameTooltip.AddLine, GameTooltip, nil)
    if not ok then bad[#bad + 1] = "nil: " .. tostring(err) end
    GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    GameTooltip:Hide()
    local fine, why = Want(got, { NAME .. COMMA .. TITLE .. "|-", "Thrall" .. DOT .. "Warchief|-", NAME .. "|-",
        NAME .. COMMA .. ITEM .. "|-" }, hits)
    return fine and #bad == 0, why .. (#bad > 0 and ("; odd: " .. table.concat(bad, " / ")) or "")
end
