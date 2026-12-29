-- Lua helpers for flow_gq_score.py: a player's score line (UADD_GearQuestForever/Score.lua). Reached from Python as
-- HARNESS.gqsc. Run after flow_gq.lua, before the game starts: right after the stand-in's Stand.lua, the installed
-- addon's own Spec.lua and PlayerScore.lua run (GearQuestScoreFeed, read at test time), on the few functions of its
-- other files they ask. No English of GearQuest here.
local H = HARNESS
local M = { who = {}, sent = {}, custom = nil, avg = 87, spec = "arms", said = {} }
H.gqsc = M

local function Parts(GQ)
    local F = GearQuestScoreFeed
    function GQ.PublicText(v) return type(v) == "string" and v or nil end
    function GQ.AddTooltipLine(tip, text, r, g, b)           -- as its Core.lua (1.6.0): the line may wrap
        if not tip or not tip.AddLine then return end
        if text == nil or text == "" or text == " " then return tip:AddLine(text or " ") end
        tip:AddLine(text, r or 1, g or 1, b or 1, true)
    end
    function GQ:GetEffectiveClass() return "WARRIOR" end
    function GQ:GetEffectiveSpec() return M.spec end
    function GQ:GetEffectiveLevel() return 30 end
    -- A custom spec: its base spec, and the name its player wrote.
    GQ.Custom = { BaseOf = function(_, id) return M.custom and id == M.custom.id and M.custom.base or nil end,
                  Option = function() return M.custom end }
    GQ.Spec = nil
    for _, f in ipairs({ "Spec.lua", "PlayerScore.lua" }) do
        assert(loadstring(F[f], "@AddOns/GearQuestForever/" .. f))("GearQuestForever", GQ)
    end
    function GQ.Spec:GetDisplaySpec() return M.spec end
    local PS = GQ.PlayerScore
    M.fns = { PS.AddToTooltip, PS.UpdateStatsLine, PS.UpdateInspectLine }
end

local runFile = H.runFile
function H.runFile(addon, path, code)
    local r = { runFile(addon, path, code) }
    if addon == "GearQuestForever" and path:find("Stand.lua", 1, true) then Parts(GearQuest) end
    -- One of its spec labels with a word in our own data, so Locale.lua makes that label ours in its lists too.
    if addon == "UADD_GearQuestForever" and path == "Locale.lua" then
        H.ns[addon].AL["L." .. UADD.Hash(M.label[1])] = M.label[2]
    end
    return unpack(r)
end

