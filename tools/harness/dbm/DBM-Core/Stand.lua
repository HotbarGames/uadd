-- Harness stand-in for Deadly Boss Mods (not the addon): the shapes that matter, made-up English (a few short real
-- names of frames and one real chat prefix; no sentence of the addon).
--   warnings      DBMWarning1-3 font strings (rotated by reading the one before, as it does), DBMSpecialWarning1-2 with
--                 a player's note glued at the end; each font set again by UpdateWarningOptions / UpdateSpecialOptions
--   bars          DBT_Bar_<n> with $parentBarName (the bar id is its English text; frames are reused); Shift+click reads
--                 the BarName back and sends it (SendChatMessage), and a second announce hook reads it back too
--   chat          DBM:AddMsg -> DEFAULT_CHAT_FRAME:AddMessage with its prefix (not print)
--   options       DBM_GUI_OptionsFrame built at the first open: a tab, a tree row (pooled, font object set at each
--                 redraw), a SimpleHTML check box label (set twice), an auto option line with a spell link and a boss
--                 name glued after a line break, a menu row (menu_compositor.lua)
-- S.T the made-up texts by role (the flow reads them); S.Orig each font string's face as the addon set it.
local S = {}
DBM_CoreStandIn = S

S.PREFIX = "|cffff7d0a<|r|cffffd200DBM|r|cffff7d0a>|r "
S.T = {
    warn = "Plonk soon: %s", special = "Dodge now: %s", bar = "Next %s", say = "Gizmo plonked", tip = "Click to plonk a gizmo",
    title = "Wobbly gizmo board", tab = "Plonk tab", tree = "Wobbly boards", check = "Plonk the wibbles",
    menu = "Plonk menu row", optSpell = "Plonk alert for %s", modOn = "Enable plonk for %s", late = "Wobbly late gizmo",
    missing = "Wibble nothing here", note = "my own note",
}
S.SPELLS = { "Quixbolt", "Wobblefire" }              -- the spells the route knows; S.NOSPELL it does not
S.NOSPELL = "Zorpnova"
S.BOSS, S.NOBOSS = "Quixrag", "Zorpgar"
S.NAME = "Quix"
local T = S.T

local FACE, BIG = "Fonts\\FRIZQT__.TTF", "Fonts\\FRIZQT__.TTF"
S.FACE = FACE
S.Orig = setmetatable({}, { __mode = "k" })          -- font string -> the face the addon set
S.sent = {}

local function FS(parent, name, size, flags, text)
    local fs = parent:CreateFontString(name, "OVERLAY", "GameFontNormal")
    fs:SetFont(FACE, size or 12, flags or "")
    S.Orig[fs] = fs:GetFont()
    if text then fs:SetText(text) end
    return fs
end

function S.Link(id, name) return "|cff71d5ff|Hspell:" .. id .. "|h" .. name .. "|h|r" end
function S.Fill(tpl, name) return (tpl:gsub("%%s", function() return name end)) end

-- ── Chat: AddMsg writes to the chat frame (not print) ─────────────────────────────────────────

DBM = { Options = {} }
function DBM:AddMsg(text, prefix)
    local frame = DEFAULT_CHAT_FRAME
    if prefix == false then frame:AddMessage(text, 0.4, 1, 0.4)
    else frame:AddMessage(S.PREFIX .. text, 0.4, 1, 0.4) end
end
function S.Say(text) DBM:AddMsg(text) end

-- ── Warnings ──────────────────────────────────────────────────────────────────────────────────

local function Build()
    if S.warnFrame then return end
    local w = CreateFrame("Frame", "DBMWarning", UIParent)
    w:SetSize(1024, 200) w:SetPoint("CENTER", UIParent, "CENTER", 0, 300)
    S.warnFrame, S.warn = w, {}
    for i = 1, 3 do S.warn[i] = FS(w, "DBMWarning" .. i, 20, "") S.warn[i]:SetPoint("TOP", w, "TOP", 0, -24 * i) end
    w:Show()
    local sp = CreateFrame("Frame", "DBMSpecialWarning", UIParent)
    sp:SetSize(1024, 200) sp:SetPoint("CENTER", UIParent, "CENTER", 0, 150)
    S.specFrame, S.spec = sp, {}
    for i = 1, 2 do S.spec[i] = FS(sp, "DBMSpecialWarning" .. i, 35, "THICKOUTLINE") S.spec[i]:SetPoint("TOP", sp, "TOP", 0, -40 * i) end
    sp:Show()
end

-- AddWarning: the line before is read back and set again, as the rotation does.
function S.Warn(text)
    Build()
    local w = S.warn
    w[3]:SetText(w[2]:GetText() or "")
    w[2]:SetText(w[1]:GetText() or "")
    w[1]:SetText(text)
