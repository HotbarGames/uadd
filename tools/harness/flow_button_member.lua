-- Lua helpers for flow_button.py, part 6: step 19, a button's label its game family draws in its Cyrillic member
-- (family_member.lua; docs/LESSONS5.md lesson 45 again). Run after flow_button.lua and family_member.lua, before the
-- game starts. M.memberButton() returns a list of what went wrong (empty: passed). Every text is made up.
-- The owner's self-test of 2026-12-14: GTFO's test buttons and Auto Potion's reset button kept UADD's copies after
-- "off". Our words went on the label before our font, so the client drew them in the family's member and reported
-- that file and no object; U.SaveFont took the member's Cyrillic file as the label's own. The hold key's give-back
-- (U.CyrUnfix, the walker's Unfont) then dropped the record as "its own font is Cyrillic", while the button's states
-- kept our copies (held); on release the label held Cyrillic in every state, so nothing saved again, and off had
-- nothing to give back. Rule: such a label's own font is its button's state object (U.SaveFont: U.LabelStateFont, ButtonFont.lua).
-- Step 20, M.memberButton(true): the same with the member reported WITH its object, and a save under our copy (the
-- self-test of 2026-12-16: GTFO, Auto Potion, Flight Path Fitness, WoW Forever Fitness): the object's file, not ours.
local H = HARNESS
local M = H.btn
local Bad, Name, Objects, Same, Pump = M.h.Bad, M.h.Name, M.h.Objects, M.h.Same, M.h.Pump

local function Font(fs) local p, s = fs:GetFont() return tostring(p) .. " " .. tostring(s) .. " " .. Name(fs:GetFontObject()) end

function M.memberButton(keep)
    local U, bad = UADD, {}
    H.MemberOn()
    H.memberKeepsObject = keep
    local b = CreateFrame("Button", keep and "FlowMemberObjBtn" or "FlowMemberBtn", UIParent, "UIPanelButtonTemplate")
    b:SetPoint("CENTER")
    b:SetSize(120, 22)
    b:Show()
    local fs, own, kept = b:GetFontString(), Objects(b), {}
    local function Fix()                    -- as the walker's Font and Auto Potion's Fix: a label that holds is left
        if not kept[fs] and U.CyrHolds(fs) then return true end
        return U.CyrFix(fs, kept)
    end
    local ok, err = pcall(function()
        b:SetText(M.UK)                     -- our words first, then our font (UADD/Walk.lua Apply)
        Bad(bad, fs:GetFont() == "Fonts\\FRIZQT___CYR.TTF" and (keep or fs:GetFontObject() == nil),
            "the member does not draw the label: " .. Font(fs))
        Bad(bad, Fix() == true, "on: our font did not take: " .. Font(fs))
        local rec = kept[fs]
        Bad(bad, type(rec) == "table" and rec.object == own[1] and not U.IsCyrFont(rec.path),
            "on: the record is not the button's own: " .. (type(rec) == "table" and
            (tostring(rec.path) .. " " .. Name(rec.object)) or "none"))

        U.OriginalSet(true)                 -- held: the English in ours, the record kept
        b:SetText(M.EN)
        U.CyrUnfix(fs, kept)
        Bad(bad, kept[fs] ~= nil, "held: the record was dropped")
        Bad(bad, U.ButtonCyr(b, true) == true, "held: the button lost our copies")
        U.OriginalSet(false)
        b:SetText(M.UK)
        Bad(bad, Fix() == true and kept[fs] ~= nil, "released: ours not on, or no record: " .. Font(fs))
        if keep then                        -- saved again while our copy is on: its base's file, never ours
            local again = U.SaveFont(fs)
            Bad(bad, again.object == own[1] and not U.IsCyrFont(again.path),
                "saved under our copy: " .. tostring(again.path) .. " " .. Name(again.object))
        end

        b:SetText(M.EN)                     -- off: the English, then the button's own fonts
        U.FontsForced(U.CyrUnfix, fs, kept)
        Pump(0.1)
        Bad(bad, Same(Objects(b), own), "off: the states are not the button's own: " .. Name(b:GetNormalFontObject()))
        Bad(bad, fs:GetFontObject() == own[1] and not U.FontOursOn(fs), "off: the label not its own: " .. Font(fs))
    end)
    if not ok then bad[#bad + 1] = "error: " .. tostring(err) end
    pcall(U.OriginalSet, nil)
    H.memberKeepsObject = nil
    H.MemberOff()
    b:Hide()
    H.step(0.016)
    return bad
end
function M.memberObject() return M.memberButton(true) end
