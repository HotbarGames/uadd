-- Harness stand-in for Syndicator (not the addon): made-up English, shaped as the addon draws it.
--   * Syndicator.Locales: a FROZEN table (table.freeze: writing into it throws), read at each draw as the addon reads it;
--     the search words in it (KEYWORD_*) are compared by its engine and stay English.
--   * Tooltip lines: a post-call (TooltipDataProcessor) adds "<total>" and one line a character with "<word>: <number>"
--     entries joined by ", " (the names are the player's own), a guild line, and "  ..." past a limit.
--   * The options page: a nameless canvas in the Settings window (Syndicator.OptionsCategory), checkbox labels in
--     GameFontHighlight, a value line with a number, character rows (player names) with hover tips built on hover.
--   * /syns: a result print to the chat (container words in colour, names in brackets); one print with its prefix.
--   * The search builder: a nameless window made late under a named host, operator labels, one edit box, and a context
--     menu (titles, group headings, keywords) through MenuUtil.CreateContextMenu.
-- S.T the made-up English by role (the flow reads it; real English is fed at run time by flow_syn.py).
local S = {}
SyndicatorStandIn = S
S.PREFIX = "|cff33ff99Syndicator|r: "
local T = {
    inv = "Gizmo stock", total = "Gizmo total: %s", bags = "Gizmo bags: %s", bank = "Gizmo bank: %s",
    mail = "Gizmo mail: %s", equipped = "Gizmo worn: %s", auctions = "Gizmo auctions: %s", guild = "Gizmo guild: %s",
    allChars = "All plonkers:",
    ver = "Gizmo version: %s", tipHead = "Gizmo tooltip settings", showInv = "Show gizmo stock", shift = "Hold Shift to plonk",
    shown = "Plonkers shown: %s", chars = "Plonkers", hideInv = "Hide this plonker in gizmo tips", delete = "Delete this plonker",
    searched = "Searched every gizmo:", noRes = "No gizmos found", bagsLower = "gizmo bags", mailLower = "gizmo mail", guildLower = "gizmo guild",
    insert = "Insert", custom = "Custom gizmo", any = "Gizmo any", all = "Gizmo all",
    gQuality = "Gizmo quality", gSlot = "Gizmo slot", say = "Plonker removed",
}
S.T = T
S.STAY = { brand = "Syndicator", price = "Gizmomarket", name = "Quixel-Plonkrealm", kw = "gizmo-kw", ilvl = "ilvl < " }
S.KEYWORDS = { "KEYWORD_GIZMO" }

-- A frozen table, as table.freeze makes it (the harness has none): reads go through, any write throws.
if not rawget(table, "freeze") then
    table.freeze = function(t)
        local data = {}
        for k, v in pairs(t) do data[k] = v end
        return setmetatable({}, { __index = data, __metatable = "frozen",
            __newindex = function() error("attempt to modify a frozen table", 2) end })
    end
end
local L = table.freeze({
    INVENTORY = T.inv, TOTAL_X = T.total, BAGS_X = T.bags, BANK_X = T.bank, MAIL_X = T.mail, EQUIPPED_X = T.equipped,
    AUCTIONS_X = T.auctions, GUILD_X = T.guild, ALL_CHARACTERS_COLON = T.allChars,
    VERSION_COLON_X = T.ver, TOOLTIP_SETTINGS = T.tipHead, SHOW_INVENTORY = T.showInv, HOLD_SHIFT_TO_DISPLAY = T.shift,
    X_CHARACTERS_SHOWN = T.shown, CHARACTERS = T.chars, HIDE_IN_INVENTORY_TOOLTIPS = T.hideInv, DELETE_CHARACTER = T.delete,
    SEARCHED_EVERYWHERE_COLON = T.searched, NO_RESULTS_FOUND = T.noRes, BAGS_LOWER = T.bagsLower, MAIL_LOWER = T.mailLower, GUILD_LOWER = T.guildLower,
    INSERT = T.insert, CUSTOM_SEARCH = T.custom, ANY_UPPER = T.any, ALL_UPPER = T.all,
    GROUP_QUALITY = T.gQuality, GROUP_SLOT = T.gSlot, KEYWORD_GIZMO = S.STAY.kw,
})
S.L = L
Syndicator = { Locales = L }

-- ── Tooltip lines (a post-call, as Tracking/Initialize.lua registers it) ──────────────────────────────────────
local function White(n) return "|cffffffff" .. n .. "|r" end
local function Link(s) return "|cff3399ff" .. s .. "|r" end
-- the player's data: characters (free names), counts a container; one guild
S.data = {
    chars = {
        { name = "Quixel", realm = "Plonkrealm", bags = 3, bank = 12, mail = 0, equipped = 1, auctions = 2 },
        { name = "Zorpla", realm = "Plonkrealm", bags = 0, bank = 5, mail = 7, equipped = 0, auctions = 0 },
        { name = "Wibblo", realm = "Plonkrealm", bags = 9, bank = 0, mail = 0, equipped = 0, auctions = 0 },
    },
    guild = { name = "Gizmo Gang", count = 40 },
    limit = 2,
}
local ORDER = { { "bags", "BAGS_X" }, { "bank", "BANK_X" }, { "mail", "MAIL_X" }, { "equipped", "EQUIPPED_X" },
    { "auctions", "AUCTIONS_X" } }

function S.Fill(tip, W)        -- W: the words (the frozen table; the flow passes its made-up Ukrainian to build what is wanted)
    W = W or L
    local d, total = S.data, 0
    local lines = {}
    for _, ch in ipairs(d.chars) do
        local entries, sum = {}, 0
        for _, o in ipairs(ORDER) do
            local n = ch[o[1]]
            if n > 0 then entries[#entries + 1] = string.format(W[o[2]], White(n)) sum = sum + n end
        end
        for _, e in ipairs(ch.extra or {}) do entries[#entries + 1] = e end   -- an entry of a kind nobody has words for
        total = total + sum
        if #entries > 0 then lines[#lines + 1] = { "  |cffc41f3b" .. ch.name .. "|r-" .. ch.realm, Link(table.concat(entries, ", ")) } end
    end
    tip:AddDoubleLine(W.INVENTORY, Link(string.format(W.TOTAL_X, White(total))))
    for i, ln in ipairs(lines) do
        if i > d.limit then tip:AddLine("  ...") break end
        tip:AddDoubleLine(ln[1], ln[2])
    end
    tip:AddDoubleLine("  |cff00cc66" .. d.guild.name .. "|r", Link(string.format(W.GUILD_X, White(d.guild.count))))
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tip) if tip == GameTooltip then S.Fill(tip) end end)
end
-- one item hover: its name (a game text), then the post-call's lines
function S.ItemTip(name)
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine(name or "Quixsword")
    if TooltipDataProcessor and TooltipDataProcessor.Run then TooltipDataProcessor.Run(GameTooltip, "Item") end
    GameTooltip:Show()
end
-- the currency lines (AddCurrencyLines): a left key text and a white number
function S.CurrencyTip()
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine("Quixcoin")
    GameTooltip:AddDoubleLine(L.ALL_CHARACTERS_COLON, White(25))
    GameTooltip:AddDoubleLine("  |cffc41f3bQuixel|r-Plonkrealm", White(20))
    GameTooltip:Show()
end

-- ── The options page: a nameless canvas in the Settings window ───────────────────────────────────────────────
local function Label(parent, font, text, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    fs:SetText(text)
    return fs
end
function S.BuildOptions()
    if S.canvas then return S.canvas end
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(600, 400)
    S.canvas = f
    f.head = Label(f, "GameFontNormalLarge", S.STAY.brand, -8)
    f.ver = Label(f, "GameFontHighlight", string.format(L.VERSION_COLON_X, "295"), -30)
    f.price = Label(f, "GameFontHighlight", S.STAY.price, -52)
    f.section = Label(f, "GameFontNormal", L.TOOLTIP_SETTINGS, -74)
    f.check1 = Label(f, "GameFontHighlight", L.SHOW_INVENTORY, -96)
    f.check2 = Label(f, "GameFontHighlight", L.HOLD_SHIFT_TO_DISPLAY, -118)
    f.value = Label(f, "GameFontHighlight", string.format(L.X_CHARACTERS_SHOWN, 7), -140)
    f.list = Label(f, "GameFontNormal", L.CHARACTERS, -162)
    f.row = Label(f, "GameFontHighlight", S.STAY.name, -184)         -- a character of the player's: never ours
    f.btn = CreateFrame("Button", nil, f)
    f.btn:SetSize(20, 20)
    f.btn:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b)
        GameTooltip:SetText(L.HIDE_IN_INVENTORY_TOOLTIPS)           -- built on each hover
        GameTooltip:Show()
    end)
    f.btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    if Settings and Settings.RegisterCanvasLayoutCategory then
        Syndicator.OptionsCategory = Settings.RegisterCanvasLayoutCategory(f, S.STAY.brand)
    end
    f:Show()
    return f
