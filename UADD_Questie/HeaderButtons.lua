-- Our Cyrillic font on the Ukrainian buttons of a Questie options tab. HeaderFont.lua calls
-- ns.HeaderButtons(canvas) each time it looks at a tab (its Look and Rebuilt).
--
-- The buttons on Questie's tab canvases ("Моя подорож" in Questie's own window) use
-- GameFontHighlight, which Questie puts back on every SetText (QuestieOptionsControls.lua:929),
-- so ours goes on again after each SetText. Questie sizes the button inside that SetText, with
-- GameFontHighlight, before our hook runs; calling it again would only reset the font, so the
-- width stays Questie's (our font file has about the same letter widths). Only buttons that show
-- Cyrillic text.

local _, ns = ...

local CYR = "[\208-\210]"   -- the first byte of a Cyrillic letter in UTF-8 (А-я, і, ї, є, ґ)

local function InCombat() return InCombatLockdown and InCombatLockdown() end

local hookedButton = {}

local function ApplyButton(button)
    local fs = button:GetFontString()
    local text = fs and UADD.Plain(fs:GetText())
    if not fs then return end
    local C = ns.ControlFont                 -- its C.Set / C.Back: right whether or not the client keeps a hand-set file
    -- The font follows the text, off too: Ukrainian left until /reload keeps ours (ControlFont's Decide).
    -- In combat ours goes on at once (never a box); a give-back waits for ControlFont's look after the fight.
    if type(text) == "string" and text:find(CYR) then C.Set(fs) elseif not InCombat() then C.Back(fs) end
end

function ns.HeaderButtons(canvas)
    for _, control in ipairs(type(canvas.controls) == "table" and canvas.controls or {}) do
        local b = type(control) == "table" and control.widget
        if type(b) == "table" and b.GetFontString then
            if not hookedButton[b] then
                hookedButton[b] = true
                hooksecurefunc(b, "SetText", function(self) UADD.SafeCall(ApplyButton, self) end)
            end
            ApplyButton(b)
        end
    end
end
