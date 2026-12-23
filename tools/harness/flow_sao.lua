-- Steps for flow_sao.py, on the SpellActivationOverlay 3.1.5 stand-in (tools/harness/sao) with the real UADD_SpellActivationOverlay.
-- flow_sao_base.lua runs first (tooltip, popups, chat helpers, box texts; it makes H.sao). HARNESS.sao: inject() puts made-up
-- Ukrainian for the stand-in's made-up English into ns.SAO by "Code."..UADD.Hash(en), as the real data is keyed, and made-up
-- spell names behind a stub of UADD.UALL.Spell (lesson 20: a spell name comes only from a source; "Zorp Surge" has none, so
-- its label stays English); R[n]() runs step n and returns a list of {name, ok, detail}.
-- No English of SpellActivationOverlay 3.1.5 here: the stand-in's texts are read from SpellActivationOverlayStandIn.T.
local H = HARNESS
local M, R = H.sao, {}
M.R = R

-- Made-up Ukrainian for the made-up English; the spell names are the stub's (a source: UALL Forever / ClassicUA).
local UK = { title = "Хитка дошка гаджетів", tab = "Коефіцієнт плонку", button = "Плонкнути гаджет",
    late = "Хиткий пізній гаджет", say = "Гаджет плонкнуто", tip = "Клацніть, щоб плонкнути гаджет",
    pop = "Гаджет %s суперечить плонкуванню", word = "Плонк угору", dropdown = "Лише для гаджетів" }