end
function S.Options() return S.BuildOptions() end
function S.Hover() S.canvas.btn:GetScript("OnEnter")(S.canvas.btn) end
function S.Redraw()
    local f = S.BuildOptions()
    f.ver:SetText(string.format(L.VERSION_COLON_X, "295"))
    f.section:SetText(L.TOOLTIP_SETTINGS)
    f.check1:SetText(L.SHOW_INVENTORY)
    f.check2:SetText(L.HOLD_SHIFT_TO_DISPLAY)
    f.value:SetText(string.format(L.X_CHARACTERS_SHOWN, 7))
    f.list:SetText(L.CHARACTERS)
    if S.builder then
        S.builder.any:SetText(L.ANY_UPPER)
        S.builder.all:SetText(L.ALL_UPPER)
    end
end

-- ── The search builder: made when first asked (hosted by another addon's frame) ───────────────────────────
-- Its host is Baganator's customise dialog (CustomiseDialog/Initialize.lua: "BaganatorCustomiseDialogFrame" + skin), which
-- Baganator's category editor makes; parent: a frame to hang under instead (the cross-module step gives Baganator's own).
function S.Late(parent)
    if not S.builder then
        local host = parent or CreateFrame("Frame", "BaganatorCustomiseDialogFrameblizzard", UIParent)
        host:SetSize(300, 200)
        if not parent then host:SetPoint("TOP") end
        local b = CreateFrame("Frame", nil, host)
        b:SetSize(300, 200)
        b.any = Label(b, "GameFontNormal", L.ANY_UPPER, -8)
        b.all = Label(b, "GameFontNormal", L.ALL_UPPER, -30)
        b.ilvl = Label(b, "GameFontHighlight", S.STAY.ilvl, -52)      -- a code literal of its own: stays
        b.edit = CreateFrame("EditBox", nil, b)
        b.edit:SetAutoFocus(false)                                   -- a box with the keyboard would hold the key (Typing)
        b.edit:SetText("quix sword")                                -- what the player typed
        S.builder, S.host = b, host
        host:Show()
    end
    S.host:Show()
    return S.builder.any
