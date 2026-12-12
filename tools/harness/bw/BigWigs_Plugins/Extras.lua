-- Harness stand-in: Pull, Break (message + bar, stopped by the English word), a custom bar (the player's own text),
-- InfoBox (a nameless frame, title and rows), the sends (SAY text built from the pack's English, never read from a
-- drawn text) and the core prints made in an instance.
local S = BigWigsStandIn
local function FS(parent, name, size, flags, text, tpl)   -- made here, so this file is on the stack (as in BigWigs)
    return S.Setup(parent:CreateFontString(name, "OVERLAY", tpl or "GameFontNormal"), size, flags, text)
end
local T = S.T
local core = S.core

-- Pull: a message and a bar; /pull 0 stops the bar by the English word and prints.
function S.PullStart(n, who)
    S.Message(T.pullIn:format(n))
    S.Bars:Start(T.pullBar)
end
function S.PullStop(who)
    local ok = S.Bars:Stop(T.pullBar)           -- found by the English L word, read back from the drawn label
    core:Print(T.pullStopped:format(who or S.NAME))
    return ok
end
function S.BreakStart(minutes)
    S.Message(T.breakIn:format(minutes))
    S.Bars:Start(T.breakBar)
end
function S.BreakStop()
    local ok = S.Bars:Stop(T.breakBar)
    S.Message(T.breakOver)
    return ok
end

-- A custom bar a player typed: the label is "nick: text", sent to the group as the player wrote it.
S.sentAddon = {}
function S.CustomBar(nick, text)
    S.Bars:Start(nick .. ": " .. text)
    local msg = ("\t1\tU\t%d\t%s"):format(20, text)
    S.sentAddon[#S.sentAddon + 1] = msg
    return nick .. ": " .. text
end

-- A boss warning built from the pack's English, sent as SAY: never read back from a drawn text.
function S.SaySend(spell)
    local msg = T.sayOut:format(spell)
    SendChatMessage(msg, "SAY")
    return msg
end

-- InfoBox: a nameless frame with a header and key/value rows.
function S.InfoShow(valueText)
    if not S.info then
        local f = CreateFrame("Frame", nil, UIParent)
        f:SetSize(200, 80) f:SetPoint("RIGHT", UIParent, "RIGHT", -20, 0)
        S.info = { frame = f }
        S.info.title = FS(f, nil, 12, "", nil, "GameFontNormal")
        S.info.key = FS(f, nil, 12, "", nil, "GameFontNormal")
        S.info.value = FS(f, nil, 12, "", nil, "GameFontNormal")
        S.info.title:SetPoint("TOP") S.info.key:SetPoint("LEFT") S.info.value:SetPoint("RIGHT")
    end
    S.info.title:SetText(T.info)
    S.info.key:SetText(T.infoKey)
    S.info.value:SetText(valueText or "5")
    S.info.frame:Show()
    return S.info
end

S.InfoShow() S.info.frame:Hide()                       -- its frames are made in the plugin chunk, as the InfoBox does

-- Prints inside an instance: the core's own path (print at call time), then the Loader's captured one.
function S.PrintIn(instance, text, viaLoader)
    local was = IsInInstance
    IsInInstance = function() return instance and true or false, instance and "raid" or "none" end
    local n = #HARNESS.chat
    if viaLoader then S.sysprint(text) else S.core:Print(text) end
    IsInInstance = was
    return HARNESS.chat[n + 1]
end
