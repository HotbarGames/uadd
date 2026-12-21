-- Harness stand-in for BigWigs_Options. The libraries (AceGUI-3.0, AceConfigRegistry-3.0, AceConfigDialog-3.0) are
-- the real ones from the pinned BigWigs_Options, loaded by flow_bw.py before this file (as its TOC does); this file
-- builds the windows the way Options.lua does, with made-up English:
--   S.OpenOptions()   AceGUI Frame (title, status) + TabGroup with four tabs; the Options tab is an AceConfigDialog
--                     app "BigWigs" (toggles); the boss tab is built by hand (Heading, CheckBox whose label is a SPELL
--                     = a game name, a role prefix glued to it, a description label, a button)
--                     A fifth tab "tree" is the real Options tab's shape: a SimpleGroup whose type is changed (so
--                     AceConfigDialog makes a ScrollFrame), app "BigWigsTree" opened in it: a tree, its general page
--                     (toggles), a plugin page named with an icon before its word and tabs of its own (toggles, a button,
--                     a description, a toggle with no word of ours), 13 to 17 frames down (lesson 2: the depth).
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
    tab5 = "Plonk tree", treeGen = "Plonk general", treeOpt = "Deep plonk toggle", treePage = "Wibble page",
    subTab1 = "Plonk subtab", subTab2 = "Wobble subtab", deepOpt = "Deepest plonk toggle", deepBtn = "Deep plonk button",
    deepDesc = "Plonks deep down the page.", noWord = "Unworded plonk toggle",
}
O.ICON = "|TInterface\\AddOns\\BigWigs\\Media\\Icons\\Menus\\Bars:20|t "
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

-- The real Options tab: its tree app (Options.lua registers "BigWigs" with a "general" group and the plugins' groups).
ACR:RegisterOptionsTable("BigWigsTree", {
    type = "group", name = O.tab5, childGroups = "tree",
    get = function(i) return state[i[#i]] end, set = function(i, v) state[i[#i]] = v end,
    args = {
        general = { type = "group", name = O.treeGen, order = 0, args = {
            gopt = { type = "toggle", name = O.treeOpt, order = 1 },
        } },
        page = { type = "group", name = O.ICON .. O.treePage, order = 1, childGroups = "tab", args = {
            sub1 = { type = "group", name = O.subTab1, order = 1, args = {
                dopt = { type = "toggle", name = O.deepOpt, order = 1 },
                dbtn = { type = "execute", name = O.deepBtn, order = 2, func = function() end },
                ddesc = { type = "description", name = O.deepDesc, order = 3 },
                nword = { type = "toggle", name = O.noWord, order = 4 },
            } },
            sub2 = { type = "group", name = O.subTab2, order = 2, args = {
                dopt2 = { type = "toggle", name = O.deepOpt, order = 1 },
            } },
        } },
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

-- The dungeon tab (LittleWigs): a boss module's row (its displayName alone: a game name, as the tree shows it) and its
-- options, each a CheckBox with the option's name and description (getDefaultToggleOption).
function S.DungeonTab(container, mod)
    container:ReleaseChildren()
    local w = { row = AceGUI:Create("Label") }
    w.row:SetText(mod.displayName) container:AddChild(w.row)
    for _, key in ipairs(mod.options) do w[key] = Box(container, mod:Option(key)) end
    S.dungeon = w
    return w
end

-- A boss page's ability rows as its getDefaultToggleOption builds them: the label is the ability's name, with its short
-- name in a colour in brackets when it has one; its role icons sit after the label, placed once at the label's width + 5
-- (not added to a container: given back on the row's release). And a description as its options table glues it
-- ("  " .. a slash command's line).
function S.AbilityRows(container, labels)
    container:ReleaseChildren()
    local rows = {}
    for i, label in ipairs(labels) do
        local check = AceGUI:Create("CheckBox")
        check:SetLabel(label)
        check:SetRelativeWidth(0.85)
        local icon = AceGUI:Create("Icon")
        icon:SetWidth(16) icon:SetImageSize(16, 16)
        icon.frame:SetParent(check.frame) icon.frame:Show()
        icon:SetPoint("LEFT", check.text, "LEFT", check.text:GetStringWidth() + 5, 0)
        check:SetUserData("icons", { icon })
        check:SetCallback("OnRelease", function(widget) for _, w in next, widget:GetUserData("icons") do w:Release() end end)
        container:AddChild(check)
        rows[i] = check
    end
    S.rows = rows
    return rows
end
function S.Line(container, text)
    local l = AceGUI:Create("Label") l:SetText(text) l:SetFullWidth(true) container:AddChild(l)
    return l
end

-- A dropdown whose list holds names the player typed (a profile named like a spell), its list opened as the player
-- does it (the widget's own toggle: Open, then AceGUI:SetFocus).
function S.Dropdown(container, list)
    local d = AceGUI:Create("Dropdown") d:SetLabel(O.button) d:SetList(list) container:AddChild(d)
    d.button:GetScript("OnClick")(d.button)
    S.dd = d
    return d
end

-- The boss select of a raid or dungeon tab (onZoneShow): BossDropdownGroup is AceGUI's DropdownGroup whose list is each
-- boss module's displayName by its key (moduleName), in an order, the first picked; the group picked is reported by key
-- (S.picked). Its list opened as the player does it.
function S.BossSelect(container, list, order)
    local g = AceGUI:Create("DropdownGroup")
    g:SetLayout("Flow") g:SetFullWidth(true)
    g:SetCallback("OnGroupSelected", function(_, _, key) S.picked = key end)
    g:SetGroupList(list, order) container:AddChild(g) g:SetGroup(order[1])
    local d = g.dropdown
    d.button:GetScript("OnClick")(d.button)
    S.bossSelect = g
    return g
end

function S.OpenOptions()
    if S.opt then return S.opt end
    local f = AceGUI:Create("Frame")
    f:SetTitle(O.winTitle) f:SetStatusText(O.status) f:SetWidth(858) f:SetHeight(660) f:SetLayout("Fill")
    local tabs = AceGUI:Create("TabGroup")
    tabs:SetLayout("Fill")
    tabs:SetTabs({ { value = "options", text = O.tab1 }, { value = "tools", text = O.tab2 },
        { value = "raid", text = O.tab3 }, { value = "dungeon", text = O.tab4 }, { value = "tree", text = O.tab5 } })
    tabs:SetCallback("OnGroupSelected", function(widget, _, group)
        widget:ReleaseChildren()
        if group == "tree" then
            local g = AceGUI:Create("SimpleGroup")
            g.type = "BigWigsOptions"                    -- as Options.lua: AceConfigDialog makes a ScrollFrame in it
            g:SetFullHeight(true) g:SetFullWidth(true)
            ACD:Open("BigWigsTree", g)
            widget:AddChild(g)
            S.tree = g
        elseif group == "options" then
            local g = AceGUI:Create("SimpleGroup") g:SetLayout("Flow") g:SetFullWidth(true) widget:AddChild(g)
            ACD:Open("BigWigs", g)
        elseif group == "raid" then
            local g = AceGUI:Create("SimpleGroup") g:SetLayout("List") g:SetFullWidth(true) widget:AddChild(g)
            S.BossTab(g, S.BOSS, S.SPELLS[1])
        elseif group == "dungeon" and S.lw then
            local g = AceGUI:Create("SimpleGroup") g:SetLayout("List") g:SetFullWidth(true) widget:AddChild(g)
            S.DungeonTab(g, S.lw)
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
