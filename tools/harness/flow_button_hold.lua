-- Lua helpers for flow_button.py, part 4: step 15, the hold key keeps our font (owner, 2026-11-27; docs/LESSONS5.md
-- "Lesson 32 again, the hold key keeps our font"). Run after flow_button.lua, before the game starts. M.hold()
-- returns a list of what went wrong (empty: passed). Every text is made up.
-- A stand-in module, registered as a real one: on the hold key its texts go English through the core's own give-back
-- calls (U.CyrUnfix, U.ButtonBack), on release Ukrainian again (U.CyrFix, U.ButtonCyr). While the key is held our font
-- stays and so do the records (U.FontsKept). Its "/uadd flowhold off", off for errors (U.TurnOff) and a box guard
-- give-up (U.BoxGiveUp), each while the key is held, give every label its own font back (U.FontsForced).
local H = HARNESS
local M = H.btn
local Bad, Name, Objects, Same, Pump, FRIZ = M.h.Bad, M.h.Name, M.h.Objects, M.h.Same, M.h.Pump, M.h.FRIZ

local mod = { on = false, kept = {} }

local function Words(uk)
    local U = UADD
    for _, fs in ipairs({ mod.obj, mod.hand }) do
        if uk then
            if U.CyrFix(fs, mod.kept) then fs:SetText(M.UK) end   -- our font first, then the Cyrillic
        else
            fs:SetText(M.EN)                                       -- the English first, then its font
            U.CyrUnfix(fs, mod.kept)
        end
    end
    if uk then
        if U.ButtonCyr(mod.b) then mod.b:SetText(M.UK) end
    else
        mod.b:SetText(M.EN)
        U.ButtonBack(mod.b)                                        -- direct, as a module's own font code does
    end
end

local function Command(arg)
    arg = (arg or ""):lower()
    if arg == "on" then mod.on = true Words(true) elseif arg == "off" then mod.on = false Words(false) end
end

local function Key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    Pump(0.4)                                                      -- UADD/Original.lua switches once held a while
end
local function Uadd(msg) return H.call("/uadd " .. msg, SlashCmdList.UADD, msg) end
local function Cyr(fs) return UADD.IsCyrFont((fs:GetFont())) end
local function Font(fs) local p, s = fs:GetFont() return tostring(p) .. " " .. tostring(s) .. " " .. Name(fs:GetFontObject()) end

-- Ours on: Ukrainian in our font on all three, every state of the button in ours.
local function Ours(bad, what)
    Bad(bad, mod.obj:GetText() == M.UK and Cyr(mod.obj), what .. ": object label not Ukrainian in ours: " .. Font(mod.obj))
    Bad(bad, mod.hand:GetText() == M.UK and Cyr(mod.hand), what .. ": hand-set label not Ukrainian in ours: " .. Font(mod.hand))
    Bad(bad, mod.bfs:GetText() == M.UK and UADD.ButtonCyr(mod.b, true) == true, what .. ": button not Ukrainian in ours")
end
-- Its own: the English in the object, the file and size set by hand, the button's own state objects.
local function Own(bad, what)
    Bad(bad, mod.obj:GetText() == M.EN and mod.obj:GetFontObject() == GameFontNormal and not Cyr(mod.obj),
        what .. ": object label not English in GameFontNormal: " .. Font(mod.obj))
    local p, s = mod.hand:GetFont()
    Bad(bad, mod.hand:GetText() == M.EN and p == FRIZ and s == 13, what .. ": hand-set label not its file at 13: " .. Font(mod.hand))
    Bad(bad, mod.bfs:GetText() == M.EN and Same(Objects(mod.b), mod.own), what .. ": button not its own state objects")
end