end
-- AddSpecialWarning: the player's note is glued at the end.
function S.Special(text, note)
    Build()
    local s = S.spec
    s[2]:SetText(s[1]:GetText() or "")
    s[1]:SetText(note and (text .. " (" .. note .. ")") or text)
end
-- A warning as Announce.lua draws it: its template (the spell first, a %%s per player, made-up words) formatted twice,
-- each >name< recoloured (|r, the class colour, the name, |r, the warning colour again; a raid icon before it), the
-- warning colour around it all and its icon at both ends.
S.ICON, S.MARK = "|TInterface\\Icons\\Wobble:0|t", "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0|t"
S.T.target, S.T.tcount, S.T.scount = "%s plonks >%%s<", "%s (%%d) plonks >%%s<", "%s wobbles (%%d)"
S.T.middle, S.T.vmid, S.T.mrun = "Wobble %s plonks now", "%%d wibbles of %s here", "Wobble %s on >%%s< now"
S.T.plain = "%s on %%s - wobble off"                 -- a player the addon does not recolour (no >< marks)
function S.Drawn(tpl, spell, ...)
    local msg = tpl:format(spell):format(...)
    msg = msg:gsub(">(.-)<", function(name)
        return (name == S.NAME and "" or S.MARK) .. "|r|cffc79c6e" .. name .. "|r|cffff0000"
    end)
    return S.ICON .. "|cffff0000" .. msg .. "|r" .. S.ICON
end
function S.WarnAt(tpl, spell, ...) S.Warn(S.Drawn(tpl, spell, ...)) end
function S.UpdateWarningOptions() for i = 1, 3 do S.warn[i]:SetFont(FACE, 20, "") S.Orig[S.warn[i]] = FACE end end
function S.UpdateSpecialOptions() for i = 1, 2 do S.spec[i]:SetFont(BIG, 35, "THICKOUTLINE") S.Orig[S.spec[i]] = BIG end end

-- ── Bars (DBT): the id is the English text; frames are reused ─────────────────────────────────

S.bars, S.pool, S.byId, S.nbar = {}, {}, {}, 0
local function Announce(bar)                          -- DBT.lua: the bar's text is read back and sent
    local text = _G[bar:GetName() .. "BarName"]:GetText()
    local msg = ("%s %d:%02d"):format(tostring(text):gsub("|T.-|t", ""), 0, 30)
    SendChatMessage(msg, IsInGroup and IsInGroup() and "PARTY" or "RAID")
    return msg
end
-- DBM-Core's announce hook: a second read-back (the faction prefix is added).
function S.AnnounceHook(bar)
    return ("%s: %s  %d:%02d"):format("Horde", _G[bar:GetName() .. "BarName"]:GetText(), 0, 30)
