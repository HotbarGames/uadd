-- Harness stand-in for Details! Damage Meter (not the addon): its hand-set font files (Stand.lua holds the rest).
--   S.FontFace    its font setter: the player's file set by hand after the text
--   S.TitleFont   the title bar redrawn as its AttributeMenu does
--   S.Detached    a detached window (its options preview) made later
local S = DetailsStandIn
local Loc = S.Loc

-- Its font setter (as Details:SetFontFace): the size and flags read back, the player's file set by hand.
function S.FontFace(fs, face)
    local _, size, flags = fs:GetFont()
    fs:SetFont(face, size, flags)
    S.Orig[fs] = face
end

-- The title bar as its AttributeMenu draws it: the text first, then the player's font file (no Cyrillic), and the
-- same file again a second later (its C_Timer).
function S.TitleFont()
    S.title:SetText(Loc.title)
    S.FontFace(S.title, S.MAIN)
    C_Timer.After(1, function() S.FontFace(S.title, S.MAIN) end)
end

-- A detached window (number 90 and up, as its options preview) made later, its title drawn the same way.
function S.Detached()
    if not S.det then
        local f = CreateFrame("Frame", "DetailsBaseFrame90", UIParent)
        f:SetSize(200, 60)
        f:SetPoint("BOTTOM")
        S.det = f
        S.detText = S.FS(f, S.SMALL, 12, nil, nil, -8)
    end
    S.det:Show()
    S.detText:SetText(Loc.late)
    S.FontFace(S.detText, S.MAIN)
    C_Timer.After(1, function() S.FontFace(S.detText, S.MAIN) end)
    return S.detText
end
