-- Harness stand-in for the Ukrainian addon Quillshade (not the addon, none of its code), in the shape its 1.5.0 has for
-- OneForAll: at login, while QuillshadeDB.mod_ofa is not false, it hooks each label's SetText and writes its own
-- Ukrainian over the English in that call; it wraps the addon's chat line; it writes over a tooltip's lines as they are
-- added. Its own switch gives the English back. `writes` counts what it wrote, `calls` each SetText it met.
local Q = { on = true, writes = 0, calls = 0, labels = {} }
QuillshadeStandIn = Q
local S = OneForAllStandIn

local WORDS = {}
for key, en in pairs(S and S.T or {}) do WORDS[en] = "Перо: " .. key end
Q.WORDS = WORDS

local busy = false
local function Apply(fs)
    if busy then return end
    local en = fs:GetText()
    local uk = Q.on and en and WORDS[en]
    if not uk then return end
    Q.labels[fs] = en
    Q.writes = Q.writes + 1
    busy = true
    fs:SetText(uk)
    busy = false
end

local function Attach(fs)
    hooksecurefunc(fs, "SetText", function(self) Q.calls = Q.calls + 1 Apply(self) end)
    Apply(fs)
end

function Q.Switch(on)                              -- its UA / EN button
    Q.on = on
    for fs, en in pairs(Q.labels) do
        if on then Apply(fs) else busy = true fs:SetText(en) busy = false end
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    if QuillshadeOld then return end               -- the flow's older version, with no OneForAll part
    if not S or (type(QuillshadeDB) == "table" and QuillshadeDB.mod_ofa == false) then return end
    Q.installed = true
    S.Build()
    for _, fs in ipairs({ S.title, S.tab.fs, S.button }) do Attach(fs) end
    local msg = OneForAll.Msg
    OneForAll.Msg = function(text) return msg(Q.on and WORDS[text] or text) end
    hooksecurefunc(GameTooltip, "AddLine", function() Apply(GameTooltipTextLeft1) end)
end)
