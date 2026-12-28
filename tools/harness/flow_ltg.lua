-- Helpers and steps 1-6 for flow_ltg.py: the real pinned Last Target on tools/harness/ltg/game.lua, with the real
-- UADD_LastTarget. HARNESS.ltg.R[n]() runs step n and returns a list of {name, ok, detail}. Steps 7-12: flow_ltg2.lua.
-- The name source is a stand-in (names below; M.source = "off": it knows nobody, "wait": "not now", as in a fight);
-- the real ones are flow_ltg.py's sources().
local H, G = HARNESS, HARNESS.ltw
local M, R = {}, {}
H.ltg, M.R = M, R

M.NPC = { [448] = "Гризлик", [449] = "Їжачник" }     -- made up; the game's names: Zorpnak (448), Plonkus (449)
-- Players' accented names: é is in our file; Ł and ž are not, but the game's Latin file has them; ř and ě are in
-- neither (M.letters, flow_ltg3.lua).
M.PLAYER, M.POLISH, M.CZECH = "Zoé", "Łužan", "Bořěk"

local LT, U, ns
function M.init(real)                                 -- real: the real name sources stay
    LT, U, ns = H.nsFor("LastTarget"), UADD, H.ns.UADD_LastTarget
    M.LT, M.U, M.ns = LT, U, ns
    if real then return end
    U.UALL.Npc = function(_, id)
        if M.source == "off" then return nil end
        if M.source == "wait" then return nil, true end
        if M.source == "throw" then error("made-up source error") end
        return M.NPC[id]
    end
end

