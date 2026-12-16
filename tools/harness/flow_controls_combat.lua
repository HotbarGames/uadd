-- The combat part of the Questie options control checks (flow_controls.py combat_first). Loaded after
-- flow_controls.lua, which shares its helpers in H.ctl.
local H = HARNESS
local F = H.flow
local Engine, Blizz, Built = H.ctl.Engine, H.ctl.Blizz, H.ctl.Built
local HasCyr, IsCyr, Font = H.ctl.HasCyr, H.ctl.IsCyr, H.ctl.Font

-- Every tab first opened in a fight (docs/OPEN-BOXES.md, closed 2026-12-16): once built, still in combat, each
-- shown Ukrainian text (titles, descriptions, slider texts, button labels) in our font and no box suspect
-- (boxes.lua), not only after the fight. Then the fight ends. Returns ok, n, the first wrong one.
function F.controlCombat()
    H.combat = true
    H.fire("PLAYER_REGEN_DISABLED")
    local n, ok, bad = 0, 0, nil
    local function Walk(f, d)
        for _, r in ipairs({ f:GetRegions() }) do
            if r:GetObjectType() == "FontString" and HasCyr(r) and r:IsVisible() then
                n = n + 1
                if IsCyr(r) and not H.boxSuspect(r) then ok = ok + 1
                elseif not bad then bad = Font(r) .. ": " .. r:GetText():sub(1, 30) end
            end
        end
        if d > 0 then for _, c in ipairs({ f:GetChildren() }) do Walk(c, d - 1) end end
    end
    for key in pairs(Engine().tabs) do
        local canvas = Blizz(key)
        if canvas then
            Built(canvas)
            for _, control in ipairs(canvas.controls or {}) do     -- a button set English, then Ukrainian again
                local b = rawget(control, "widget")
                local fs = type(b) == "table" and b.GetFontString and b:GetFontString()
                if fs and HasCyr(fs) then
                    local was = fs:GetText()
                    b:SetText("General")
                    b:SetText(was)
                end
            end
            Walk(canvas, 12)
            canvas:Hide()
        end
    end
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    F.wait(0.5)
    return ok, n, bad or ""
end

-- Every box hit (boxes.lua, at each step: also the frame a tab's controls first show in, before any timed look) on
-- a text of a Questie options tab so far: how many, the first. docs/OPEN-BOXES.md, closed 2026-12-16.
function F.controlBoxHits()
    local n, first = 0, ""
    for _, hit in ipairs(H.boxHits or {}) do
        if tostring(hit.name):find("^QuestieOptionsTab_") then
            n = n + 1
            if first == "" then first = hit.name .. " " .. hit.path .. ": " .. hit.sample end
        end
    end
    return n, first
end
