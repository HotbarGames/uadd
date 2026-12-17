-- Lua helpers and steps for flow_bgt.py, on the Baganator stand-in (tools/harness/bgt) with the real UADD_Baganator.
-- Run before the game starts (it gives the harness a tooltip that keeps its lines); the steps look the module up when
-- they run. HARNESS.bgt: inject() puts made-up Ukrainian for the stand-in's made-up English into ns.BGT by
-- "Code."..UADD.Hash(en), as the real data is keyed; R[n]() runs step n and returns a list of {name, ok, detail}.
-- No English of Baganator here: the stand-in's texts are read from BaganatorStandIn.T.
local H = HARNESS
local M, R = {}, {}
H.bgt, M.R = M, R

-- As in the game, only a tooltip has AddLine (U.Walk leaves a frame with AddLine to U.TipLines).
local create = CreateFrame
CreateFrame = function(kind, name, ...)
    local f = create(kind, name, ...)
    if kind ~= "GameTooltip" then rawset(f, "AddLine", false) end
    return f
end

-- GameTooltip as the game has it (font strings by name), so U.TipLines works.
do
    local tip, name, n = GameTooltip, "GameTooltip", 0
    for i = 1, 8 do
        _G[name .. "TextLeft" .. i] = tip:CreateFontString(name .. "TextLeft" .. i, nil, "GameTooltipText")
        _G[name .. "TextRight" .. i] = tip:CreateFontString(name .. "TextRight" .. i, nil, "GameTooltipText")
    end
    local function Clear(self)
        for i = 1, 8 do _G[name .. "TextLeft" .. i]:SetText(nil) _G[name .. "TextRight" .. i]:SetText(nil) end
        n = 0
        local f = self:GetScript("OnTooltipCleared") if f then f(self) end
    end
    tip.SetOwner = function(self, o) self.__owner = o Clear(self) end
    tip.ClearLines = Clear
    tip.NumLines = function() return n end
    tip.AddLine = function(_, t) if n < 8 then n = n + 1 _G[name .. "TextLeft" .. n]:SetText(t) end end
end
local function Tip1() return GameTooltipTextLeft1:GetText() end