function M.lists() return LastTargetCharDB or LastTargetDB end   -- each character's own since 1.1.0
function M.wait(s) for _ = 1, math.ceil(s / 0.05 - 1e-6) do H.step(0.05) end end
function M.key(down)
    H.keys.SHIFT = down
    H.fire("MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    M.wait(0.4)
end
function M.uadd(cmd) SlashCmdList.UADD("ltg " .. cmd) M.wait(0.1) end
function M.open(yes) if LT.window == nil or LT.window:IsShown() ~= yes then LT.ToggleWindow() end M.wait(0.1) end
function M.tab(i) for _, name in ipairs({ i == 2 and "seen" or "saved" }) do LastTargetDB.tab = name LT.RefreshWindow() end end

function M.cyr(t) return type(t) == "string" and t:find("[\208\209\210]") ~= nil end
local function Path(fs) return (fs:GetFont()) end
M.path = Path

-- Every text shown in a frame and below it: { fs, text }. The name field and the «Last Target» title are out.
function M.shown(root, out)
    out = out or {}
    for _, r in ipairs({ root:GetRegions() }) do
        local t = r.__type == "FontString" and r:IsVisible() and r:GetText()
        if t and t ~= "" and t ~= "Last Target" and root.__type ~= "EditBox" then out[#out + 1] = { r, t } end
    end
    for _, c in ipairs({ root:GetChildren() }) do
        if c:IsShown() then M.shown(c, out) end
    end
    return out
end
local function Words(t) return #(t:gsub("[%d%.%?%s]", "")) > 0 end        -- "1." and "?" are no words

-- What is wrong with the window when it should be all ours ("uk") or all another language ("en"); nil when nothing.
-- names: the texts that may stay as they are (players). font: "ours" or "own", what every label's font must be.
function M.wrong(want, names, font)
    local n, list = 0, M.shown(LT.window)
    names = setmetatable({ [M.PLAYER] = true, [M.POLISH] = true, [M.CZECH] = true, Wobblepaw = true }, { __index = names })
    for _, x in ipairs(list) do
        local fs, t = x[1], x[2]
        local ok = not Words(t) or names[t] or M.cyr(t) == (want == "uk")
        if not ok then return want .. ": " .. t end
        if want == "uk" and M.cyr(t) and not U.IsCyrFont(Path(fs)) then return "font " .. tostring(Path(fs)) .. ": " .. t end
        if font == "own" and U.IsCyrFont(Path(fs)) then return "our font is left: " .. t end
        if font == "ours" and M.cyr(t) ~= true and Words(t) and not names[t] and not U.IsCyrFont(Path(fs)) then
            return "not our font: " .. t
        end
        n = n + 1
    end
    if n < 15 then return "only " .. n .. " texts" end
end
function M.keptCount() local n = 0 for _ in pairs(ns.Kept) do n = n + 1 end return n end
function M.said(fn) local n = #H.chat fn() return H.chat[n + 1] or "" end

-- Hooks or a hand-set font of ours on a game's own line.
function M.touched(fs)
    if G.hooked[fs] then return "hook on " .. G.hooked[fs] end
    for _, k in ipairs({ "SetText", "SetFont", "SetFontObject", "__hand" }) do
        if rawget(fs, k) and not (G.guarded[fs] and k:find("^SetFont")) then return k end
    end
    if U.IsCyrFont(Path(fs)) then return "font" end
    return nil
end
local function List() local out = {} return out, function(name, ok, d) out[#out + 1] = { name, ok and true or false, d ~= nil and tostring(d) or "" } end end
M.List = List
local function Tip() return table.concat(G.tip(), " / ") end
M.Tip = Tip
-- The open tooltip: which of its lines (but for `free`, plain text) are not in the wanted language.
function M.tipWrong(want, free)
    local lines = G.tip()
    if #lines == 0 then return "no lines" end
    for i, t in ipairs(lines) do
        if t ~= "Last Target" and not (free and free[t]) and M.cyr(t) ~= (want == "uk") then return want .. ": " .. t end
        local bad = M.touched(G.line(i))
        if bad then return "line " .. i .. " has our " .. bad end
    end
end
local function Row(i)                                -- the list's row i: its label
    local rows = {}
    for _, b in ipairs(LT.pingButtons) do if rawget(b, "name") and rawget(b, "kind") then rows[#rows + 1] = b end end
    return rows[i].name, rows[i]
end
M.Row = Row
function M.save(kind, name, id) G.target(kind, name, id) LT.Report(LT.SaveTarget()) M.wait(0.1) end
function M.guide(on) LastTargetDB.learned = not on LT.RefreshWindow() M.wait(0.1) end

R[1] = function()                                    -- all of it is ours, in our font
    local out, Res = List()
    M.wait(5)
    local hello = table.concat(H.chat, "\n")
    Res("the greeting is ours", hello:find(ns.TEXTS.hello, 1, true), hello:sub(-150))
    Res("the bubble is ours", LT.bubble and M.cyr(M.shown(LT.bubble)[1][2]), "")
    M.save("npc", "Zorpnak", 448)
    M.open(true)
    M.guide(true)
    Res("the window and its guide", not M.wrong("uk"), M.wrong("uk"))
    M.tab(2) M.wait(0.1)
    Res("its second tab", not M.wrong("uk"), M.wrong("uk"))
    M.tab(1)
    G.none()
    LT.lastSeen = nil
    LT.Report(LT.SaveTyped("  "))
    M.wait(0.1)
    Res("a status line", not M.wrong("uk"), M.wrong("uk"))
    local bad
    for key, text in pairs(ns.TEXTS) do if LT.L[key] ~= text then bad = key end end
    Res("each text by its key is ours", not bad, bad)
    Res("a slot with a text of its own", LT.L.step2:format(LT.L.save):find(ns.TEXTS.save, 1, true)
        and M.cyr(LT.L.step3Pad:format(LT.L.barPing)), "")
    Res("Status says so", ns.Status():find("українською", 1, true), ns.Status())
    return out
end

R[2] = function()                                    -- an NPC, then an accented player in the same row, and back
    local out, Res = List()
    M.open(true)
    M.save("npc", "Zorpnak", 448)
    local row = Row(1)
    Res("an NPC is shown by its Ukrainian name", row:GetText() == M.NPC[448] and U.IsCyrFont(Path(row)), row:GetText())
    M.save("player", M.PLAYER)
    Res("a player in that row: the name as it is", row:GetText() == M.PLAYER, row:GetText())
    Res("the NPC moved a row down", Row(2):GetText() == M.NPC[448], Row(2):GetText())
    M.save("npc", "Plonkus", 449)
    Res("and back to an NPC", row:GetText() == M.NPC[449] and U.IsCyrFont(Path(row)), row:GetText())
    Res("a player's name is never asked for", LT.ShownName(M.PLAYER, LT.L) == M.PLAYER, "")
    M.NPC[448], M.source = "Zorpnak", nil            -- a source with no Ukrainian for it
    LT.RefreshWindow()
    Res("an NPC the source has in English", Row(3):GetText() == "Zorpnak", Row(3):GetText())
    M.NPC[448] = "Гризлик"
    LT.RefreshWindow()
    local body = G.macros[GetMacroIndexByName("TargetPing")].body
    Res("the macro keeps the game's name", body:find("/targetexact Plonkus", 1, true) and not M.cyr(body), body)
    local ua = false
    for _, list in ipairs({ M.lists().recent, M.lists().seen }) do
        for _, e in ipairs(list) do ua = ua or M.cyr(e.name) end
    end
    Res("the saved lists keep the game's names", not ua, "")
    M.save("pet", "Wobblepaw", 448)
    Res("a pet keeps the name its player gave", row:GetText() == "Wobblepaw", row:GetText())
    return out
end

R[3] = function()                                    -- its options page, a frame of its own, and the language list
    local out, Res = List()
    local page = G.page
    local function Page(cyr, ours)                   -- what is wrong: its three labels, and the game's dropdown
        local n = 0
        for _, x in ipairs(M.shown(page.frame)) do
            local fs, t = x[1], x[2]
            if fs == page.drop.Text then
                if M.touched(fs) then return "the dropdown has our " .. M.touched(fs) end
            else
                n = n + 1
                if M.cyr(t) ~= cyr then return "text: " .. t end
                if U.IsCyrFont(Path(fs)) ~= ours then return "font " .. tostring(Path(fs)) .. ": " .. t end
            end
        end
        if n ~= 3 then return n .. " labels" end
    end
    page.open()
    M.wait(0.1)
    Res("its three labels in Ukrainian, in our font", not Page(true, true), Page(true, true))
    H.hover(page.box())
    M.wait(0.1)
    Res("the box's tooltip", M.cyr(G.tip()[1]) and not M.touched(G.line(1)), G.tip()[1])
    H.unhover(page.box())
    M.key(true)
    Res("held: English on the page, still in our font", not Page(false, true), Page(false, true))
    M.key(false)
    Res("released: ours", not Page(true, true), Page(true, true))
    M.uadd("off")
    Res("off: English in its own font", not Page(false, false), Page(false, false))
    M.uadd("on")
    Res("on: ours", not Page(true, true), Page(true, true))
    local names = {}
    local keeps = false
    for i, fs in ipairs(page.menu()) do names[i], keeps = fs:GetText(), keeps or ns.Kept[fs] ~= nil end
    Res("the list's rows are the game's: none is kept as a label of its own", #names > 1 and not keeps, #names)
    M.wait(0.1)
    local list = table.concat(names, ", ")
    Res("«Українська» is in its language list", list:find("Українська", 1, true) and list:find("Deutsch", 1, true), list)
    Res("the open list: no call the game forbids", #H.compositor.bad == 0, H.compositor.bad[1])
    H.compositor.close()
    M.wait(0.1)
    page.menu()
    M.key(true)
    local n = 0
    for _, fs in ipairs(H.compositor.rows()) do if M.cyr(fs:GetText()) then n = n + 1 end end
    M.key(false)
    H.compositor.close()
    Res("held: our language is not in the list", n == 0, n)
    page.close()
    return out
end

R[4] = function()                                    -- a fight: the source says "not now", then after it
    local out, Res = List()
    M.save("npc", "Zorpnak", 448)
    M.open(false)
    G.fight(true)
    M.source = "wait"
    M.open(true)
    local names = { Zorpnak = true, Plonkus = true, [M.PLAYER] = true }
    Res("in a fight the words are ours, the names the game's", not M.wrong("uk", names), M.wrong("uk", names))
    Res("the row has the game's name", Row(1):GetText() == "Zorpnak", Row(1):GetText())
    M.key(true)
    Res("the hold key does nothing in a fight", not M.wrong("uk", names), M.wrong("uk", names))
    M.key(false)
    G.secret()
    LT.Report(LT.SaveTarget())
    M.wait(0.1)
    Res("a secret name: our words, no error", not M.wrong("uk", names), M.wrong("uk", names))
    G.none()
    LT.Report(LT.SaveEntry(M.lists().recent[2]))
    local waits = M.LT.pending and M.LT.pending.name
    Res("a save in the fight waits, by the game's name", waits and not M.cyr(waits), waits)
    M.source = nil
    G.fight(false)
    M.wait(0.1)
    Res("after the fight the name is ours", Row(1):GetText() == M.NPC[448], Row(1):GetText())
    return out
end

R[5] = function()                                    -- the hold key, with a tooltip open
    local out, Res = List()
    M.open(true)
    M.save("npc", "Zorpnak", 448)
    M.guide(true)
    local players = {}
    for _, e in ipairs(M.lists().recent) do if e.kind == "player" then LT.Forget(M.lists().recent, e.name) end end
    for _, e in ipairs(M.lists().recent) do if e.kind == "player" then LT.Forget(M.lists().recent, e.name) end end
    LT.RefreshWindow()
    local label, row = Row(1)
    H.hover(row)
    M.wait(0.1)
    local free = { Zorpnak = true }
    Res("a row's tooltip: ours, with the game's name under it", not M.tipWrong("uk", free) and Tip():find("Zorpnak", 1, true),
        M.tipWrong("uk", free) or Tip())
    M.key(true)
    Res("held: the window is English, in our font", not M.wrong("en", players, "ours"), M.wrong("en", players, "ours"))
    Res("held: the NPC's name is the game's", label:GetText() == "Zorpnak", label:GetText())
    Res("held: the open tooltip is English", not M.tipWrong("en"), M.tipWrong("en") or Tip())
    M.save("npc", "Plonkus", 449)
    Res("held: what is drawn now is English too", not M.wrong("en", players, "ours"), M.wrong("en", players, "ours"))
    M.key(false)
    Res("released: ours", not M.wrong("uk"), M.wrong("uk"))
    Res("released: the tooltip too", not M.tipWrong("uk", { Zorpnak = true, Plonkus = true }), Tip())
    H.unhover(row)
    GameTooltip:SetOwner(UIParent)
    GameTooltip:AddLine("Wobbly gizmo")
    GameTooltip:Show()
    M.key(true) M.key(false)
    Res("another addon's tooltip is untouched", Tip() == "Wobbly gizmo" and not M.touched(G.line(1)), Tip())
    GameTooltip:Hide()
    return out
end

R[6] = function()                                    -- off and on, a hundred times
    local out, Res = List()
    M.open(true)
    M.uadd("off")
    Res("off: English, its own fonts", not M.wrong("en", nil, "own"), M.wrong("en", nil, "own"))
    Res("off: nothing is kept", M.keptCount() == 0, M.keptCount())
    Res("off: a chat line is English", not M.cyr(M.said(function() LT.Print("noRoom") end)), "")
    M.uadd("on")
    local kept = M.keptCount()
    Res("on: ours", not M.wrong("uk"), M.wrong("uk"))
    Res("on: a chat line is ours", M.cyr(M.said(function() LT.Print("noRoom") end)), "")
    for _ = 1, 100 do SlashCmdList.UADD("ltg off") SlashCmdList.UADD("ltg on") end
    M.wait(0.1)
    Res("a hundred times: ours", not M.wrong("uk") and M.keptCount() == kept, M.wrong("uk") or (kept .. " -> " .. M.keptCount()))
    M.uadd("off")
    Res("and off again: its own fonts", not M.wrong("en", nil, "own"), M.wrong("en", nil, "own"))
    M.uadd("on")
    return out
end