end
-- the builder's context menu: titles, a button, group headings (the submenus) and a keyword row
function S.MenuGen(_, root)
    root:CreateTitle(L.INSERT)
    root:CreateButton(L.CUSTOM_SEARCH)
    root:CreateButton(L.GROUP_QUALITY)
    root:CreateButton(L.GROUP_SLOT)
    root:CreateButton(L.KEYWORD_GIZMO)
end
function S.OpenMenu()
    return MenuUtil.CreateContextMenu(S.builder or S.Late() and S.builder, function(o, r)
        if Menu and Menu.PopulateDescription then Menu.PopulateDescription(S.MenuGen, o, r) else S.MenuGen(o, r) end
    end)
end

-- ── Chat: a print with its prefix; /syns results ───────────────────────────────────────────────────────────
function S.Say(text) print(S.PREFIX .. text) end
-- SearchEverywhere.lua (PrintSource, SearchEverywhereAndPrintResults): the header is one string (green words, a space, the
-- typed term in yellow); an item line is print("   "..link, blue("x"..n)); a source line is print(indent7, word in a
-- colour .. blue(" x"..n), the name); a guild's word has no colour of its own; no result: print(indent7, red(text)).
local function Blue(s) return "|cff00aaff" .. s .. "|r" end
function S.Search(term)
    term = (term or ""):lower()
    local ind = "       "
    print("|cff19ff19" .. L.SEARCHED_EVERYWHERE_COLON .. "|r" .. " " .. "|cffffd200" .. term .. "|r")
    print("   |cff1eff00|Hitem:6948::::::::|h[Quixsword]|h|r", Blue("x3"))
    print(ind, "|cff71d5ff" .. L.BAGS_LOWER .. "|r" .. Blue(" x2"), "|cffc41f3bQuixel|r")
    print(ind, "|cff71d5ff" .. L.MAIL_LOWER .. "|r" .. Blue(" x1"), "|cffc41f3bZorpla|r")
    print(ind, L.GUILD_LOWER .. Blue(" x4"), "|cffff80ffGizmo Gang|r")
end
function S.NoResults() print("       ", "|cffff2020" .. L.NO_RESULTS_FOUND .. "|r") end
SLASH_SYNSTANDIN1 = "/synstand"
SlashCmdList = SlashCmdList or {}
SlashCmdList.SYNSTANDIN = function(term) S.Search(term) end

S.BuildOptions()          -- as the addon: the page is built at its own load, before any module of ours
