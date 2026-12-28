-- Step 21 of flow_ofa.py (after flow_ofa.lua, whose helpers it uses): a secure button inside its window (lesson 57).
-- Its Professions page makes a secure Craft button; from then on the client tells the whole window protected (only
-- implicitly: IsProtected's second return is false). The walker skipped every protected frame with all under it, so
-- each page opened after that stayed English. A frame that is secure itself stays untouched. The box guard looks at
-- texts on such a window too: a hidden one wakes when its page or the text itself shows again.
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local CyrFont, Res, Key = h.CyrFont, h.Res, h.Key

local EN, UK = "Wobble craft page", "Хитка сторінка ремесла"

local function Label(f, text)
    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetText(text)
    return fs
end

R.secure = function()
    local out = {}
    M.inject()
    local ns, U = H.ns.UADD_OneForAll, UADD
    ns.OFA[Key(EN)] = UK
    ns.Words.Forget()
    -- its Professions page, with the secure Craft button on a bar, and a text beside it
    local prof = CreateFrame("Frame", nil, OneForAllFrame)
    local bar = CreateFrame("Frame", nil, prof)
    local craft = CreateFrame("Button", "OneForAllFlowCraft", bar, "SecureActionButtonTemplate")
    local craftLabel, beside = Label(craft, EN), Label(bar, EN)
    local p1, e1 = OneForAllFrame:IsProtected()
    local p2, e2 = craft:IsProtected()
    Res(out, "the stand-in: the secure button protected itself, its window only through it",
        p1 == true and e1 == false and p2 == true and e2 == true, table.concat({ tostring(p1), tostring(e1),
        tostring(p2), tostring(e2) }, " "))
    -- a page opened after it (built shown), and a kept page with its own secure button, hidden till it opens
    local later = CreateFrame("Frame", nil, OneForAllFrame)
    local laterLabel = Label(later, EN)
    local kept = CreateFrame("Frame", nil, OneForAllFrame)
    kept:Hide()
    CreateFrame("Button", nil, kept, "SecureActionButtonTemplate")
    local keptLabel = Label(kept, EN)
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.3)
    Res(out, "a page opened after the secure button: ours, in a Cyrillic font",
        laterLabel:GetText() == UK and CyrFont(laterLabel), tostring(laterLabel:GetText()))
    Res(out, "a text beside the secure button (its bar is protected through it): ours", beside:GetText() == UK,
        tostring(beside:GetText()))
    Res(out, "the secure button's own label: never touched, English", craftLabel:GetText() == EN
        and not CyrFont(craftLabel), tostring(craftLabel:GetText()))
    Res(out, "a kept page with a secure button inside: left out of the walk while hidden", keptLabel:GetText() == EN,
        tostring(keptLabel:GetText()))
    kept:Show()
    M.wait(0.3)
    Res(out, "the kept page opened: ours, walked from its own show", keptLabel:GetText() == UK and CyrFont(keptLabel),
        tostring(keptLabel:GetText()))
    -- the box guard (UADD/BoxGuard.lua) on a frame protected through a secure child: a hidden text whose page shows
    -- again, and a text that shows again itself, each with boxes, are repaired
    local widths = H.glyphWidths
    H.glyphWidths = true                                    -- widths by the letters drawn (wow_button.lua)
    -- the boxes made here on purpose (and the guard's repairs of them) are this step's point, not a finding: quiet
    -- till the end, then every other hit of this part is reported as boxes.lua would have (lesson 45)
    local quiet, before = H.boxQuiet, #H.boxHits
    H.boxQuiet = true
    local holder = CreateFrame("Frame", "OneForAllFlowSecureHolder", UIParent)
    CreateFrame("Button", nil, holder, "SecureActionButtonTemplate")
    local function Boxed()
        local fs = holder:CreateFontString(nil, "ARTWORK")
        fs:SetFontObject(GameFontNormal)
        fs:SetText(EN)
        U.CyrFix(fs, {})
        fs:SetText(UK)
        U.BoxWatch(fs)
        H.step(0.016)                                       -- the core's font hook (Hooks.lua) is on: go past it
        H.Widget.SetFontObject(fs, GameFontNormal)          -- its object back: boxes, only the guard can find them
        return fs
    end
    local function Drawn(fs) return H.drawsCyr(fs) and U.IsCyrFont((fs:GetFont())) end
    holder:Hide()
    local asleep = Boxed()
    M.wait(1.5)
    local n = U.BoxRepairs()
    holder:Show()
    M.wait(2.5)
    Res(out, "box guard: a hidden text wakes when its frame (protected through a secure child) shows",
        U.BoxRepairs() > n and Drawn(asleep), tostring(U.BoxRepairs() - n) .. " " .. tostring((asleep:GetFont())))
    local own = Boxed()
    own:Hide()
    M.wait(1.5)
    n = U.BoxRepairs()
    own:Show()
    M.wait(2.5)
    Res(out, "box guard: a text on such a frame wakes when it shows itself", U.BoxRepairs() > n and Drawn(own),
        tostring(U.BoxRepairs() - n) .. " " .. tostring((own:GetFont())))
    -- clean up: the window is no longer protected through anything
    H.glyphWidths = widths
    holder:Hide()
    for _, f in ipairs({ prof, later, kept }) do f:Hide() end
    craft:SetParent(nil)
    for c in pairs(rawget(kept, "__children")) do c:SetParent(nil) end
    for c in pairs(rawget(holder, "__children")) do c:SetParent(nil) end
    H.step(0.016)
    H.boxQuiet = quiet
    -- ours: hits on the holder's boxed texts, and the guard's repairs of them (its sample names the frame)
    local HOLD = "OneForAllFlowSecureHolder"
    for i = before + 1, #H.boxHits do
        local hit = H.boxHits[i]
        local name, sample = tostring(hit.name), tostring(hit.sample)
        local wanted = (name:find(HOLD, 1, true) == 1 and sample == UK:sub(1, 40))
            or (name == "UADD box guard" and sample:find(HOLD .. ": " .. UK:sub(1, 20), 1, true) == 1)
        if not wanted and not quiet and H.boxReport then H.boxReport(hit.name, hit.path, hit.sample) end
    end
    return out
end
