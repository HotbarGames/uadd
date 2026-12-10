-- UADD's own small windows (TestWindow.lua, TestPanel.lua): one look and one font path for all of them.
-- Only frames and texts of their own; fonts only through core helpers (lessons 19, 39, 45): a Cyrillic font first,
-- read back; none took: an error, so the caller's window closes and UADD reports it. A button's label is a text of
-- the window over it, never the button's own label, so no button state font can draw it in a Latin file (lesson 46).

local U = UADD
local K = {}
U.WinKit = K

K.PAD = 12

-- A text of the window in a game font object (only read, never changed).
function K.Text(parent, obj)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    if not U.SetFontObject(fs, rawget(_G, obj) or rawget(_G, "GameFontNormal")) then error("no font " .. obj, 0) end
    return fs
end

-- Our Ukrainian: a Cyrillic font first, read back (lesson 45); none took: an error, so the window closes.
-- kept: the window's own table of U.CyrFix records.
function K.Say(fs, s, kept)
    if not U.CyrFix(fs, kept) then error("no Cyrillic font for the window", 0) end
    fs:SetText(s)
end

-- A plain button with the window's text over it. fail(err): what the window does with an error in the click.
function K.Button(parent, label, w, h, fn, fail, kept, obj)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.22, 0.22, 0.3, 0.95)
    b.bg = bg
    local fs = K.Text(b, obj or "GameFontNormal")
    fs:SetPoint("CENTER", b, "CENTER")
    K.Say(fs, label, kept)
    b.label = fs
    b:SetScript("OnClick", function() local ok, err = pcall(fn) if not ok then fail(err) end end)
    return b
end

-- A draggable window on the dialog layer, kept on the screen, with its title and an X; Esc closes it, as any
-- addon window (UISpecialFrames).
function K.Shell(name, title, kept, fail)
    local win = CreateFrame("Frame", name, UIParent)
    win:Hide()
    win:SetFrameStrata("DIALOG")
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    local bg = win:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.04, 0.04, 0.07, 0.93)
    win.title = K.Text(win, "GameFontNormal")
    win.title:SetPoint("TOPLEFT", win, "TOPLEFT", K.PAD, -K.PAD)
    K.Say(win.title, title, kept)
    win.x = K.Button(win, "X", 24, 22, function() win:Hide() end, fail, kept)
    win.x:SetPoint("TOPRIGHT", win, "TOPRIGHT", -6, -6)
    local sf = rawget(_G, "UISpecialFrames")
    if type(sf) == "table" then
        local there = false
        for _, n in ipairs(sf) do there = there or n == name end
        if not there then table.insert(sf, name) end
    end
    return win
end