function M.hold()
    local U, bad = UADD, {}
    local f = CreateFrame("Frame", "FlowHold", UIParent)
    f:Show()
    mod.obj = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    mod.hand = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    mod.hand:SetFont(FRIZ, 13, "")
    mod.b = CreateFrame("Button", "FlowHoldBtn", f, "UIPanelButtonTemplate")
    mod.b:SetSize(120, 22)
    mod.b:Show()
    mod.bfs, mod.own = mod.b:GetFontString(), Objects(mod.b)
    mod.obj:SetText(M.EN)
    mod.hand:SetText(M.EN)
    mod.b:SetText(M.EN)
    U.RegisterModule("flowhold", { title = "FlowHold", Command = Command })
    U.OnOriginal(function(show) if mod.on then Words(not show) end end, "flowhold")

    Uadd("flowhold on")
    Ours(bad, "on")
    local rec = mod.kept[mod.obj]
    Bad(bad, type(rec) == "table" and rec.object == GameFontNormal, "on: the record is not GameFontNormal")

    -- Held: only the text changes. The English in our font, the records kept (nothing to save again on release).
    Key(true)
    Bad(bad, U.originalShown == true, "the hold key did not switch")
    Bad(bad, mod.obj:GetText() == M.EN and Cyr(mod.obj), "held: object label not English in ours: " .. Font(mod.obj))
    Bad(bad, mod.hand:GetText() == M.EN and Cyr(mod.hand), "held: hand-set label not English in ours: " .. Font(mod.hand))
    Bad(bad, mod.bfs:GetText() == M.EN and U.ButtonCyr(mod.b, true) == true, "held: the button lost our state copies")
    Bad(bad, mod.kept[mod.obj] == rec and mod.kept[mod.hand] ~= nil, "held: a record was dropped")
    Key(false)
    Ours(bad, "released")
    Bad(bad, mod.kept[mod.obj] == rec and not U.IsCyrFont(rec.path), "released: the record is not its own (lesson 32)")

    -- Off while held (the slash command): each label its own font.
    Key(true)
    Uadd("flowhold off")
    Own(bad, "off while held")
    Key(false)
    Own(bad, "off, released")

    -- Off for errors while held (Safe.lua, one frame later).
    Uadd("flowhold on")
    Ours(bad, "on again")
    Key(true)
    U.TurnOff("flowhold", "flow")
    Pump(0.1)
    Own(bad, "off for errors while held")
    Key(false)

    -- A box guard give-up while held (its module's English callback): its own font, and English after release too.
    Uadd("flowhold on")
    U.BoxWatch(mod.obj, function(fs) fs:SetText(M.EN) U.CyrUnfix(fs, mod.kept) end)
    Key(true)
    U.BoxGiveUp(mod.obj)
    Bad(bad, mod.obj:GetFontObject() == GameFontNormal and not Cyr(mod.obj), "give-up while held: not its own: " .. Font(mod.obj))
    Key(false)
    Bad(bad, mod.obj:GetText() == M.EN and not Cyr(mod.obj), "give-up, released: not English in its own: " .. Font(mod.obj))
    Uadd("flowhold off")
    f:Hide()

    -- A tooltip line, given back by a module's own OnTooltipCleared with a plain U.FontBack (as most modules do):
    -- held, the shown line keeps ours; cleared while held, its own object comes back (lesson 18, FontObject.lua).
    local tip = CreateFrame("GameTooltip", "FlowHoldTip", UIParent)
    local line = tip:CreateFontString("FlowHoldTipTextLeft1", "ARTWORK", rawget(_G, "GameTooltipText") and "GameTooltipText" or "GameFontNormal")
    local live, own = true, line:GetFontObject()
    tip:SetOwner(UIParent, "ANCHOR_NONE")
    tip:AddLine(M.EN)
    line:SetText(M.EN)
    local was = U.SaveFont(line)
    Bad(bad, U.CyrOnLocked(line) == true, "tooltip: our object did not take")
    line:SetText(M.UK)
    tip:HookScript("OnTooltipCleared", function() if live then pcall(U.FontBack, line, was) end end)
    Key(true)
    line:SetText(M.EN)
    U.FontBack(line, was)
    Bad(bad, Cyr(line), "tooltip held: the shown line lost ours: " .. Font(line))
    tip:ClearLines()
    Bad(bad, line:GetFontObject() == own and not Cyr(line), "tooltip cleared while held: not its own object: " .. Font(line))
    Key(false)
    live = false
    return bad
end
