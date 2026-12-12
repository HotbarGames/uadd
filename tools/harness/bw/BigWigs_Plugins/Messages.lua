-- Harness stand-in for the Messages plugin: four slot font strings and an emphasized one (nameless frames), the
-- BigWigs_Message handler that the Loader dispatches BY NAME, the emphasized text through upper(), the chat copy
-- (AddMessage of a chat frame) and updateProfile, which sets every font again (lesson 83).
local S = BigWigsStandIn
local function FS(parent, name, size, flags, text, tpl)   -- made here, so this file is on the stack (as in BigWigs)
    return S.Setup(parent:CreateFontString(name, "OVERLAY", tpl or "GameFontNormal"), size, flags, text)
end
local plugin = BigWigs:NewPlugin("Messages")
S.Messages = plugin
plugin.db = { emphUppercase = true, chat = true }
local FACE = S.FACE

local function Build()
    if plugin.slots then return end
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(512, 80) f:SetPoint("CENTER", UIParent, "CENTER", 0, 200)
    plugin.slots, plugin.frame = {}, f
    for i = 1, 4 do
        plugin.slots[i] = FS(f, nil, 20, "OUTLINE")
        plugin.slots[i]:SetPoint("TOP", f, "TOP", 0, -22 * i)
    end
    local e = CreateFrame("Frame", nil, UIParent)
    e:SetSize(512, 60) e:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
    plugin.emph, plugin.emphFrame = FS(e, nil, 48, "THICKOUTLINE"), e
    plugin.emph:SetPoint("CENTER")
    -- the config-mode header: a title set once from a locale value
    plugin.header = FS(f, nil, 14, "", S.T.plain)
end

Build()                                               -- made in the plugin's main chunk, as BigWigs does
function plugin:UpdateProfile()                       -- Messages.lua updateProfile: every font again
    Build()
    for i = 1, 4 do plugin.slots[i]:SetFont(FACE, 20, "OUTLINE") S.Orig[plugin.slots[i]] = FACE end
    plugin.emph:SetFont(FACE, 48, "THICKOUTLINE") S.Orig[plugin.emph] = FACE
end

local n = 0
function plugin:BigWigs_Message(event, module, key, text, color, icon, emphasized)
    Build()
    if emphasized and plugin.db.emphUppercase then text = text:upper() end
    if emphasized then
        plugin.emph:SetText(text)
    else
        n = n % 4 + 1
        plugin.slots[n]:SetText(text)
        plugin.last = plugin.slots[n]
    end
    if plugin.db.chat then
        DEFAULT_CHAT_FRAME:AddMessage((icon and ("|T" .. icon .. ":15:15|t") or "") .. text, 1, 1, 1)
    end
end
BigWigsLoader.RegisterMessage(plugin, "BigWigs_Message")  -- the handler's NAME is stored

function S.Message(text, emphasized, icon)
    S.Send("BigWigs_Message", S.mod or { displayName = S.BOSS }, "key", text, "blue", icon, emphasized)
end
function S.OnOptionChange() plugin:UpdateProfile() end
