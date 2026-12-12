-- Step 12 of flow_bw.py: the options window's gates. (a) the call-stack gate: while a window of ours is open, a widget
-- another addon's file fills (a pooled one that was ours before) stays English; BigWigs_Options' own file's is ours
-- (the stand-in's debugstack names the file that calls, as the client does: "AddOns/<folder>/<file>"). (b) a newer
-- AceGUI loaded in place after our hooks (what AceConfigDialog minor 94 or another addon's copy does) replaces the
-- library's functions: that addon's ADDON_LOADED puts our hooks back (no sync), and a window opened after it shows ours.
-- No English of BigWigs here: the stand-in's texts are read from BigWigsStandIn.T.
local H = HARNESS
local M = H.bw
local R, h = M.R, M.h
local Res, Show, CyrFont, Seen, UK = h.Res, h.Show, h.CyrFont, h.Seen, h.UK

local OTHER = [[
local g = LibStub("AceGUI-3.0"):Create(WIBBLE_KIND)
g:SetLabel(WIBBLE_TEXT)
WIBBLE_OUT = g
]]

local OTHER_GROUP = [[
local A = LibStub("AceGUI-3.0")
local g = A:Create("SimpleGroup")
local c = A:Create("CheckBox")
c:SetLabel(WIBBLE_TEXT)
g:AddChild(c)
WIBBLE_OUT, WIBBLE_GRP = c, g
]]

-- Another addon's file ("Wibble") fills a widget of the shared pool.
local function Other(kind, text)
    WIBBLE_KIND, WIBBLE_TEXT, WIBBLE_OUT = kind, text, nil
    H.runFile("Wibble", "Wibble.lua", OTHER)
    local g = WIBBLE_OUT
    WIBBLE_KIND, WIBBLE_TEXT, WIBBLE_OUT = nil, nil, nil
    return g
end

R[12] = function()
    local out = {}
    local S, ns = M.S, M.ns
    local G = ns.Gui
    if not H.bwUpgrade or not S.AceGUI then return Res(out, "the options gates", nil, "SKIP: the pinned BigWigs_Options libraries are not installed") end
    local AceGUI = S.AceGUI
    local up = H.bwUpgrade
    Res(out, "the hooks are on after BigWigs_Options loaded: Create, Release, SetFocus, SetLayout", G.Installed() and G.Hooked("Create")
        and G.Hooked("Release") and G.Hooked("SetFocus") and G.Hooked("SetLayout"), "")
    -- (a) the stack gate
    M.build()
    local o = S.OpenOptions()
    M.wait(0.4)
    local base = G.StackAsks()
    local mine = AceGUI:Create("CheckBox")                   -- a pooled widget, to be ours once, then given back
    S.AceGUI:Release(mine)
    local w = Other("CheckBox", S.T.button)
    M.wait(0.3)
    Res(out, "a window of ours is open: a pooled widget another addon's file fills stays English, in its own font",
        w and Seen(w.text) == S.T.button and not CyrFont(w.text), tostring(w and Seen(w.text)))
    Res(out, "the gate read the call stack", G.StackAsks() > base, tostring(G.StackAsks() - base))
    AceGUI:Release(w)
    S.BossTab(o.tabs.children[1], S.BOSS, S.SPELLS[1])       -- BigWigs_Options' own file fills widgets of the same pool
    M.wait(0.3)
    Res(out, "while BigWigs_Options' own file fills a widget it is ours", S.boss and Seen(S.boss.btn.text) == UK.button
        and CyrFont(S.boss.btn.text), tostring(S.boss and Seen(S.boss.btn.text)))
    S.CloseOptions()
    M.wait(0.2)
    WIBBLE_TEXT, WIBBLE_OUT, WIBBLE_GRP = S.T.button, nil, nil     -- a group of ours given back, reused by another addon
    H.runFile("Wibble", "Wibble.lua", OTHER_GROUP)
    local c2, g2 = WIBBLE_OUT, WIBBLE_GRP
    WIBBLE_TEXT, WIBBLE_OUT, WIBBLE_GRP = nil, nil, nil
    M.wait(0.3)
    Res(out, "a group given back to the pool comes out another addon's: its widgets stay English", c2 and Seen(c2.text) == S.T.button
        and not CyrFont(c2.text), tostring(c2 and Seen(c2.text)))
    if g2 then AceGUI:Release(g2) end
    -- (b) a newer AceGUI in place
    local was, live = AceGUI.Create, G.Live()
    local loaded = up()                                      -- another addon's files: its newer AceGUI, no sync after it
    local lost = not G.Live()
    Res(out, "a newer AceGUI loaded in place replaced the library's functions (our hooks gone from them)", live and loaded
        and AceGUI.Create ~= was and lost, tostring(loaded) .. " live before " .. tostring(live))
    H.fire("ADDON_LOADED", "Wibble")                         -- that addon's load ends: no hold key, no on/off
    Res(out, "at that addon's load the hooks are on the new functions at once (no sync)", G.Live(), "")
    local o2 = S.OpenOptions()
    M.wait(0.4)
    local title = Seen(o2.frame.titletext)
    local tab = o2.tabs.tabs and o2.tabs.tabs[1] and Seen(o2.tabs.tabs[1].text)
    Res(out, "a window opened on the new AceGUI shows ours (title, tab)", title == UK.winTitle and tab == UK.tab1 and CyrFont(o2.frame.titletext),
        Show({ title, tab }))
    local w2 = Other("CheckBox", S.T.button)
    M.wait(0.3)
    Res(out, "and the gate still holds there", w2 and Seen(w2.text) == S.T.button, tostring(w2 and Seen(w2.text)))
    AceGUI:Release(w2)
    S.CloseOptions()
    M.wait(0.2)
    Res(out, "no mixed line, no Cyrillic in a Latin font", #h.Drawn() == 0, table.concat(h.Drawn(), "; "))
    return out
end
