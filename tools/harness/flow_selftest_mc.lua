-- Lua steps for flow_selftest_mc.py: the real Mastercraft recipe (UADD_Mastercraft/SelfTest.lua) run by /uadd audit
-- on the Mastercraft stand-in (tools/harness/mastercraft), after flow_mastercraft.lua and the game's start.
-- Made-up English only. The stand-in pieces the recipe calls are put in here, never in the shared stand-in: its
-- saved settings (MastercraftDB.settings: compact, tradeBoard), its main window's menu rows (MastercraftFrame.nav,
-- each b.tab = { id, container }) with a page each, the one page with no row ("suggestions"), its slash command
-- (an empty word toggles the window, a page id opens that page, "trade" toggles the trade board, as its Core.lua and
-- Main.lua Toggle do, the compact view's toggle and its saved "compact" switch off included), and one row the recipe
-- must never click ("wipe": outside its allow-list).
local H = HARNESS
local M = H.mc
local X = { clicks = {}, slash = {}, selects = {} }
M.sx = X

local IDS = { "home", "alts", "codex", "cooldowns", "crafters", "forever", "gold", "professions", "settings", "wipe" }
local EN = { planted = "Wobbly sorting shelf", cut = "Wobbly gizmo rack" }
local UK = { cut = "Хитка стійка для штуковин" }

local function Res(out, name, ok, detail)
    out[#out + 1] = { name, ok and true or false, detail ~= nil and tostring(detail) or "" }
end

local function NS() return H.ns.UADD_Mastercraft end

-- Our Ukrainian for a made-up English, put in the module's index as its data would (U.Hash: "<hex>").
local function Inject(en, uk)
    local ix = NS().Words.Index()
    local n = #en
    ix.byLen[n] = ix.byLen[n] or {}
    ix.byLen[n][tonumber(UADD.Hash(en), 16)] = uk
    NS().Words.Forget()
end

local tabs, current, main, board
local function Def(id)
    for _, t in ipairs(tabs) do if t.id == id then return t end end
end

local function Select(id)
    local tab = Def(id) or tabs[1]
    if current and current ~= tab then current.container:Hide() end
    current = tab
    tab.container:Show()
    X.selects[#X.selects + 1] = tab.id
end

local function Toggle(tabId)
    local s = MastercraftDB.settings
    if not tabId and s.compact then X.compactToggles = (X.compactToggles or 0) + 1 return end
    if s.compact then s.compact = false end                 -- as its LeaveCompactMode: saved
    if main:IsShown() and (not tabId or (current and current.id == tabId)) then main:Hide() return end
    main:Show()
    Select(tabId or (current and current.id) or tabs[1].id)
end

local function Board()
    if board then return board end
    board = CreateFrame("Frame", "MastercraftTradeBoard", UIParent)
    board:SetSize(300, 200)
    local S = MastercraftStandIn
    S.Text(board, "mcsx_board", 12):SetText("Wobbly board")
    board:Hide()
    return board
end

function M.sxPieces()
    local S = MastercraftStandIn
    MastercraftDB = { settings = { compact = false } }
    main = MastercraftFrame
    main:Hide()
    tabs, current = {}, nil
    main.nav = {}
    for i, id in ipairs(IDS) do
        local c = CreateFrame("Frame", nil, main)
        c:SetAllPoints(main)
        c:Hide()
        local fs = S.Text(c, "mcsx_" .. id, 12)
        fs:SetPoint("TOPLEFT", c, "TOPLEFT", 10, -10)
        tabs[#tabs + 1] = { id = id, container = c, label = fs }
        local b = CreateFrame("Button", nil, main)
        b:SetSize(120, 30)
        b.tab = tabs[#tabs]
        b:SetScript("OnClick", function()
            X.clicks[#X.clicks + 1] = id
            if id == "wipe" then X.wiped = true end           -- a row outside the allow-list: never clicked
            Select(id)
        end)
        main.nav[i] = b
    end
    local sc = CreateFrame("Frame", nil, main)
    sc:Hide()
    tabs[#tabs + 1] = { id = "suggestions", container = sc }
    -- a planted English on a page that is not the first (gold), no words of ours for it
    local g = Def("gold").container
    X.planted = S.Text(g, "mcsx_planted", 12)
    X.planted:SetPoint("TOPLEFT", g, "TOPLEFT", 10, -40)
    X.planted:SetText(EN.planted)
    -- a planted cut on another page (settings): ours drawn wider than its box, its English fits
    Inject(EN.cut, UK.cut)
    local st = Def("settings").container
    local fs = S.Text(st, "mcsx_cut", 12)
    fs:SetPoint("TOPLEFT", st, "TOPLEFT", 10, -40)
    fs:SetWidth(200)
    local real = fs.GetUnboundedStringWidth
    fs.IsTruncated = function(self) return (self:GetText() or ""):find("[\208\209]") ~= nil end
    fs.GetWidth = function() return 200 end
    fs.GetUnboundedStringWidth = function(self)
        if (self:GetText() or ""):find("[\208\209]") then return 320 end
        return math.min(real(self), 150)
    end
    fs:SetText(EN.cut)
    X.cut = fs
    SlashCmdList.MASTERCRAFT = function(msg)
        X.slash[#X.slash + 1] = msg
        local w = (msg or ""):lower():match("^%s*(%S*)")
        if w == "trade" then
            local b = Board()
            if b:IsShown() then b:Hide() else b:Show() end
            return
        end
        Toggle(w ~= "" and w or nil)
    end
    M.wait(0.3)
end

local function Has(list, s)
    for _, e in ipairs(type(list) == "table" and list or {}) do
        local t = type(e) == "table" and (e.t or e[1]) or e
        if type(t) == "string" and t:find(s, 1, true) then return e end
    end
end

local function All(list)
    local out = {}
    for _, e in ipairs(type(list) == "table" and list or {}) do
        out[#out + 1] = type(e) == "table" and (tostring(e.k) .. ":" .. tostring(e.t) .. "@" .. tostring(e.p)) or tostring(e)
    end
    return table.concat(out, " / ")
end

local function Audit()
    SlashCmdList.UADD("audit mastercraft")
    H.pump(8000, function() return not UADD.SelfTestBusy() end, 0.05)
    local rec = UADD.SelfTestLast() or {}
    return rec, (rec.modules or {}).mastercraft or {}
end

local function CurrentId() return current and current.id end

-- 1: a full audit from a closed window whose last page was "codex".
function M.sxFull()
    local out = {}
    local U = UADD
    M.sxPieces()
    SlashCmdList.MASTERCRAFT("codex")
    main:Hide()
    X.clicks, X.slash = {}, {}
    local recipe = U.SelfTestRecipes().mastercraft
    Res(out, "audit: the Mastercraft recipe is registered", type(recipe) == "table", "")
    local rec, m = Audit()
    Res(out, "audit: the run ends, no error", rec.done == true and not rec.err and not m.err and not m.skip,
        tostring(rec.err) .. " " .. tostring(m.err) .. " " .. tostring(m.skip))
    local opened = table.concat(type(m.opened) == "table" and m.opened or {}, ",")
    local miss = {}
    for _, id in ipairs({ "home", "alts", "codex", "cooldowns", "crafters", "forever", "gold", "professions",
                          "settings", "suggestions", "trade board" }) do
        if not ("," .. opened .. ","):find("," .. id .. ",", 1, true) then miss[#miss + 1] = id end
    end
    Res(out, "audit: every page of the window, suggestions and the trade board opened", #miss == 0 and m.pages == 11,
        "missing " .. table.concat(miss, ",") .. "; opened " .. opened .. "; pages " .. tostring(m.pages))
    local sel = "," .. table.concat(X.selects, ",") .. ","
    local notShown = {}
    for _, id in ipairs({ "home", "alts", "cooldowns", "crafters", "forever", "gold", "professions", "settings",
                          "suggestions" }) do
        if not sel:find("," .. id .. ",", 1, true) then notShown[#notShown + 1] = id end
    end
    Res(out, "audit: each page really shown (by its row's click or its slash word)", #notShown == 0,
        table.concat(notShown, ",") .. " | " .. sel)
    Res(out, "audit: a row outside the allow-list never clicked", not X.wiped and not opened:find("wipe", 1, true),
        table.concat(X.clicks, ","))
    local slashOk = true
    for _, w in ipairs(X.slash) do
        if w ~= "" and w ~= "suggestions" and w ~= "trade" then slashOk = false end
    end
    Res(out, "audit: its slash command given only the allowed words", slashOk, table.concat(X.slash, "|"))
    local e = Has(m.left, EN.planted)
    Res(out, "audit: the planted English on a later page listed with its frame path", e ~= nil
        and tostring(e.p):find("MastercraftFrame", 1, true) ~= nil, All(m.left))
    local c = Has(m.clip, UK.cut)
    Res(out, "audit: the planted cut Ukrainian on a later page flagged against its English", c ~= nil
        and c.k == "clip" and tostring(c.w):find(EN.cut, 1, true) ~= nil, All(m.clip))
    Res(out, "audit: the recipe panel and the item tracker listed as not opened", Has(m.unopened, "recipe panel") ~= nil
        and Has(m.unopened, "item tracker") ~= nil, All(m.unopened))
    Res(out, "audit: all back: window and trade board hidden, the player's page codex",
        not main:IsShown() and not (board and board:IsShown()) and CurrentId() == "codex",
        tostring(main:IsShown()) .. " " .. tostring(board and board:IsShown()) .. " " .. tostring(CurrentId()))
    Res(out, "audit: its saved settings untouched", MastercraftDB.settings.compact == false
        and MastercraftDB.settings.tradeBoard == nil, tostring(MastercraftDB.settings.compact))
    Res(out, "audit: the module on, the key let go, ours on the page again", NS().On() and not U.originalShown
        and X.cut:GetText() == UK.cut, tostring(X.cut:GetText()))
    return out
end

-- 2: the window open on "alts" stays open there; the trade board off in its settings is not opened, said why.
function M.sxShown()
    local out = {}
    SlashCmdList.MASTERCRAFT("alts")
    MastercraftDB.settings.tradeBoard = false
    local rec, m = Audit()
    MastercraftDB.settings.tradeBoard = nil
    Res(out, "shown: the run ends, no error", rec.done == true and not m.err, tostring(m.err))
    Res(out, "shown: the window still open on the player's page", main:IsShown() and CurrentId() == "alts",
        tostring(main:IsShown()) .. " " .. tostring(CurrentId()))
    local opened = table.concat(type(m.opened) == "table" and m.opened or {}, ",")
    Res(out, "shown: the trade board off in its settings: not opened, listed why",
        not opened:find("trade board", 1, true) and not (board and board:IsShown())
        and Has(m.unopened, "trade board") ~= nil, opened .. " | " .. All(m.unopened))
    main:Hide()
    return out
end

-- 3: the compact view on: nothing opened (its toggle would save the compact view off), said why.
function M.sxCompact()
    local out = {}
    MastercraftDB.settings.compact = true
    X.slash, X.compactToggles = {}, 0
    local rec, m = Audit()
    Res(out, "compact: the run ends, no error", rec.done == true and not m.err, tostring(m.err))
    Res(out, "compact: no slash command, the saved compact view kept, the window not shown", #X.slash == 0
        and MastercraftDB.settings.compact == true and not main:IsShown(),
        table.concat(X.slash, "|") .. " " .. tostring(MastercraftDB.settings.compact))
    Res(out, "compact: listed as not opened", Has(m.unopened, "compact view") ~= nil, All(m.unopened))
    MastercraftDB.settings.compact = false
    return out
end

-- 4: an error mid-run (a page that throws): the module's part ends, all is put back all the same.
function M.sxError()
    local out = {}
    SlashCmdList.MASTERCRAFT("codex")
    main:Hide()
    local recipe = UADD.SelfTestRecipes().mastercraft
    local page = recipe.page
    recipe.page = function(id, state)
        if id == "gold" then error("made-up failure", 0) end
        return page(id, state)
    end
    local rec, m = Audit()
    recipe.page = page
    Res(out, "error: the error kept in the record", type(m.err) == "string" and m.err:find("made-up", 1, true) ~= nil,
        tostring(m.err))
    Res(out, "error: all back all the same (window hidden, the player's page codex)", not main:IsShown()
        and not (board and board:IsShown()) and CurrentId() == "codex" and not UADD.SelfTestBusy(),
        tostring(main:IsShown()) .. " " .. tostring(CurrentId()))
    Res(out, "error: the module on, the key let go", NS().On() and not UADD.originalShown, "")
    return out
end
