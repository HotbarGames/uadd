-- UADD - Pawn: the scale names in Pawn's scale selector. Split out of Scales.lua (it loads first; W.Name is its
-- reader of a name Pawn made, W.Waited marks a source's "not now" for the retry below).

local _, ns = ...
local U = UADD
local W = ns.Scales
local Name = W.Name

local waited = false                              -- a source said "not now" since the selector last looked
function W.Waited() waited = true end             -- Scales.lua's Word: the selector asks again a little later

-- ── The scale selector ────────────────────────────────────────────────────────────────────────

-- Pawn's selector (PawnUIFrame_ScaleSelector_Refresh, PawnUI.lua) makes each scale's line PawnUIScaleLine<n> anew,
-- with " " .. the scale's LocalizedName (else its key), and its key in line.ScaleName. Only a scale with a Provider
-- is Pawn's (by source, lesson 13): its line shows Name() (both parts of "Class: Spec", else English, lesson 52).
-- A player's scale, one with no word, or a line whose text is not Pawn's for its key: as it is. Only the drawn text
-- changes, never PawnCommon (lesson 14). Ours must fit the row (150 wide) or be no wider than the English, else
-- English (lessons 5, 50). Off or held: the English back only where our word is still on (lesson 23).
local drawn = setmetatable({}, { __mode = "k" })  -- line -> { en, uk } of our last swap there
local tries = 0                                   -- asks again after a "not now": every 3 s, at most 10 (lesson 34)

local function Width(fs)
    local f = fs.GetUnboundedStringWidth or fs.GetStringWidth
    local ok, w = pcall(f, fs)
    return ok and type(w) == "number" and w or 0
end

-- The name Pawn drew on a line of a scale it made itself; nil for any other line.
local function PawnName(line)
    local key = line.ScaleName
    local common = rawget(_G, "PawnCommon")
    local scales = type(common) == "table" and common.Scales
    local sc = type(key) == "string" and type(scales) == "table" and rawget(scales, key)
    if type(sc) ~= "table" or not sc.Provider then return nil end
    local name = sc.LocalizedName or key
    return type(name) == "string" and name ~= "" and name or nil
end

local function Line(line, fs, on)
    local cur = U.Plain(fs:GetText())
    local rec = drawn[line]
    if rec and cur ~= rec.uk then drawn[line], rec = nil, nil end      -- Pawn drew it again: its text now
    if not on then
        if rec then fs:SetText(rec.en); drawn[line] = nil end
        return
    end
    if rec or type(cur) ~= "string" then return end
    local name = PawnName(line)
    if not name then return end
    local pre = cur == " " .. name and " " or cur == name and "" or nil
    local uk = pre and Name(name)
    if not uk then return end
    local enW = Width(fs)
    local okR, room = pcall(line.GetWidth, line)
    if not okR or type(room) ~= "number" then room = 0 end
    fs:SetText(pre .. uk)
    drawn[line] = { en = cur, uk = pre .. uk }
    if ns.Fonts and ns.Fonts.Look then ns.Fonts.Look(line) end
    local font = fs.GetFont and fs:GetFont()
    local w = Width(fs)
    local face = U.IsCyrFont and U.IsCyrFont(font)
    -- Fits: the row's width as Pawn made it, or the English x1.05 + 2 (never worse than the English). A row not laid
    -- out yet (width 0) is no final no: asked again (the retry below, lesson 5 again 2026-12-20).
    local fits = face and (w <= room or w <= enW * 1.05 + 2)
    if not fits then
        -- no Cyrillic font took (lessons 45, 46), or too wide for its row: English
        drawn[line] = nil
        fs:SetText(cur)
        if not face then
            U.Lost("pawn", U.Plain(cur), nil, fs)
        elseif room <= 0 then
            waited = true
        else
            U.Lost("pawn", U.Plain(cur), "width", fs)
        end
    end
end

-- Each scale line now: ours (on) or the English back (off, held). Pawn's line count is a local of its file:
-- the lines are read to the first missing one (lessons 60, 61).
function W.Selector(on)
    waited = false
    for i = 1, 500 do
        local line = rawget(_G, "PawnUIScaleLine" .. i)
        if type(line) ~= "table" then break end
        local fs = line.ScaleName ~= nil and line.GetFontString and line:GetFontString()
        if fs then
            local ok, err = pcall(Line, line, fs, on)
            if not ok then
                U.ReportError(err); U.Fault("pawn", err)
                local rec = drawn[line]
                drawn[line] = nil
                if rec then pcall(fs.SetText, fs, rec.en) end                -- lesson 19: Pawn's English
            end
        end
    end
    if on and waited and tries < 10 and C_Timer then
        tries = tries + 1
        local function Again()
            if U.AfterCombat(Again) then return end                       -- lesson 36: not in combat
            if ns.WordsWanted() then U.SafeCall(W.Selector, true) end
        end
        C_Timer.After(3, Again)
    elseif not waited then
        tries = 0
    end
end