end
function S.NewBar(id, text)
    Build()
    local b = table.remove(S.pool)
    if not b then
        S.nbar = S.nbar + 1
        local name = "DBT_Bar_" .. S.nbar
        b = CreateFrame("Button", name, UIParent)
        b:SetSize(200, 20) b:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, -20 * S.nbar)
        b.sb = CreateFrame("StatusBar", name .. "Bar", b)               -- the labels are made on the StatusBar
        b.sb:SetSize(200, 20) b.sb:SetPoint("TOPLEFT", b, "TOPLEFT")
        b.timer = FS(b.sb, name .. "BarTimer", 10, "", "0:30")
        b.name = FS(b.sb, name .. "BarName", 10, "")
        b.name:SetPoint("LEFT", b, "LEFT") b.timer:SetPoint("RIGHT", b, "RIGHT")
        b:SetScript("OnMouseUp", function(self, btn)
            if btn == "LeftButton" and IsShiftKeyDown() then Announce(self) end
        end)
    end
    b.id = id
    b:Show()
    b.name:SetText(text)
    S.bars[#S.bars + 1] = b
    S.byId[id] = b                                   -- looked up by the English id, never by the drawn text
    return b
end
function S.CancelBar(id)
    local b = S.byId[id]
    if not b then return false end
    S.byId[id] = nil
    for i, x in ipairs(S.bars) do if x == b then table.remove(S.bars, i) break end end
    b:Hide()
    S.pool[#S.pool + 1] = b
    return true
end
function S.ClickBar(b)                               -- Shift+click
    b:GetScript("OnMouseUp")(b, "LeftButton")
end
function S.ApplyStyle()                              -- DBT's refresh: the font set again on every bar
    for _, b in ipairs(S.bars) do
        b.name:SetFont(FACE, 10, "") b.timer:SetFont(FACE, 10, "")
        S.Orig[b.name], S.Orig[b.timer] = FACE, FACE
    end
end

-- ── Options window: built at the first open ───────────────────────────────────────────────────

-- An option check box as PanelPrototype makes it: DBM_GUI_Option_<n>, its label a SimpleHTML "$parentText" made before
-- its two SetText calls, the html string kept on button.text.
local function Html(parent, n, desc)
    local b = CreateFrame("CheckButton", "DBM_GUI_Option_" .. n, parent)
    b:SetSize(20, 20)
    local h = CreateFrame("SimpleHTML", "$parentText", b)
    h:SetSize(300, 20)
    -- SimpleHTML takes a text type first: SetFont("p", path, size, flags), GetFont("p"), SetFontObject("p", object).
    local probe, fonts = b:CreateFontString(), {}
    rawset(h, "SetFont", function(_, tt, path, size, flags)
        local ok = probe:SetFont(path, size, flags)
        if ok then fonts[tt] = { probe:GetFont() } end
        return ok
    end)
    rawset(h, "GetFont", function(_, tt) local f = fonts[tt] if f then return f[1], f[2], f[3] end end)
    rawset(h, "SetFontObject", function(_, tt, o)
        if type(o) == "string" then o = rawget(_G, o) end
        if type(o) == "table" and o.GetFont then fonts[tt] = { o:GetFont() } end
    end)
    h:SetFontObject("p", GameFontNormal)
    local text = "<html><body><p>" .. desc .. "</p></body></html>"
    b.text = text
    h:SetText(text)
    h:SetText(text)                                  -- set twice, as it does
    h.button = b
    return h
end

function S.Redraw()                                  -- the tree is redrawn: each row's font object again
    local o = S.opt
    if not o then return end
    o.row.text:SetFontObject(GameFontNormal)
    o.row.text:SetText(T.tree)
    o.header:SetText(T.title)
end

function S.OpenOptions()
    if S.opt then S.opt.frame:Show() return S.opt end
    local f = CreateFrame("Frame", "DBM_GUI_OptionsFrame", UIParent)
    f:SetSize(500, 360) f:SetPoint("LEFT")
    local o = { frame = f }
    S.opt = o
    o.header = FS(f, "DBM_GUI_OptionsFrameHeaderText", 12, "", T.title)
    o.header:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -8)
    o.tab = CreateFrame("Button", "DBM_GUI_OptionsFrameTab1", f)
    o.tab:SetSize(80, 20) o.tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0)
    o.tabText = FS(o.tab, nil, 12, "", T.tab)
    o.row = CreateFrame("Button", nil, f)
    o.row:SetSize(120, 16) o.row:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -40)
    o.row.text = FS(o.row, nil, 12, "", T.tree)
    o.row.text:SetFontObject(GameFontNormal)         -- pooled rows get a font object each redraw
    o.html = Html(f, 1, T.check)
    o.html.button:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -70)
    -- an auto option line: the template with the spell link filled at draw time
    o.optHtml = Html(f, 2, S.Fill(T.optSpell, S.Link(9001, S.SPELLS[1])))
    o.optHtml.button:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -100)
    function f:DisplayFrame(page) S.page = page end  -- the tree's page switch (the module hooks it)
    f:Show()
    return o
end
function S.Html(desc)                                -- one more label made later (a boss page), as the same widget
    local o = S.opt
    S.nhtml = (S.nhtml or 2) + 1
    local h = Html(o.frame, S.nhtml, desc)
    h.button:SetPoint("TOPLEFT", o.frame, "TOPLEFT", 10, -100 - 20 * S.nhtml)
    return h
end
function S.HtmlText(h) return h:GetText() end
function S.SpellOption(spell) return S.Html(S.Fill(T.optSpell, S.Link(9001, spell))) end
function S.BossOption(boss) return S.Html(T.modOn:format("|n|cFFFFFFFF" .. boss)) end

function S.OpenMenu()                                -- DBM's menu row, built at each open
    S.menuOwner = S.menuOwner or CreateFrame("Frame", "DBM_GUI_MenuOwner", UIParent)
    MenuUtil.CreateContextMenu(S.menuOwner, function(_, root) root:CreateButton(T.menu) end)
end

function S.Late()                                    -- a window made after login
    if not S.late then
        local f = CreateFrame("Frame", "DBMRangeCheck", UIParent)
        f:SetSize(200, 60) f:SetPoint("TOP")
        S.late = f
        S.lateText = FS(f, nil, 12, "", T.late)
    end
    S.late:Show()
    return S.lateText
end

-- GameTooltip lines written from its files (the minimap button).
function S.Tip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(T.tip)
    GameTooltip:Show()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() Build() end)