local SP = { ["Wobble Bolt"] = "Хиткий удар", ["Gizmo Strike"] = "Удар гаджета" }
local S, U, ns, T, PRE, POST
local waiting = false
local function CyrFont(fs) local p = fs and fs:GetFont() return p and U.IsCyrFont(p) and true or false end
local function Res(out, name, ok, d) out[#out + 1] = { name, ok, d ~= nil and tostring(d) or "" } return out end
local function Key(en) return "Code." .. U.Hash(en) end
local function Uadd(cmd) SlashCmdList.UADD("sao " .. cmd) M.wait(0.3) end
local function Texts() return { S.title:GetText(), S.tab.fs:GetText(), S.button:GetText() } end
local function Is(list, want)
    for i, k in ipairs({ "title", "tab", "button" }) do if list[i] ~= want[k] then return false end end
    return true
end
local function Show(list) return table.concat(list, " | ") end
-- The label the module should show, for each of the stand-in's rows (nil: whole English).
local function WantLabel(id)
    local I = S.ICON
    if id == "known" then return " " .. I .. SP["Wobble Bolt"] end
    if id == "words" then return " " .. I .. SP["Wobble Bolt"] .. " (" .. UK.word .. ")" end
    if id == "glow" then return " " .. I .. SP["Gizmo Strike"] end
    if id == "glow2" then return " " .. I .. SP["Wobble Bolt"] .. " + " .. I .. SP["Gizmo Strike"] .. " (" .. UK.word .. ")" end
    return nil
end
local IDS = { "known", "words", "glow", "glow2", "other", "oddword" }
local function Labels() local t = {} for _, id in ipairs(IDS) do t[#t + 1] = S.boxes[id].Text:GetText() end return t end
local function LabelsOk(ours)
    local bad = {}
    for _, id in ipairs(IDS) do
        local cb = S.boxes[id]
        local want = ours and WantLabel(id) or nil
        if cb.Text:GetText() ~= (want or cb.row.text) then bad[#bad + 1] = id .. "=" .. tostring(cb.Text:GetText()) end
    end
    return #bad == 0, table.concat(bad, " ; ")
end
local function Stubs()
    local RT = UADD.UALL
    RT.Spell = function(en) if waiting then return nil, true end return SP[en] end
    RT.IsAvailable = function() return true end        -- a source is on: its "not now" is a real wait
    UADD.NameForget()
end
local function Forget() ns.Words.Forget() U.NameForget() ns.Screen.W.Forget() end

function M.inject()
    S, U, ns = SpellActivationOverlayStandIn, UADD, H.ns.UADD_SpellActivationOverlay
    T, PRE, POST = S.T, S.PREFIX, S.POST
    for k, uk in pairs(UK) do if T[k] then ns.SAO[Key(T[k])] = uk end end
    ns.SAO[Key(S.WORD)] = UK.word
    Stubs()
    Forget()                                      -- the walker keeps each text's last answer (none before the made-up data)
    S.Redraw()
    M.wait(0.1)
end
function M.late() return S.Late() end

function M.real(en)               -- a real text of the addon's (read by Python at run time) put on the header
    if not S then M.inject() end
    if en == nil then S.Redraw() return false, false end
    local want = ns.SAO[Key(en)]
    if type(want) ~= "string" or (ns.SORT[Key(en)] or "") ~= "" then return false, false end
    S.title:SetText(en)
    return S.title:GetText(), want
end

function M.boxcase(text)          -- a spell name with a mark inside a class checkbox's label, set again on each toggle
    if not S then M.inject() end
    S.Open()
    local old = SP["Wobble Bolt"]
    SP["Wobble Bolt"] = text
    Forget()
    local cb = S.boxes.known
    S.Toggle(cb, true)
    S.Toggle(cb, false)
    M.wait(0.1)
    local got, cyr = cb.Text:GetText(), CyrFont(cb.Text)
    SP["Wobble Bolt"] = old
    Forget()
    S.Toggle(cb, true)
    return got, cyr
end

R[1] = function()
    M.inject()
    local t, out = Texts(), {}
    Res(out, "the walk: header, slider text and test button are ours", Is(t, UK), Show(t))
    Res(out, "each in a Cyrillic font", CyrFont(S.title) and CyrFont(S.tab.fs) and CyrFont(S.button), "")
    return out
end

R[2] = function()
    M.key(true)
    local held, lab = Texts(), S.boxes and Labels() or {}
    local en = true
    for i, id in ipairs(IDS) do if S.boxes and lab[i] ~= S.boxes[id].row.text then en = false end end
    M.key(false)
    local out = {}
    Res(out, "hold key: English while held", Is(held, T), Show(held))
    Res(out, "hold key: the class labels are English while held (when built)", en, Show(lab))
    Res(out, "hold key: ours again on release", Is(Texts(), UK), Show(Texts()))
    return out
end

R[3] = function()
    local out = {}
    S.Open() M.wait(0.1)
    local on_labels, on_detail = LabelsOk(true)
    Uadd("off")
    local off, font, fontL = Texts(), CyrFont(S.title), CyrFont(S.boxes.known.Text)
    local labelsEn = LabelsOk(false)
    S.Redraw() S.Toggle(S.boxes.words, true) M.wait(0.1)
    local again, line = Texts(), M.say(T.say)
    local labelsAgain = LabelsOk(false)
    Uadd("on")
    S.Redraw() M.wait(0.1)
    Res(out, "labels built on the first open are ours (spell from the source, our word, icon kept)", on_labels, on_detail)
    Res(out, "off: English back", Is(off, T) and labelsEn, Show(off))
    Res(out, "off: the addon's font back (header and label)", not font and not fontL, "")
    Res(out, "off: a redraw, a toggle and a print stay English", Is(again, T) and labelsAgain and line == PRE .. T.say .. POST,
        Show(again) .. " | " .. tostring(line))
    Res(out, "on: ours again", Is(Texts(), UK) and LabelsOk(true), Show(Texts()))
    return out
end

-- The panel's class checkboxes are made on the first open (the late part): a fresh game, then open it.
R[4] = function()
    local fs = S.Open()
    M.wait(0.2)
    local ok, d = LabelsOk(true)
    local out = Res({}, "a window made later (the first open) is ours", fs:GetText() == WantLabel("known"), fs:GetText())
    Res(out, "its labels: known spell ours, no source or unknown word whole English", ok, d)
    local fonts = {}
    for _, id in ipairs(IDS) do
        local t = S.boxes[id].Text
        local cyr = t:GetText():find("[\208-\209]") ~= nil
        if cyr ~= CyrFont(t) then fonts[#fonts + 1] = id end
    end
    Res(out, "a label in Cyrillic has a Cyrillic font, an English one keeps its game font", #fonts == 0, table.concat(fonts, ","))
    Res(out, "the variant dropdown's text stays English on purpose (the addon reads it back and compares it)",
        S.drop.Text:GetText() == T.dropdown, S.drop.Text:GetText())
    Res(out, "the icon markup of each Ukrainian label is whole", S.boxes.words.Text:GetText():find(S.ICON, 1, true) == 2, S.boxes.words.Text:GetText())
    return out
end

R[5] = function()
    local out = {}
    local mine, unknown, bare = M.say(T.say), M.say("Wibble plonk"), M.print(T.say)
    local warn = M.warn("Invalid plonk flag")
    Res(out, "an Info print: its colour and prefix kept, the rest ours", mine == PRE .. UK.say .. POST, mine)
    Res(out, "an Info print of an unknown text is left alone", unknown == PRE .. "Wibble plonk" .. POST, unknown)
    Res(out, "the same text without its prefix is left alone", bare == T.say, bare)
    Res(out, "a developer Warn line stays English", warn == "|cffffd200!SAO! -mod- Invalid plonk flag|r", warn)
    return out
end

R[6] = function()
    local out = {}
    S.Tip()
    Res(out, "a tooltip line from its files is ours", M.Tip1() == UK.tip, M.Tip1())
    GameTooltip:SetOwner(UIParent) GameTooltip:AddLine(T.tip) GameTooltip:Show()
    Res(out, "the same line from other code stays English", M.Tip1() == T.tip, M.Tip1())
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
    S.Redraw() M.wait(0.1)
    Res(out, "turned on in a fight: ours when the fight ends", Is(Texts(), UK) and LabelsOk(true), Show(Texts()))
    return out
end

-- Toggle: the addon sets a label again and its colour; a source that waits then answers.
R[8] = function()
    local out = {}
    S.Toggle(S.boxes.words, false) S.Toggle(S.boxes.words, true)
    Res(out, "a label set again on a toggle stays ours", S.boxes.words.Text:GetText() == WantLabel("words"), S.boxes.words.Text:GetText())
    waiting = true
    Forget()
    S.Toggle(S.boxes.known, true)
    local while_waiting = S.boxes.known.Text:GetText()
    waiting = false                                -- the source answers now; nothing is forgotten by hand
    S.Toggle(S.boxes.known, true)
    M.wait(0.2)
    Res(out, "a spell name the source has not answered yet: whole English, ours once it answers",
        while_waiting == S.boxes.known.row.text and S.boxes.known.Text:GetText() == WantLabel("known"),
        tostring(while_waiting) .. " | " .. tostring(S.boxes.known.Text:GetText()))
    Res(out, "the label in English keeps a spell name no source has", S.boxes.other.Text:GetText() == S.boxes.other.row.text, S.boxes.other.Text:GetText())
    return out
end

-- The two popups made on the first ask.
R[9] = function()
    local out = {}
    S.Ask("SAO_DISABLE_GAME_ALERT")
    local p = M.popup()
    Res(out, "popup of one whole text: ours, the game's YES / NO buttons ours too", p and p.text == UK.pop and
        M.buttons(p, "YES", "NO", true), p and (p.text .. "|" .. tostring(p.b1) .. "|" .. tostring(p.b2)))
    S.Ask("SAO_RESET_SETTINGS")
    local q = M.popup()
    Res(out, "popup of game words only: left to the game, its buttons too", q and q.text == "Reset all?" and
        M.buttons(q, "OKAY", "CANCEL", false), q and (q.text .. "|" .. tostring(q.b1) .. "|" .. tostring(q.b2)))
    Uadd("off")
    S.Ask("SAO_DISABLE_GAME_ALERT")
    local e = M.popup()
    Uadd("on")
    Res(out, "off: the popup is English, buttons too", e and e.text == T.pop and M.buttons(e, "YES", "NO", false), e and e.b1)
    return out
end

-- The overlay's countdown: digits only, NumberFontNormal, never ours.
R[10] = function()
    local f = CreateFrame("Frame", "SpellActivationOverlayCountdownStand", UIParent)
    local fs = f:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    fs:SetText(5)
    M.wait(0.2)
    return Res({}, "the countdown keeps NumberFontNormal and its digits", fs:GetFontObject() == NumberFontNormal and tostring(fs:GetText()) == "5",
        tostring(fs:GetText()))
end

-- Labels the module leaves English on purpose: a known spell name with a part that has no word of ours (game globals the
-- addon glues in: Recently Updated, Weapon Enchantment, Damager), two spells joined by "Both", a debuff-removed text.
R[11] = function()
    local out, I, K, G = {}, S.ICON, S.SPELLS.known, S.SPELLS.glow
    local ok, removed = pcall(string.format, rawget(_G, "ACTION_SPELL_AURA_REMOVED_DEBUFF") or "%s removed", G)
    local cases = {
        { "Recently Updated", " " .. I .. K .. " (" .. (rawget(_G, "KBASE_RECENTLY_UPDATED") or "Recently Updated") .. ")" },
        { "Weapon Enchantment", " " .. I .. K .. " (" .. (rawget(_G, "WEAPON_ENCHANTMENT") or "Weapon Enchantment") .. ")" },
        { "Damager", " " .. I .. K .. " (" .. (rawget(_G, "DAMAGER") or "Damager") .. ")" },
        { "Both", " " .. I .. K .. " (Both " .. K .. " and " .. G .. ")" },
        { "debuff removed", " " .. I .. K .. " (" .. (ok and removed or "removed") .. ")" },
    }
    local bad = {}
    for _, c in ipairs(cases) do
        local cb = CreateFrame("CheckButton", nil, S.panel)
        cb:SetSize(24, 24)
        cb.Text = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        cb.Text:SetText(c[2])
        S.Toggle({ Text = cb.Text, row = { text = c[2] } }, true)
        M.wait(0.1)
        if cb.Text:GetText() ~= c[2] or CyrFont(cb.Text) then bad[#bad + 1] = c[1] .. "=" .. tostring(cb.Text:GetText()) end
    end
    Res(out, "labels the module leaves English on purpose stay whole English in their game font", #bad == 0, table.concat(bad, " ; "))
    INVTYPE_TRINKET = INVTYPE_TRINKET or "Trinket" local tr = ns.Labels.Read(" " .. I .. K .. " (" .. INVTYPE_TRINKET .. ")")
    Res(out, "a trinket part: the glossary's word", tr == " " .. I .. SP[K] .. " (" .. U.Glossary.Text("gear.trinket") .. ")", tr)
    return out
end

-- Texts the addon glues from pieces (Words.lua GLUED), built from the real pieces Python reads at run time (M.EN, by key).
R[12] = function()
    local E, D, C, out = M.EN, ns.SAO, ns.Chat, {}
    if not (E and E["Code.77050af9"]) then return Res(out, "glued texts", nil, "SKIP: addon not readable") end
    local path = string.format("%s > %s > %s", rawget(_G, "OPTIONS") or "Options", rawget(_G, "COMBAT_LABEL") or "Combat",
        rawget(_G, "SPELL_ALERT_OPACITY") or "Spell Alert Opacity")
    local function Chat(a, b) return "|cff66bbffSAO: " .. a .. "\n" .. b .. "|r" end
    local pop, later = E["Code.77050af9"] .. E["Code.ef2f4aff"], string.format(E["Code.d73a7cbf"] .. E["Code.79f64a1b"], path)
    local want = string.format(D["Code.d73a7cbf"] .. D["Code.79f64a1b"], path)
    local size = E["Code.f547a91e"] .. " (|cFFFF8000" .. E["Code.0b880c2f"] .. "|r)"
    local p, l, z = C.PopText(pop), C.Line(Chat(E["Code.0f5ff5d9"], later)), ns.Words.Translate(size)
    Res(out, "the real glued popup text is whole Ukrainian, and flips back", p == D["Code.77050af9"] .. D["Code.ef2f4aff"]
        and C.PopEnglish(p) == pop, p)
    Res(out, "the real glued chat line is whole Ukrainian", l == Chat(D["Code.0f5ff5d9"], want), l)
    Res(out, "the real glued slider label is whole Ukrainian", z == D["Code.f547a91e"] .. " (|cFFFF8000" .. D["Code.0b880c2f"] .. "|r)", z)
    local odd = E["Code.77050af9"] .. "and now they wobble."     -- one piece unknown
    local la = C.Line(Chat(E["Code.0f5ff5d9"], E["Code.d73a7cbf"] .. "beside the gizmo"))
    Res(out, "one piece unknown: the popup and the chat line stay whole English", C.PopText(odd) == nil and la == nil,
        tostring(C.PopText(odd)) .. " | " .. tostring(la))
    local T2 = {} for k, v in pairs(D) do T2[k] = v end
    for _, g in ipairs(ns.Words.GLUED) do T2[g[1]] = nil end
    T2["Code.ef2f4aff"] = nil
    Res(out, "a piece with no row of ours: no row for its whole", ns.Words.Glue(T2, {}) == 3 and T2[ns.Words.GLUED[1][1]] == nil)
    return out
end

R[13] = function()
    local mt = getmetatable(ns.SAO)
    setmetatable(ns.SAO, { __index = function() error("sao: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.SAO, mt)
    M.wait(0.3) S.Redraw() M.wait(0.1)
    return Res({}, "5 errors turn the module off, English back", not ns.On() and Is(Texts(), T) and LabelsOk(false),
        tostring(ns.On()) .. " | " .. Show(Texts()))
end
