-- Lua side of flow_questie_gamewords.py: the words, names and dates Questie takes from the game, in its real windows.
-- Uses F.J (flow_questie_journey.lua) and the client's words in wow_helptip.lua.
local H = HARNESS
local F, J = H.flow, H.flow.J
local G = {}
F.GW = G

local function M(name) return QuestieLoader:ImportModule(name) end
local function Cyr(t) return type(t) == "string" and t:find("[\208-\210]") ~= nil end
local function Wait() H.pump(20, nil, 0.05) end

if rawget(_G, "QuestDifficultyColors") == nil then
    QuestDifficultyColors = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 0 } end })
end

-- A quest's goal in ClassicUA's Ukrainian: this game has only UALL Forever, so its answer is made up here
-- (tools/test_classicua.py asks the core's route for real).
G.GOAL = "Жрець просить вас знищити 8 хитких ґаджетів."
function G.Goal(id)
    G.goalWas = G.goalWas or UADD.UALL.QuestGoal
    UADD.UALL.QuestGoal = function(q, en)
        if q == id and type(en) == "string" and #en > 20 then return G.GOAL end
    end
end

-- Each global GameWords.lua names: absent from the harness, or not in the glossary's sense (no word of ours for it).
function G.Unknown()
    local W, out = H.ns.UADD_Questie.GameWords, {}
    for name in pairs(W.GAME) do
        if rawget(_G, name) == nil then out[#out + 1] = name .. " (nil)"
        elseif not W.Pair(name) then out[#out + 1] = name .. " (no word)" end
    end
    table.sort(out)
    return table.concat(out, " ")
end

function G.Source(source) M("QuestieJourney").private.quests.OpenSource(source); Wait() end
function G.Quest(id) M("JourneyWindow").OpenLink("quest", id); Wait() end

local function Each(f, fn)
    if not f:IsVisible() then return end
    fn(f)
    for _, c in ipairs({ f:GetChildren() }) do Each(c, fn) end
end

-- Every shown text of the window, one a line, colour codes and icons cut out.
function G.Texts(root)
    local out = {}
    Each(root or QuestieJourneyFrame, function(f)
        for _, r in ipairs({ f:GetRegions() }) do
            local t = r:GetObjectType() == "FontString" and r:IsVisible() and r:GetText()
            if type(t) == "string" and t ~= "" then
                out[#out + 1] = (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T[^|]*|t", ""):gsub("\n", " / "))
            end
        end
    end)
    return table.concat(out, "\n")
end

-- "Show Map": the label's room (Questie's button minus its icon and gaps) and its width.
function G.Map()
    local wide, room, button
    Each(QuestieJourneyFrame, function(f)
        for _, r in ipairs({ f:GetRegions() }) do
            local t = r:GetObjectType() == "FontString" and r:GetText()
            if t == SHOW_MAP or t == "На карті" then
                wide, button = r:GetStringWidth(), f:GetWidth()
                local now = r:GetText()
                r:GetParent()
                room = button - 48
                G.mapText = now
            end
        end
    end)
    return wide or -1, room or -1
end

-- fn fills GameTooltip, which here keeps its lines on its own labels, as the client's does. Returns the lines.
local function Filled(fn, ...)
    local tip, n = GameTooltip, 0
    local function Line(text)
        n = n + 1
        local name = "GameTooltipTextLeft" .. n
        if not _G[name] then _G[name] = tip:CreateFontString(name, "ARTWORK", "GameTooltipText") end
        _G[name]:SetText(text)
    end
    rawset(tip, "SetText", function(_, text) n = 0; Line(text) end)
    rawset(tip, "AddLine", function(_, text) Line(text) end)
    rawset(tip, "NumLines", function() return n end)
    local ok, err = pcall(fn, ...)
    local out = {}
    for i = 1, n do out[i] = tostring(_G["GameTooltipTextLeft" .. i]:GetText()) end
    rawset(tip, "SetText", nil); rawset(tip, "AddLine", nil); rawset(tip, "NumLines", nil)
    if not ok then error(err, 0) end
    return table.concat(out, "\n")
end
function G.LinkTip(kind, id) return Filled(M("JourneyLinks").FillTooltip, kind, id) end

-- The tooltips of the side tabs, as the mouse meets them.
function G.Tabs()
    local out = {}
    Each(QuestieJourneyFrame, function(f)
        local tab = f:GetObjectType() == "Button" and f:GetParent()           -- a tab's frame, its button inside
        local enter = tab and tab.Icon and tab:GetParent() == QuestieJourneyFrame and f:GetScript("OnEnter")
        if not enter then return end
        out[#out + 1] = Filled(enter, f)
        f:GetScript("OnLeave")(f)
    end)
    return table.concat(out, "\n")
end

-- The button of the tip that shows a hint: Questie's, or the other addon's. Its word, boxes, and its font file.
local function Tip(other)
    for tip in HelpTip.framePool:EnumerateActive() do
        if (tip.parent == J.otherParent) == other then return tip end
    end
end
function G.Hint(other)
    local tip = Tip(other)
    if not tip then return "none", 0, "" end
    local button = tip.OkayButton
    local text, fs = button:GetText(), button:GetFontString()
    local file = fs and (fs:GetFont()) or ""
    return text, fs and H.boxSuspect(fs) and 1 or 0, file      -- a label draws a family's Latin member (lesson 46)
end
-- The tip of Questie's hint is let go, and the pool lends the same frame to another addon.
function G.Lend()
    local tip = Tip(false)
    if not tip then return false, "none" end
    local text = tip.info.text
    HelpTip:Hide(tip.parent, text)
    return Tip(false) == nil, tostring(tip.OkayButton:GetText()), (tip.OkayButton:GetFontString():GetFont())
end

-- A question of Questie's: its two buttons.
function G.Ask(key)
    local frame = M("QuestiePopup").Show(key, nil, nil, { Title = "Wobbly gizmo" })
    G.ask = frame or G.ask
    return G.Answers()
end
function G.Answers()
    local one, two = G.ask.Button1, G.ask.Button2
    local text = tostring(one:GetText()) .. " / " .. tostring(two:GetText())
    local fit = one:GetWidth() >= one:GetFontString():GetStringWidth() and two:GetWidth() >= two:GetFontString():GetStringWidth()
    return text, fit
end

-- Every yes/no question Questie has, asked and put away: how many, those in English, those whose text is a box.
function G.Questions()
    local P, hide = M("QuestiePopup"), "Are you sure you want to hide the quest '%s'?\nIf this quest isn't actually available, please report it to us!"
    local all, en, bad = 0, {}, {}
    for key, d in pairs(P.Dialogs) do
        local frame = d.button1 and P.Show(key, d.text == "%s" and M("l10n")(hide, "Wobbly") or nil, nil, { Title = "Wobbly gizmo" })
        if frame then
            all = all + 1
            if H.boxSuspect(frame.Text) then bad[#bad + 1] = key end
            local text = tostring(frame.Text:GetText())
            if not text:find("[\208-\210]") then en[#en + 1] = key .. ": " .. text end
            frame:Hide()
        end
    end
    return all, table.concat(en, "; "), table.concat(bad, " ")
end

-- OKAY beside a text box of Questie's options (shown while something is typed): its word and font in each state of the
-- button, as the client switches them (wow_button.lua): "word font size", "box" when boxes.lua sees one.
local ok
local function OkButton()
    for key in pairs(H.ctl.Engine().tabs) do
        local canvas = H.ctl.Blizz(key)
        if canvas and not ok then
            H.ctl.Built(canvas)
            for _, control in ipairs(canvas.controls or {}) do ok = ok or rawget(control, "okBtn") end
            if not ok then canvas:Hide() end
        end
    end
    return ok
end
function G.Ok()
    local b = OkButton()
    if not b then return "no button" end
    local out, fs = {}, b:GetFontString()
    local shown, enabled = b:IsShown(), b:IsEnabled()
    b:Show()
    local function Say()
        local file, size = fs:GetFont()
        local o = fs:GetFontObject()
        out[#out + 1] = ("%s %s %d%s"):format(b:GetText(), UADD.IsCyrFont(file) and "ours" or o and o:GetName() or file, size,
            H.boxSuspect(fs) and " box" or "")
    end
    b:Enable() Say()
    H.hover(b) Say()
    H.unhover(b)
    b:Disable() Say()
    b:SetEnabled(enabled)
    b:SetShown(shown)
    return table.concat(out, ", ")
end

-- A dropdown's list as Questie's controls get it; a value that is its own text is a name (a profile called "Close").
function G.Values()
    local out = H.ns.UADD_Questie.GameMenus.Values({ none = NONE, outline = SELF_HIGHLIGHT_MODE_OUTLINE,
        [CLOSE] = CLOSE, sfx = FX_VOLUME, mine = "Wobbly gizmo" })
    return table.concat({ out.none, out.outline, out[CLOSE], out.sfx, out.mine }, " / ")
end

-- ── Lines with a standing, a level, a menu's Cancel (flow_questie_lines.py) ───────────────────
-- Quest `id` asks for a reputation with two factions, at least and below: 68 (Undercity) and one no source names; and
-- the player's level is too low for it. The player has 3,400 with the first one: Friendly, 400 into it.
local GIZMO = 990068
function G.Asks(id)
    local DB, C = M("QuestieDB"), M("QuestieCompat")
    local doable, info = DB.IsDoableVerbose, C.GetFactionInfoByID
    DB.IsDoableVerbose = function(quest, a, b, all)
        if quest ~= id then return doable(quest, a, b, all) end
        if not all then return "too low", false, DB.DoableStates.LEVEL_TOO_LOW end
        return nil, nil, nil, G.asks
    end
    C.GetFactionInfoByID = function(faction)
        if faction == GIZMO then return "Wobbly Gizmo", "", 5, 3000, 9000, 3400 end
        if faction == 68 then return "Undercity", "", 5, 3000, 9000, 3400 end
        return info(faction)
    end
    G.asks = {}
end
-- The page of quest `id`, asking faction `named` or the other one: its two lines, then its status.
function G.Asked(id, named)
    local faction = named and 68 or GIZMO
    G.asks = { { field = "requiredMinRep", value = { faction, 3200 }, isMet = true },
        { field = "requiredMaxRep", value = { faction, 3000 }, isMet = false } }
    G.Quest(363)                                    -- another page between, so this one is built anew
    G.Quest(id)
    return G.Texts()
end
-- The page of the first faction itself (Questie opens its source at a quest that was chosen there before).
function G.Faction()
    local P = M("JourneyPage")
    local set, page = P.SetNodes, nil
    P.SetNodes = function(p, ...) page = p return set(p, ...) end
    G.Source("faction:68")
    J.Refresh()
    P.SetNodes = set
    P.Select(page, { kind = "faction", id = 68 })
    Wait()
    return G.Texts()
end
-- The game's word for the fifth standing: one the glossary does not know, or its own again.
function G.Chummy(on) FACTION_STANDING_LABEL5 = on and "Chummy" or "Friendly" end

-- A menu of Questie's with the game's CANCEL: the entries it gives the client's menu.
function G.Cancel()
    local was, labels = MenuUtil, {}
    MenuUtil = { CreateContextMenu = function(_, generator)
        generator(nil, { CreateButton = function(_, label) labels[#labels + 1] = label return {} end })
    end }
    local function Nothing() end
    local ok, err = pcall(M("QuestieMenuBuilder").Show, { { text = "Wobbly gizmo", func = Nothing }, { text = CANCEL, func = Nothing } })
    MenuUtil = was
    if not ok then error(err, 0) end
    return table.concat(labels, " / ")
end

-- "Show Map" on the page that is open, its English 20 px narrower once it is in our font (as fonts can differ).
-- G.lost counts the times our word was given up there as too wide (U.Lost).
function G.Narrow()
    local lost = UADD.Lost
    G.lost = 0
    UADD.Lost = function(mod, en, ...)
        if en == SHOW_MAP then G.lost = G.lost + 1 end
        return lost(mod, en, ...)
    end
    Each(QuestieJourneyFrame, function(f)
        for _, r in ipairs({ f:GetRegions() }) do
            local t = r:GetObjectType() == "FontString" and r:GetText()
            if (t == SHOW_MAP or t == "На карті") and not rawget(r, "GetStringWidth") then
                local real = r.GetStringWidth
                rawset(r, "GetStringWidth", function(self)
                    return self:GetText() == SHOW_MAP and UADD.IsCyrFont((self:GetFont())) and real(self) - 20 or real(self)
                end)
            end
        end
    end)
end

function G.Globals()
    local out = {}
    for name in pairs(H.ns.UADD_Questie.GameWords.GAME) do
        if Cyr(rawget(_G, name)) then out[#out + 1] = name end
    end
    return table.concat(out, " ")
end