function M.wait(seconds) for _ = 1, math.ceil(seconds / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
function M.say(msg) local n = #H.chat BaganatorStandIn.Say(msg) return H.chat[n + 1] end
function M.print(line) local n = #H.chat print(line) return H.chat[n + 1] end

local UK = { title = "Хитка дошка гаджетів", tab = "Вкладка плонку", button = "Плонкнути гаджет",
    late = "Хиткі гаджети банку", say = "Гаджет плонкнуто", tip = "Клацніть, щоб плонкнути гаджет",
    lock = "Заблокувати вікна гаджетів", reset = "Скинути місця гаджетів", header = "Хитрі гаджети",
    opt = "Параметри гаджетів", optTab = "Розкладка гаджетів", named = "Гаджети: %s",
    glob = "Сортувати гаджети", bind = "Перемкнути банк гаджетів", tipText = "Плонкає всі гаджети разом" }
local S, U, ns, T, PRE

local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("bgt " .. cmd) M.wait(0.3) end
-- The window's drawn texts: title, tab, button, a name in a slot. The glued headers are step 8's (Glued()).
local function Texts() return { S.title:GetText(), S.tab.fs:GetText(), S.button:GetText(), S.named:GetText() } end
local function Expect(src) return { src.title, src.tab, src.button, src.named:format("Quix") } end
local function Glued() return { S.headers[1]:GetText(), S.headers[2]:GetText() } end
local function GluedWant(src)
    return { "|cff" .. S.COLOR .. src.header .. "|r", S.Collapsed(src.header) }
end
local function Is(list, src)
    local want = Expect(src)
    for i = 1, #want do if list[i] ~= want[i] then return false end end
    return true
end
local function Show(list) return table.concat(list, " | ") end
local function LockText()           -- the drawn text of the lock checkbox the compare found, or nil
    local a = S.resetAnchor
    return a and a.checkBox and a.checkBox.text and a.checkBox.text:GetText() or nil
end
local function Opts(n)                 -- the options window built and walked: its title, lock label and reset button
    local f = S.Options()
    local tab = S.OptionsTab(n or 2)
    M.wait(0.2)
    return f, tab
end

function M.inject()
    S, U, ns = BaganatorStandIn, UADD, H.ns.UADD_Baganator
    T, PRE = S.T, S.PREFIX
    for k, uk in pairs(UK) do ns.BGT[Key(T[k])] = uk end
    ns.SORT[Key(T.named)] = "f"
    ns.Words.Forget()
    ns.Screen.W.Forget()          -- the walker keeps each text's last answer (none before the made-up data)
    S.Redraw()
    M.wait(0.1)
end
function M.late() return S.Late() end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the title
    if not S then M.inject() end
    if en == nil then S.Redraw() return false, false end
    local want = ns.BGT[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.title:SetText(en)
    return S.title:GetText(), want
end

-- Box cases (seeded by tools/new_module.py): texts with marks our fonts may lack, and one 250-character text.
-- Put each through the module's main text path (M.boxcase) and check it is whole and in a Cyrillic font.
M.BOX_MARKS = { "Гаджет « 5", "Гаджет » 5", "Гаджет ’ 5", "Гаджет № 5", "Гаджет … 5", "Гаджет ʼ 5", "Гаджет · 5", "Гаджет − 5" }
M.BOX_LONG = "Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5… Хитка дошка гаджетів плонкає «тихо» — №5"
-- One case per risk kind of tools/scan_addon.py --kind boxes, each through a stand-in surface of the same shape:
--   mark, long  the title and a button label (texts with marks our fonts may lack; 250 letters)
--   setfont     a label that gets a font object after its text (Help/Search.lua:122, the GW2 skin's UNIT_NAME_FONT)
--   fontcopy    a label that copies its own font with a new size (CharacterSelect.lua:11 and :18: SetFont(GetFont(), 12))
--   input       the search/edit boxes: what is typed stays as typed (Core/Dialogs, Editor, ImportDialog: hint only)
--   cut         the addon cuts a text it holds with string.sub at one byte (EquipmentSets, Main.lua:815): never our text
--   menu        a dropdown row: only a stand-in label here; the real MenuUtil rows (lessons 38, 72) are seen in the game
M.BOX_CASES = {
    { risk = "mark", at = "the window title" }, { risk = "long", at = "a button label" },
    { risk = "setfont", at = "Help/Search.lua:122, Skins/GW2.lua:257-347" }, { risk = "fontcopy", at = "CharacterSelect.lua:11, :18" },
    { risk = "input", at = "Core/Dialogs.lua:67, :103, Editor.lua:607, Editor.xml:33, :61" },
    { risk = "cut", at = "EquipmentSets.lua:197, Initialize.lua:162, Main.lua:815, :828, Search.lua:139" },
    { risk = "menu", at = "Main.lua:769, Search.lua:145, ShowBlizzardBagPreferences.lua:102" },
}
local function Box(fs)               -- a character the drawn file lacks, by the game-wide check's own test, or false
    if type(H.boxGlyph) ~= "function" then return "no box test (boxes.lua not loaded)" end
    local ok, hit = pcall(H.boxGlyph, fs)
    return ok and hit or (not ok and "box test error: " .. tostring(hit)) or false
end
local function Want(fs, text)         -- the text as the core's char fix gives it for the file fs draws in (lesson 76)
    local ok, w = pcall(function() return (UADD.CharFix.Fix(UADD.Glue.Swap(text), (fs:GetFont()))) end)
    return ok and type(w) == "string" and w or text
end
-- Returns what is drawn, whether its font is Cyrillic, what a whole draw shows, and a character its file lacks (or false).
-- The risk's English gets the made-up Ukrainian as its data and is drawn through the addon's own SetText.
function M.boxcase(text, risk)
    if not S then M.inject() end
    local role = ({ mark = "title", long = "button", setfont = "button", fontcopy = "button", menu = "button" })[risk]
    if risk == "input" then S.box:SetText(text) return S.box:GetText(), true, text, false end
    if risk == "cut" then
        local fs = S.button
        local held = "player text " .. text
        fs:SetText(held)                                                           -- a text the player owns: stays as it is
        M.wait(0.1)
        return fs:GetText(), true, Want(fs, held), false
    end
    local en, fs = T[role], S[role]
    ns.BGT[Key(en)] = text
    ns.SORT[Key(en)] = nil
    ns.Words.Forget()
    ns.Screen.W.Forget()
    fs:SetText("x") fs:SetText(en)
    M.wait(0.2)
    if risk == "setfont" then fs:SetFontObject("GameFontHighlightSmall") M.wait(0.1) end
    if risk == "fontcopy" then fs:SetFont(fs:GetFont(), 12, nil) M.wait(0.1) end
    return fs:GetText(), CyrFont(fs), Want(fs, text), Box(fs)
end

R[1] = function()
    M.inject()
    local t, out = Texts(), {}
    Res(out, "the walk: title, tab and button are ours", Is(t, UK), Show(t))
    Res(out, "each in a Cyrillic font", CyrFont(S.title) and CyrFont(S.tab.fs) and CyrFont(S.button), "")
    return out
end

R[2] = function()
    M.key(true)
    local held = Texts()
    M.key(false)
    local out = {}
    Res(out, "hold key: English while held", Is(held, T), Show(held))
    Res(out, "hold key: ours again on release", Is(Texts(), UK), Show(Texts()))
    return out
end

R[3] = function()
    local out = {}
    Uadd("off")
    local off, font = Texts(), CyrFont(S.title)
    S.Redraw() M.wait(0.1)
    local again, line = Texts(), M.say(T.say)
    Uadd("on")
    Res(out, "off: English back", Is(off, T), Show(off))
    Res(out, "off: the addon's font back", not font, "")
    Res(out, "off: a redraw and a print stay English", Is(again, T) and line == PRE .. T.say, Show(again) .. " | " .. tostring(line))
    Res(out, "on: ours again", Is(Texts(), UK), Show(Texts()))
    return out
end

R[4] = function()
    local fs = S.Late()
    M.wait(0.2)
    return Res({}, "a window made later (its name prefix) is ours", fs:GetText() == UK.late, fs:GetText())
end

R[5] = function()
    local out = {}
    local mine, unknown, bare = M.say(T.say), M.say("Wibble plonk"), M.print(T.say)
    Res(out, "a print with its prefix: the prefix kept, the rest ours", mine == PRE .. UK.say, mine)
    Res(out, "its prefix with an unknown text is left alone", unknown == PRE .. "Wibble plonk", unknown)
    Res(out, "the same text without its prefix is left alone", bare == T.say, bare)
    return out
end

R[6] = function()
    local out = {}
    S.Tip()
    Res(out, "a tooltip line from its files is ours", Tip1() == UK.tip, Tip1())
    GameTooltip:SetOwner(S.main) GameTooltip:AddLine(T.tip) GameTooltip:Show()
    Res(out, "the same line from other code stays English", Tip1() == T.tip, Tip1())
    GameTooltip:Hide()
    S.Tip(UIParent)                                 -- the owner is the first test (lesson 12): another frame's tooltip
    Res(out, "its line over another frame's tooltip stays English (the owner first)", Tip1() == T.tip, Tip1())
    GameTooltip:Hide()
    return out
end

R[7] = function()
    local out, fight = {}, InCombatLockdown
    Uadd("off")
    InCombatLockdown = function() return true end
    Uadd("on")
    InCombatLockdown = fight
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(0.1)
    Res(out, "turned on in a fight: ours when the fight ends", Is(Texts(), UK), Show(Texts()))
    return out
end

-- 8 glued lines: the colour code and the count stay as drawn, our word is swapped inside; one unknown word = the whole line English
R[8] = function()
    local out, c = {}, "|cff" .. S.COLOR
    S.Redraw() M.wait(0.1)
    local t = Glued()
    Res(out, "a coloured header: the word ours inside, the colour kept", t[1] == c .. UK.header .. "|r", t[1])
    Res(out, "a collapsed section: the word ours, the count kept", t[2] == S.Collapsed(UK.header), t[2])
    Res(out, "a name in a slot is kept", S.named:GetText() == "Гаджети: Quix", S.named:GetText())
    Res(out, "the glued lines are in a Cyrillic font", CyrFont(S.headers[1]) and CyrFont(S.headers[2]), "")
    S.headers[1]:SetText(c .. "Wibble plonk gizmos|r")
    S.headers[2]:SetText(S.Collapsed(T.header .. " wibble", 3))
    M.wait(0.1)
    Res(out, "an unknown word in a coloured header: the whole line English", S.headers[1]:GetText() == c .. "Wibble plonk gizmos|r",
        S.headers[1]:GetText())
    Res(out, "one of two parts unknown: the whole line English", S.headers[2]:GetText() == S.Collapsed(T.header .. " wibble", 3),
        S.headers[2]:GetText())
    S.Redraw() M.wait(0.1)
    M.key(true)
    local held = Glued()
    M.key(false)
    local en, now = GluedWant(T), Glued()
    Res(out, "held: the glued lines are English whole", held[1] == en[1] and held[2] == en[2], Show(held))
    Res(out, "released: ours again", now[1] == GluedWant(UK)[1] and now[2] == GluedWant(UK)[2], Show(now))
    return out
end

-- 9 the options window: its lock checkbox is found by comparing the drawn text to English, in every state
R[9] = function()
    local out = {}
    local function Case(label, setup, undo, want, cyr)
        if setup then setup() end
        local f, tab = Opts(2)
        local ok = S.optErr == nil and S.lockOk == true and tab ~= nil
        Res(out, label .. ": the lock compare finds its checkbox, no error", ok, S.optErr)
        local lock = S.resetAnchor and S.resetAnchor.checkBox and S.resetAnchor.checkBox.text
        Res(out, label .. ": the options window texts", lock and lock:GetText() == want.lock and S.optTitle:GetText() == want.opt
            and S.common and S.common.reset.fs:GetText() == want.reset, lock and lock:GetText())
        if cyr ~= nil then Res(out, label .. ": the lock label's font", CyrFont(lock) == cyr, "") end
        if undo then undo() end
    end
    Case("ours on", nil, nil, UK, true)
    Case("held", function() M.key(true) end, function() M.key(false) end, T, false)
    Res(out, "held then released: the options window is ours", LockText() == UK.lock, LockText())
    Case("off", function() Uadd("off") end, function() Uadd("on") end, T, false)
    -- built, walked to Ukrainian, then its second tab is picked: the compare sees the new checkbox only
    S.Options() M.wait(0.3)
    Res(out, "built and walked first: the first tab is ours", S.optTitle:GetText() == UK.opt, S.optTitle:GetText())
    S.OptionsTab(2) M.wait(0.2)
    Res(out, "the Layout tab picked after the walk: the compare still works", S.optErr == nil and S.lockOk == true, S.optErr)
    Res(out, "its new labels are ours too", LockText() == UK.lock, LockText())
    return out
end

-- Steps 10-14 are in flow_bgt_steps.lua (loaded after this file); they take these helpers from M.
M.UK, M.Res, M.Uadd, M.Texts, M.Is, M.Show, M.CyrFont, M.LockText, M.Opts, M.Tip1 =
    UK, Res, Uadd, Texts, Is, Show, CyrFont, LockText, Opts, Tip1
