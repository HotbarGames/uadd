-- Harness stand-in for AtlasLoot Forever (not the addon): its AtlasLoot.Locales table (the real metatable: __index gives the
-- key itself, __newindex rawsets into a hidden table), a Loader whose LoadModule loads a stand-in LoadOnDemand folder
-- (Data, Options) that COPIES AL values when it loads, a few load-time copies of the core, a main window, a BiS GUI-like
-- frame with literal labels (SetFont by path), a dropdown, and BiS lines an item tooltip gets from a post-call.
-- Made-up English only (nothing of the addon's text is kept here).
--   S.T        role -> the English (an AL key, the same text the stand-in shows)
--   S.LIT      role -> literal English that goes through no AL key (BiS GUI, tooltip lines)
--   S.Snap()   every word the module may change, flat: A: AL, D: core copies, G: Data folder, O: Options folder, W: main
--              window, B: BiS frame, R: dropdown rows, P: tooltip, K: the saved defaults
--   S.Load(name)  the Loader's call (deferred in a fight); S.Fresh(name) loads the folder once more (a new copy)
local S = {}
AtlasLootClassicStandIn = S
S.PREFIX = "|cff33ff99AtlasLoot|r: "
local H = rawget(_G, "HARNESS")

-- ── AtlasLoot.Locales as the real one is made (Locales/Locales.lua) ────────────────────────────
local saved = {}
local AL = setmetatable({}, {
    __index = function(_, k) local v = saved[k] return v or k end,
    __newindex = function(_, k, v) if v == true then v = k end rawset(saved, k, v) end,
})
AtlasLoot = { Locales = AL, IngameLocales = setmetatable({}, { __index = function(t, k) return rawget(t, k) or k end }) }
local T = {
    diff1 = "Plain gizmo", diff2 = "Wobbly gizmo", head = "Gizmo Hub", click = "Plonk it", slash = "Plonk the board",
    tab = "Loot gizmos", rate = "Plonk rate:", module = "Module %s is wobbly.", desc = "Wobble slot",
    opt = "Plonk options", optDesc = "Tunes the plonking.", dungeons = "Wobble Dungeons", fav = "Plonk base list",
    boss1 = "Zorp the Wobbly", boss2 = "Gizmo Warden Xyl", ext = "Plonk Fest",
}
S.T = T
S.GAME = { boss1 = true, boss2 = true, ext = true }       -- AL keys that are game names (the module asks the routes)
S.STAY = { fav = true }                                    -- saved into the player's data once (lesson 14)
local LIT = {
    title = "Wobbly Board Forever", show = "Show wobble tips", mine = "My gizmo class only", hide = "Hide\nGizmo",
    phase1 = "Wobble phase 1", phase2 = "Wobble phase 2", honor = "Wobbly honor: ", select = "Select a wobble",
    tipHead = "Plonk-Forever %s BiS for", tipRank = "Wobble rank:", tipPhase = "|cFF00FF00Wobble phase 0|r", spec = "Plonker",
}
S.LIT = LIT
S.ZONES = { zone1 = "Hall of Wobble", zone2 = "Mystery Gizmo Hall" }   -- plain strings in the data folder (no AL key)

-- Core copies at its load: DIFFICULTY, the minimap header, the slash help, the item description words, key bindings,
-- and a default list name that is SAVED into the player's data (never changed: lesson 14).
AtlasLoot.DIFFICULTY = { [1] = AL[T.diff1], [2] = AL[T.diff2] }
S.mm = { head = "|cff00FF00" .. AL[T.head] .. "|r" }
S.help = { AL[T.slash] }
S.info = { AL[T.desc] }
BINDING_HEADER_ATLASLOOT = AL[T.head]
S.db = { fav = AL[T.fav], lists = { "My Gizmos" } }

-- ── The Loader and its LoadOnDemand folders: each copies AL at ITS load ────────────────────────────
local loaded, pending, onLoad = {}, {}, {}
local function Build(name)
    if name == "Data" then
        S.data = { content = AL[T.dungeons], diff = AL[T.diff1], ext = { name = AL[T.ext] },
            bosses = { { name = AL[T.boss1] }, { name = AL[T.boss2] } },
            zones = { { name = S.ZONES.zone1 }, { name = S.ZONES.zone2 } } }
    elseif name == "Options" then
        S.opt = { name = AL[T.opt], desc = AL[T.optDesc] }
    end
end
function S.Fresh(name)
    Build(name)
    loaded[name] = true
    if name == "Options" then S.OptionsDraw() else S.Draw() end
    if H then H.fire("ADDON_LOADED", "AtlasLootClassic_" .. name) end
end
AtlasLoot.Loader = {}
function AtlasLoot.Loader:LoadModule(name)               -- as Loader.lua: deferred in a fight
    if loaded[name] then return true end
    if InCombatLockdown and InCombatLockdown() then pending[name] = true return false end
    S.Fresh(name)
    return true
end
function S.Load(name) return AtlasLoot.Loader:LoadModule(name) end
function S.Forget() loaded, pending = {}, {} S.data, S.opt = nil, nil S.Draw() end   -- the flow starts a module's loads again
local fight = CreateFrame("Frame")
fight:RegisterEvent("PLAYER_REGEN_ENABLED")
fight:SetScript("OnEvent", function()
    for name in pairs(pending) do pending[name] = nil AtlasLoot.Loader:LoadModule(name) end
end)

-- ── Prints and the minimap tip ───────────────────────────────────────────────────────────────────
function S.Say(role, ...)                                 -- AtlasLoot:Print(format(AL[key], ...))
    local text = AL[T[role]]
    print(S.PREFIX .. (select("#", ...) > 0 and text:format(...) or text))
end
function S.MinimapTip()                                   -- header copied at load, the entry built at each draw
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(S.mm.head)
    GameTooltip:AddLine(string.format("|cFFCFCFCF%s:|r %s", AL[T.click], AL[T.rate]))
    GameTooltip:Show()
end

-- ── The main window: tab and texts read at build; a literal title; the page title glued from three parts ──────────────
local function Label(parent, text, y, font)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    fs:SetText(text)
    return fs
end
function S.Build()
    if S.main then return end
    local f = CreateFrame("Frame", "AtlasLoot_GUI-Frame", UIParent)
    f:SetSize(400, 300)
    f:SetPoint("CENTER")
    S.main = f
    S.title = Label(f, LIT.title, -8)                      -- literal, no AL key
    S.title:SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
    S.tab = CreateFrame("Button", "AtlasLoot_GUI-FrameTab1", f)
    S.tab:SetSize(80, 20)
    S.tab:SetNormalFontObject("GameFontNormal")
    S.tab:SetText(AL[T.tab])
    S.select = Label(f, LIT.select, -28)                   -- the dropdown's shown pick (SetText literal)
    S.page = Label(f, "", -48)
    S.bar = Label(f, "", -68)                              -- the content bar RefreshFonts sets by path
    S.list = {}                                            -- what the copies (core, data folder) draw: S.Draw
    for i = 1, 12 do S.list[i] = Label(f, "", -70 - i * 14, "GameFontHighlight") end
    S.input = CreateFrame("EditBox", "AtlasLoot_CopyBox", f)   -- the player's own text: never changed
    S.input:SetAutoFocus(false)                            -- as AtlasLoot's search box (GUI.lua): no keyboard grab
    S.input:SetSize(100, 20)
    S.input:SetText("my plonk")
    f:Show()
    S.Draw()
end
-- The window draws the copies it made: list 1-8 from the data folder, 9-11 from the core's load-time copies, 12 the
-- saved default list name (the player's data: never ours). Real order: the copy is drawn when its page is built.
function S.Draw()
    if not S.main then return end
    local d = S.data or { ext = {}, bosses = { {}, {} }, zones = { {}, {} } }
    local texts = { d.content, d.diff, d.bosses[1].name, d.bosses[2].name, d.zones[1].name, d.zones[2].name, d.ext.name,
        AtlasLoot.DIFFICULTY[2], S.info[1], S.help[1], S.db.fav, S.db.lists[1] }
    for i = 1, 12 do S.list[i]:SetText(texts[i] or "") end
end
-- Its Options window (AceConfigDialog): frames with no name, made when the folder loads; library frames are not ours.
function S.OptionsDraw()
    S.optFrame = S.optFrame or CreateFrame("Frame", nil, UIParent)
    S.optFrame:SetSize(200, 60)
    S.optFrame:SetPoint("TOP")
    S.optFrame.a = S.optFrame.a or S.optFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    S.optFrame.b = S.optFrame.b or S.optFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    S.optFrame.a:SetPoint("TOPLEFT") S.optFrame.b:SetPoint("TOPLEFT", 0, -14)
    S.optFrame.a:SetText(S.opt.name) S.optFrame.b:SetText(S.opt.desc)
    S.optFrame:Show()
end
function S.RefreshFonts()                                -- RefreshFonts: the LSM path set again on the title and the bar
    S.title:SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
    S.page:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
    S.bar:SetFont("Fonts\\FRIZQT__.TTF", 16, "")
end
-- The page title: name (GAME), difficulty (ours), numbers: "%s (%s) [%d/%d]".
function S.SetPage(role, i, n)
    S.page:SetText(string.format("%s (%s) [%d/%d]", S.data.bosses[role].name, AtlasLoot.DIFFICULTY[1], i, n))
    return S.page:GetText()
end
function S.Bar(text) S.bar:SetText(text) return S.bar:GetText() end

-- ── The BiS GUI layer: built at first open, literal labels, each with SetFont by path; a button with two lines; a
-- dropdown whose rows set their font at each open ───────────────────────────────────────────────────
S.bis = {}
local function Bis(font)
    -- As AtlasLoot_BiS_GUI.lua: the footer is a child of the main window, its labels on a nameless group inside it.
    -- The real one is built once; each later build here is one more such footer, a frame made later under the window.
    local n = #S.bis + 1
    local footer = CreateFrame("Frame", n == 1 and "AtlasLoot_BiS_Footer" or ("AtlasLootBiSPanel" .. n), S.main)
    footer:SetSize(300, 120)
    footer:SetPoint("BOTTOM")
    local f = CreateFrame("Frame", nil, footer)
    f:SetAllPoints(footer)
    local o = { frame = footer }
    o.show = Label(f, LIT.show, -4, "GameFontNormal")
    o.show:SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
    o.mine = Label(f, LIT.mine, -22, "GameFontNormal")
    o.mine:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    o.honor = Label(f, LIT.honor .. "55", -40, "GameFontNormal")
    o.honor:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    o.hide = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    o.hide:SetSize(80, 30)
    o.hide.text = o.hide:GetFontString()
    o.hide.text:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
    o.hide:SetText(LIT.hide)
    f:Show()
    S.bis[#S.bis + 1] = o
    return o
end
function S.OpenBis() S.Build() return Bis() end
S.rows = {}
local ROW = "GameFontNormalSmall"
function S.OpenPhases()                                    -- UIDropDownMenu-like rows: font from the object, then SetFont
    for i, text in ipairs({ LIT.phase1, LIT.phase2 }) do
        local b = S.rows[i]
        if not b then
            b = CreateFrame("Button", "DropDownList1Button" .. i, UIParent, "UIPanelButtonTemplate")
            b.text = b:GetFontString()
            S.rows[i] = b
        end
        local path, size = _G[ROW]:GetFont()
        b.text:SetFont(path, size, "")
        b.text:SetText(text)
        b:Show()
    end
end
function S.ClosePhases() for _, b in ipairs(S.rows) do b:Hide() end end

-- ── AtlasBIStooltips: an item tooltip gets its BiS lines from a post-call (TooltipDataProcessor) ────────────────────
function S.ItemTip(spec)
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine("Quixsword")                       -- the item's name: a game link, never ours
    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine(string.format(LIT.tipHead, LIT.tipPhase), LIT.tipRank, 1, 0.82, 0, 0, 1, 0.82)
    GameTooltip:AddDoubleLine("|TInterface\\Icons\\x:14|t " .. (spec or LIT.spec) .. " ", "1", 1, 1, 1, 1, 1, 1)
    if TooltipDataProcessor and TooltipDataProcessor.Run then TooltipDataProcessor.Run(GameTooltip, "Item") end
    GameTooltip:Show()
end

-- ── What the module may have changed, flat ───────────────────────────────────────────────────
-- The favourites list window: its drop-down shows the player's own list name (lesson 13), here a name that equals a word
-- the module translates elsewhere (T.head). The module never walks this window: the text stays as typed.
local favWin = CreateFrame("Frame", "AtlasFavListMainFrame", UIParent)
favWin:SetSize(120, 30)
favWin:SetPoint("BOTTOM")
S.favText = Label(favWin, T.head, -4)
favWin:Show()
local function Fs(fs) return fs and fs:GetText() or nil end
function S.Snap()
    local out = {}
    for role, key in pairs(T) do out["A:" .. role] = AL[key] end      -- AL itself: never written by the module
    out["A:bind"] = BINDING_HEADER_ATLASLOOT
    out["K:fav"], out["K:list"] = S.db.fav, S.db.lists[1]
    if S.opt and S.optFrame then out["O:name"], out["O:desc"] = S.optFrame.a:GetText(), S.optFrame.b:GetText() end
    if S.main then
        for i, fs in ipairs(S.list) do out["G:list" .. i] = fs:GetText() end
        out["W:page"] = Fs(S.page)
        out["W:title"], out["W:tab"], out["W:select"] = Fs(S.title), S.tab:GetText(), Fs(S.select)
        out["W:input"] = S.input:GetText()
    end
    for i, o in ipairs(S.bis) do
        out["B" .. i .. ":show"], out["B" .. i .. ":mine"], out["B" .. i .. ":honor"] = Fs(o.show), Fs(o.mine), Fs(o.honor)
        out["B" .. i .. ":hide"] = o.hide:GetText()
    end
    for i, b in ipairs(S.rows) do out["R" .. i] = b.text:GetText() end
    return out
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() S.Build() end)
