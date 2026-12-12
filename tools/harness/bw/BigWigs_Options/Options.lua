-- Harness stand-in for BigWigs_Options. The libraries (AceGUI-3.0, AceConfigRegistry-3.0, AceConfigDialog-3.0) are
-- the real ones from the pinned BigWigs_Options, loaded by flow_bw.py before this file (as its TOC does); this file
-- builds the windows the way Options.lua does, with made-up English:
--   S.OpenOptions()   AceGUI Frame (title, status) + TabGroup with four tabs; the Options tab is an AceConfigDialog
--                     app "BigWigs" (toggles); the boss tab is built by hand (Heading, CheckBox whose label is a SPELL
--                     = a game name, a role prefix glued to it, a description label, a button)
--   S.OpenShare()     a share window: Frame, EditBox with an import string (stays English), an export Button
--   S.CloseOptions()  releases every widget back to AceGUI's pool
local S = BigWigsStandIn
local AceGUI = LibStub("AceGUI-3.0")
local ACR = LibStub("AceConfigRegistry-3.0")
local ACD = LibStub("AceConfigDialog-3.0")
S.AceGUI, S.ACD, S.ACR = AceGUI, ACD, ACR

local O = {
    winTitle = "Wobbly plonk board", status = "Plonk status ready", tab1 = "Plonk options", tab2 = "Plonk tools",
    tab3 = "Raid wibbles", tab4 = "Dungeon wibbles", opt1 = "Plonk the wibbles", opt1d = "Makes the wibbles plonk.",
    opt2 = "Wobble volume", opt2d = "How much the gizmo wobbles.", bossHead = "Wibbles of %s", rolePre = "Plonker - %s",
    spellDesc = "Plonks the nearest gizmo for a while.", button = "Plonk all", shareTitle = "Plonk sharing",
    shareHint = "Paste the plonk string here", exportBtn = "Plonk export", importStr = "WIBBLE1:abc123",
}
S.O = O
for k, v in pairs(O) do S.T[k] = v end

local state = { toggle = true, range = 5 }
ACR:RegisterOptionsTable("BigWigs", {
    type = "group", name = O.tab1,
    args = {
        one = { type = "toggle", name = O.opt1, desc = O.opt1d, order = 1,
            get = function() return state.toggle end, set = function(_, v) state.toggle = v end },
        two = { type = "range", name = O.opt2, desc = O.opt2d, order = 2, min = 1, max = 10,
            get = function() return state.range end, set = function(_, v) state.range = v end },
    },
})

local function Heading(parent, text)
    local h = AceGUI:Create("Heading") h:SetText(text) h:SetFullWidth(true) parent:AddChild(h) return h
end
local function Box(parent, label, desc)
    local c = AceGUI:Create("CheckBox") c:SetLabel(label) if desc then c:SetDescription(desc) end c:SetFullWidth(true)
    parent:AddChild(c) return c
end

-- The boss tab (onTabGroupSelected): built by hand each time the tab is picked.
function S.BossTab(container, boss, spell)
    container:ReleaseChildren()
    local w = { head = Heading(container, O.bossHead:format(boss)) }
    w.spell = Box(container, spell, O.spellDesc)                    -- the label IS a spell name: a game name
    w.role = Box(container, O.rolePre:format(spell), nil)           -- a role prefix glued to the spell name
    w.btn = AceGUI:Create("Button") w.btn:SetText(O.button) container:AddChild(w.btn)
    w.desc = AceGUI:Create("Label") w.desc:SetText(O.spellDesc) container:AddChild(w.desc)
    S.boss = w
    return w
end

-- A dropdown whose list holds names the player typed (a profile named like a spell), its list opened as the player
-- does it (the widget's own toggle: Open, then AceGUI:SetFocus).
function S.Dropdown(container, list)
    local d = AceGUI:Create("Dropdown") d:SetLabel(O.button) d:SetList(list) container:AddChild(d)
    d.button:GetScript("OnClick")(d.button)
    S.dd = d
    return d
end

function S.OpenOptions()
    if S.opt then return S.opt end
    local f = AceGUI:Create("Frame")
    f:SetTitle(O.winTitle) f:SetStatusText(O.status) f:SetWidth(858) f:SetHeight(660) f:SetLayout("Fill")
    local tabs = AceGUI:Create("TabGroup")
    tabs:SetLayout("Fill")
    tabs:SetTabs({ { value = "options", text = O.tab1 }, { value = "tools", text = O.tab2 },
        { value = "raid", text = O.tab3 }, { value = "dungeon", text = O.tab4 } })
    tabs:SetCallback("OnGroupSelected", function(widget, _, group)
        widget:ReleaseChildren()
        if group == "options" then
            local g = AceGUI:Create("SimpleGroup") g:SetLayout("Flow") g:SetFullWidth(true) widget:AddChild(g)
            ACD:Open("BigWigs", g)
        elseif group == "raid" then
            local g = AceGUI:Create("SimpleGroup") g:SetLayout("List") g:SetFullWidth(true) widget:AddChild(g)
            S.BossTab(g, S.BOSS, S.SPELLS[1])
        end
    end)
    f:AddChild(tabs)
    S.opt = { frame = f, tabs = tabs }
    tabs:SelectTab("options")
    return S.opt
end
function S.SelectTab(name) S.OpenOptions().tabs:SelectTab(name) end

function S.OpenShare()
    if S.share then return S.share end
    local f = AceGUI:Create("Frame")
    f:SetTitle(O.shareTitle) f:SetWidth(500) f:SetHeight(300) f:SetLayout("List")
    local e = AceGUI:Create("EditBox") e:SetLabel(O.shareHint) e:SetText(O.importStr) e:SetFullWidth(true) f:AddChild(e)
    local b = AceGUI:Create("Button") b:SetText(O.exportBtn) f:AddChild(b)
    S.share = { frame = f, edit = e, btn = b }
    return S.share
end

function S.CloseOptions()
    for _, k in ipairs({ "opt", "share" }) do
        if S[k] then AceGUI:Release(S[k].frame) S[k] = nil end
    end
    S.boss = nil
end