-- The game's parts: the unit under the mouse, the messages sent, the character and inspect windows.
C_ChatInfo.SendAddonMessage = function(_, text, _, to) M.sent[#M.sent + 1] = tostring(to) .. ": " .. text end
UnitGUID = function(u) return u == "mouseover" and M.guid or u == "player" and "Player-1-00000001" or nil end
GetUnitName = function(u)
    if u == "mouseover" or u == "target" then return M.name end
    return u == "player" and "Me Myself" or nil
end
local function Frame(name, parent)
    local f = CreateFrame("Frame", name, parent or UIParent)
    f:SetSize(230, 300)
    f:SetPoint("CENTER")
    return f
end
Frame("CharacterStatsPaneScrollBox").ScrollBox = Frame(nil, CharacterStatsPaneScrollBox)
Frame("InspectFrame").unit = "target"
Frame("InspectPaperDollFrame", InspectFrame)
Frame("InspectModelFrame", InspectPaperDollFrame)
CharacterStatsPaneScrollBox:Hide()
InspectFrame:Hide()

-- The client's AddLine puts the text into the tooltip's own line (its size comes with Show).
function GameTooltip:AddLine(text, r, g, b)
    self.__lines = (self.__lines or 0) + 1
    local fs = _G["GameTooltipTextLeft" .. self.__lines]
    fs:SetText(text)
    fs:SetTextColor(r or 1, g or 1, b or 1)
end
local show = GameTooltip.Show
M.shows = 0
function GameTooltip:Show(...) M.shows = M.shows + 1; return show(self, ...) end

local function PS() return GearQuest.PlayerScore end

-- The source route, made up (UADD.UALL.Text): a word of the sources, or their own answer.
function M.say(en, uk) M.said[en] = uk end
function M.stub()
    local own = UADD.UALL.Text
    UADD.UALL.Text = function(en, ...) if M.said[en] then return M.said[en] end return own(en, ...) end
end

-- Another player's answer comes (as its CHAT_MSG_ADDON handler gives it on).
function M.answer(name, payload) PS():OnAddonMessage(payload, name) end
-- The mouse over that player: the tooltip's own line, then GearQuest's (as its tooltip post call).
function M.hover(name)
    M.name, M.guid = name, "Player-1-" .. name
    GameTooltip:SetOwner(UIParent)
    for i = 1, 8 do _G["GameTooltipTextLeft" .. i]:SetText(nil) end
    GameTooltip:AddLine(name)
    local ok, err = pcall(PS().AddToTooltip, PS(), GameTooltip, { guid = M.guid })
    if not ok then GameTooltip:AddLine("error: " .. tostring(err)) end
    GameTooltip:Show()
    return M.tip()
end
function M.tip()
    local out = {}
    for i = 1, GameTooltip:NumLines() do out[i] = _G["GameTooltipTextLeft" .. i]:GetText() or "" end
    return table.concat(out, "\n")
end
-- Its line in the tooltip gets another text (a tooltip used again), and what is there after.
function M.reuse(text) GameTooltipTextLeft2:SetText(text) end
-- The font of the tooltip's second line and of both rows: file, size, and whether anything set it by hand.
function M.fonts()
    local out = {}
    for _, fs in ipairs({ GameTooltipTextLeft2, M.stats and M.stats.text or nil, M.inspect and M.inspect.text or nil }) do
        local p, s = fs:GetFont()
        out[#out + 1] = ("%s %s %s"):format(tostring(p), tostring(s), tostring(rawget(fs, "__hand")))
    end
    return table.concat(out, ", ")
end

-- Its own score, then both windows open (the character's own row, and the inspected player's).
function M.score(n) GearQuest.PlayerScore:NoteBarScore(n) end
function M.windows(name)
    M.name = name
    CharacterStatsPaneScrollBox:Show()
    InspectFrame:Show()
    M.stats, M.inspect = PS():EnsureStatsRow(), PS():EnsureInspectRow()
    PS():UpdateStatsLine()
    PS():UpdateInspectLine()
end
function M.rows() return (M.stats.text:GetText() or "") .. "\n" .. (M.inspect.text:GetText() or "") end
-- Whose font each row's label has: ours or its own.
function M.faces()
    local function Of(fs) return UADD.IsCyrFont((fs:GetFont())) and "ours" or "own" end
    return Of(M.stats.text) .. " " .. Of(M.inspect.text)
end
function M.close() CharacterStatsPaneScrollBox:Hide() InspectFrame:Hide() GameTooltip:Hide() end
function M.asked()
    M.sent = {}
    PS():OnAddonMessage("Q", "Them")
    return table.concat(M.sent, " / ")
end
function M.pick(spec, id, base, label)
    M.spec = spec
    M.custom = id and { id = id, base = base, label = label } or nil
end
function M.own()
    local P = PS()
    return P.AddToTooltip == M.fns[1] and P.UpdateStatsLine == M.fns[2] and P.UpdateInspectLine == M.fns[3]
end
-- Our part throws: at the spec's word.
function M.boom(on)
    local Sp = H.ns.UADD_GearQuestForever.Specs
    M.word0 = M.word0 or Sp.Word
    Sp.Word = on and function() error("flow: a spec word broke") end or M.word0
end
-- The tooltip line's text is a secret string (lesson 98).
function M.secret(on)
    if on then H.secret = { [GameTooltipTextLeft2:GetText()] = true } end
    H.Secret(on)
end
function M.lastError() return tostring(UADD.lastError) end
