-- Lua helpers for flow_button.py, part 5: step 16, our object under a line's own file (docs/LESSONS5.md "Lesson 32
-- again, our object under its own file"). Run after flow_button.lua, before the game starts. M.ownFile() returns a
-- list of what went wrong (empty: passed). Every text is made up.
-- A label whose file was set by hand at its object's own size (`own` cannot see it) keeps that file over any font
-- object (lesson 44). Ours did not take there: the object it had before goes back (U.FontUndo), so ours never stays
-- under its file. Ours is on only when the file drawn is ours (U.FontOursOn). U.SaveFont never saves our object as a
-- line's own (U.OurObject): such a record has no object, and U.FontBack takes ours off.
local H = HARNESS
local M = H.btn
local Bad, Name, FRIZ = M.h.Bad, M.h.Name, M.h.FRIZ

local function Font(fs) local p, s = fs:GetFont() return tostring(p) .. " " .. tostring(s) .. " " .. Name(fs:GetFontObject()) end

function M.ownFile()
    local U, bad = UADD, {}
    local f = CreateFrame("Frame", "FlowOwnFile", UIParent)
    f:Show()

    -- Our object, as the core puts it on a plain label (no file of its own).
    local plain = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    plain:SetText(M.EN)
    Bad(bad, U.CyrOnLocked(plain) == true, "plain: our object did not take: " .. Font(plain))
    local ours = plain:GetFontObject()
    Bad(bad, U.OurObject(ours), "plain: the object on it is not marked ours: " .. Name(ours))

    -- (a) Ours on by the file drawn: our object under the label's own hand-set file is not ours.
    Bad(bad, U.FontOursOn(plain) == true, "plain: our object with our file not counted as ours")
    local under = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    under:SetFont(FRIZ, 12, "")                                    -- by hand, at its object's own size
    U.SetFontObject(under, ours)
    Bad(bad, under:GetFontObject() == ours and under:GetFont() == FRIZ, "under: the stand-in dropped the hand file")
    Bad(bad, U.FontOursOn(under) == false, "under: our object under its own file counted as ours: " .. Font(under))

    -- (b) Ours did not take: the object before goes back (GameFontNormal), or none when it had none.
    local hand = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    hand:SetFont(FRIZ, 12, "")
    hand:SetText(M.EN)
    local kept = {}
    local fixed = U.CyrFix(hand, kept)
    Bad(bad, fixed and U.IsCyrFont((hand:GetFont())), "hand: our file did not go on by hand: " .. Font(hand))
    Bad(bad, hand:GetFontObject() == GameFontNormal, "hand: ours left under its file: " .. Font(hand))
    Bad(bad, kept[hand] and kept[hand].object == GameFontNormal, "hand: the record is not GameFontNormal")
    hand:SetText(M.UK)
    hand:SetText(M.EN)
    U.CyrUnfix(hand, kept)
    local p, s = hand:GetFont()
    Bad(bad, p == FRIZ and s == 12 and hand:GetFontObject() == GameFontNormal and kept[hand] == nil,
        "hand off: not its own file and object, or the record kept: " .. Font(hand))
    local bare = f:CreateFontString(nil, "OVERLAY")                  -- no object at all, a file by hand
    bare:SetFont(FRIZ, 12, "")
    bare:SetText(M.EN)
    local before = U.CyrOnLocked(bare)
    Bad(bad, before == false and bare:GetFontObject() == nil, "bare: ours left on a line that had no object: " .. Font(bare))

    -- (c) SaveFont never saves our object as a line's own; FontBack then leaves no object of ours on it.
    local was = U.SaveFont(plain)
    Bad(bad, was.object == nil, "save: our object saved as the line's own: " .. Name(was.object))
    U.FontBack(plain, was)
    Bad(bad, not U.OurObject(plain:GetFontObject()), "save, back: our object still on: " .. Font(plain))

    f:Hide()
    return bad
end
