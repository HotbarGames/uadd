-- Steps 6-10 of flow_dbm.py (flow_dbm.lua has the helpers and steps 1-5; this file is loaded after it):
-- 6 the send path of a bar  7 auto option lines  8 combat  9 no data, a spell with no source  10 warnings with the
-- spell first and a player or count after it  11 5 errors.
-- No English of Deadly Boss Mods here: the stand-in's texts are read from DBM_CoreStandIn.T.
local H = HARNESS
local M = H.dbm
local R, h = M.R, M.h
local Res, Show, Uadd, Drawn, CyrFont, Same = h.Res, h.Show, h.Uadd, h.Drawn, h.CyrFont, h.Same
local Board, BoardWant, En, Ua, Fill, Inner = h.Board, h.BoardWant, h.En, h.Ua, h.Fill, h.Inner
local UK, SPUK, BOSSUK, Seen = h.UK, h.SPUK, h.BOSSUK, h.Seen

local function Click(S, b)                              -- Shift+click with the hold key not begun (the click is at once)
    H.keys.SHIFT = true
    M.sentLog = {}
    S.ClickBar(b)
    H.keys.SHIFT = false
    return M.sentLog[1]
end

-- Another text drawn over ours past our SetText hook (the FontString's own method; rec kept), then ours back.
local function Under(fs, t, secret)
    local set = H.Widget.SetText                        -- the shared method table (flow_dbm.lua), no hook of ours on it
    set(fs, t)
    if secret then H.secret[t] = true H.Secret(true) end
    local ok, got = pcall(fs.GetText, fs)
    if secret then H.Secret(false) end
    set(fs, M.ns.Swap.Ours(fs).uk)
    return ok and got
end

-- What the addon reads from a bar whose drawn text changed under us: other Cyrillic gives the English (send safety),
-- new English and a secret value come back as they are (U.Plain first: no compare or find on a secret).
local function Over(out, b, en)
    local r = M.ns.Swap.Ours(b.name)
    if not r then return Res(out, "a bar shows ours with a record (for the under-us cases)", false, tostring(Seen(b.name))) end
    local other, latin, sec = "Інший напис зверху", "Plonk wibble zork", "Таємний напис"
    local got = Under(b.name, other)
    Res(out, "other Cyrillic drawn over ours: the addon reads the English", got == en, tostring(got))
    got = Under(b.name, latin)
    Res(out, "new English drawn: the addon reads it as it is", got == latin, tostring(got))
    got = Under(b.name, sec, true)
    Res(out, "a secret value drawn: back as it is, no error", rawequal(got, sec), tostring(got))
    Res(out, "ours drawn again after the under-us cases", Seen(b.name) == r.uk and b.name:GetText() == en, tostring(Seen(b.name)))
end

-- The send paths: Shift+click on a bar reads its text back and sends it; the announce hook reads it back too.
R[6] = function()
    local S, ns = M.S, M.ns
    local out = {}
    local en, uk = En("bar"), Ua("bar")
    local b = S.bars[1]
    local sent = Click(S, b)
    local shown = Seen(b.name)
    Res(out, "Shift+click on a bar: the bar shows ours, the line sent is English", shown == uk and sent == en .. " 0:30|RAID",
        tostring(shown) .. " | " .. tostring(sent))
    Res(out, "the announce hook's text (faction + bar text) is English too", S.AnnounceHook(b) == "Horde: " .. en .. "  0:30"
        and Seen(b.name) == uk, S.AnnounceHook(b))
    Res(out, "the module's probes: said English, drawn ours, covered", ns.Swap.Said(b.name) == en and ns.Swap.Drawn(b.name) == uk
        and ns.Swap.Covered(b.name), tostring(ns.Swap.Said(b.name)) .. " | " .. tostring(ns.Swap.Drawn(b.name)))
    Res(out, "the bar is found by its English id", S.byId[en] == b and b.id == en, tostring(b.id))
    Over(out, b, en)
    S.CancelBar(en)                                     -- a reused bar frame (cancel, new bar)
    local id2 = En("bar", "Wobblefire")
    local b2 = S.NewBar(id2, id2)
    M.wait(0.2)
    sent = Click(S, b2)
    Res(out, "a reused bar frame: ours drawn, English sent", b2 == b and Seen(b2.name) == Ua("bar", "Wobblefire")
        and sent == id2 .. " 0:30|RAID", tostring(sent) .. " | " .. tostring(Seen(b2.name)))
    local id3 = En("bar", S.NOSPELL)                     -- a spell no source knows
    local b3 = S.NewBar(id3, id3)
    M.wait(0.2)
    sent = Click(S, b3)
    Res(out, "a bar with a spell no source knows: whole English drawn and sent", Seen(b3.name) == id3
        and sent == id3 .. " 0:30|RAID", tostring(Seen(b3.name)))
    local pizza = "my pizza"                            -- the player's own text: id, label and sent line as typed
    local b4 = S.NewBar(pizza, pizza)
    M.wait(0.2)
    sent = Click(S, b4)
    Res(out, "a player's bar text stays as typed, drawn and sent", Seen(b4.name) == pizza and sent == pizza .. " 0:30|RAID",
        tostring(Seen(b4.name)))
    M.key(true) M.sentLog = {} S.ClickBar(b2)            -- held: English drawn and sent
    local held = { Seen(b2.name), M.sentLog[1] }
    M.key(false)
    Res(out, "hold key: the bar shows English and sends English", held[1] == id2 and held[2] == id2 .. " 0:30|RAID", Show(held))
    S.CancelBar(id3) S.CancelBar(pizza) S.CancelBar(id2)
    S.NewBar(en, en)                                     -- bar 1 back as the other steps know it
    M.wait(0.2)
    Uadd("off")
    sent = Click(S, S.byId[en])
    Res(out, "off: English drawn and sent, our field gone", sent == en .. " 0:30|RAID" and not ns.Swap.Covered(S.byId[en].name),
        tostring(sent))
    Uadd("on")
    return out
end

-- Options: an auto option line (spell link), a boss name glued after a line break, a spell or boss no source knows.
R[7] = function()
    local S, T = M.S, M.T
    local out = {}
    local sp, no = S.SpellOption("Wobblefire"), S.SpellOption(S.NOSPELL)
    local bo, nb = S.BossOption(S.BOSS), S.BossOption(S.NOBOSS)
    M.wait(0.3)
    local want_sp = UK.optSpell:format(S.Link(9001, SPUK.Wobblefire))
    local want_bo = UK.modOn:format("|n|cFFFFFFFF" .. BOSSUK[S.BOSS])
    Res(out, "auto option line: the line and the spell inside the link are ours, the link kept", Inner(sp) == want_sp, Inner(sp))
    Res(out, "auto option line: a spell no source has keeps the whole line English", Inner(no) == Fill(T.optSpell, S.Link(9001, S.NOSPELL)), Inner(no))
    Res(out, "a boss name glued after a line break: both ours, the break and colour kept", Inner(bo) == want_bo, Inner(bo))
    Res(out, "an unknown boss: the whole label stays English", Inner(nb) == T.modOn:format("|n|cFFFFFFFF" .. S.NOBOSS), Inner(nb))
    local okF, f = pcall(sp.GetFont, sp, "p")
    Res(out, "the label's paragraph is in a Cyrillic font (read back)", okF and f and UADD.IsCyrFont(f) and true or false, tostring(f))
    M.key(true)
    local held = { Inner(sp), Inner(bo) }
    M.key(false)
    Res(out, "hold key: both lines English while held", held[1] == Fill(T.optSpell, S.Link(9001, "Wobblefire"))
        and held[2] == T.modOn:format("|n|cFFFFFFFF" .. S.BOSS), Show(held))
    Res(out, "hold key: ours again on release", Inner(sp) == want_sp and Inner(bo) == want_bo, Inner(sp))
    Uadd("off")
    local off = { Inner(sp), Inner(bo), Inner(S.opt.html) }
    Uadd("on")
    Res(out, "off: the HTML labels are English", off[1] == Fill(T.optSpell, S.Link(9001, "Wobblefire")) and off[3] == T.check, Show(off))
    Res(out, "no mixed line, no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    return out
end

R[8] = function()
    local S, T, ns = M.S, M.T, M.ns
    local out = {}
    H.combat = true                                      -- a fight: warnings, bars, chat and a label made in it
    local ok, err = pcall(function()
        S.Warn(En("warn", "Wobblefire")) S.NewBar("fight", En("bar", "Wobblefire")) S.Say(T.say)
        S.SpellOption("Quixbolt") S.Redraw() M.wait(0.2)
    end)
    local fine = { Seen(S.warn[1]), Seen(S.bars[#S.bars].name) }
    local whole = (fine[1] == En("warn", "Wobblefire") or fine[1] == Ua("warn", "Wobblefire"))
        and (fine[2] == En("bar", "Wobblefire") or fine[2] == Ua("bar", "Wobblefire"))
    Res(out, "combat: warnings, a bar, a chat line and a label raise no error, each whole English or whole ours", ok and whole and ns.On(),
        tostring(err) .. " | " .. Show(fine))
    Res(out, "combat: no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(1.3)
    S.CancelBar("fight")
    M.build() M.wait(0.3)
    Res(out, "combat over: ours again", Same(Board(), BoardWant("uk")), Show(Board()))
    Uadd("off")                                          -- turned on in a fight: ours when the fight ends
    H.combat = true
    Uadd("on")
    H.combat = false
    H.fire("PLAYER_REGEN_ENABLED")
    M.wait(1.3)
    Res(out, "turned on in a fight: ours when the fight ends", Same(Board(), BoardWant("uk")), Show(Board()))
    return out
end

-- A text with no data, a spell with no source: whole English, in the addon's own font.
R[9] = function()
    local S, T = M.S, M.T
    local out = {}
    S.Warn(T.missing)
    S.Special(En("special", S.NOSPELL))
    S.Warn(En("warn", S.NOSPELL))
    local w, sp = S.warn[1], S.spec[1]
    Res(out, "a warning with no data stays whole English", Seen(S.warn[2]) == T.missing and not CyrFont(S.warn[2]), tostring(Seen(S.warn[2])))
    Res(out, "a spell no source has: the whole warning stays English, in the addon's font", Seen(w) == En("warn", S.NOSPELL)
        and not CyrFont(w), tostring(Seen(w)))
    Res(out, "the same for a special warning", Seen(sp) == En("special", S.NOSPELL) and not CyrFont(sp), tostring(Seen(sp)))
    S.Special(En("special", "Quixbolt"), T.note)         -- a player's note glued at the end
    local line = Seen(S.spec[1])
    Res(out, "a special warning with the player's note: whole English, or ours with the note as typed",
        line == En("special", "Quixbolt") .. " (" .. T.note .. ")" or line == Ua("special", "Quixbolt") .. " (" .. T.note .. ")", tostring(line))
    Res(out, "no mixed line, no Cyrillic in a Latin font", #Drawn() == 0, table.concat(Drawn(), "; "))
    S.Warn(En("warn")) S.Special(En("special", "Wobblefire"))
    return out
end

-- Warnings as Announce.lua draws them: the spell FIRST, then a player (recoloured, maybe a raid icon) or a count.
local TW = { target = { "%s плонкає >%%s<", "nf" }, tcount = { "%s (%%d) плонкає >%%s<", "nvf" }, scount = { "%s хитає (%%d)", "nv" },
    middle = { "Хитай %s, плонкай зараз", "n" }, vmid = { "%%d хитань від %s тут", "vn" }, mrun = { "Хитай %s на >%%s< зараз", "nf" },
    plain = { "%s на %%s - хитайся геть", "nf" } }
local function Flat(tpl) return (tpl:gsub(">(%%%%s)<", "%1"):gsub("%%%%", "%%")) end   -- the key: >%s< read as %s
R[10] = function()
    local S, ns, U = M.S, M.ns, UADD
    local out = {}
    for k, v in pairs(TW) do
        ns.DBM["Code." .. U.Hash(Flat(S.T[k]))], ns.SORT["Code." .. U.Hash(Flat(S.T[k]))] = Flat(v[1]), v[2]
    end
    ns.Words.Forget()
    local function Try(k, spell, ...) S.WarnAt(S.T[k], spell, ...) return Seen(S.warn[1]), S.warn[1]:GetText() end
    local seen, said = Try("target", "Quixbolt", S.NAME)
    local want = S.Drawn(TW.target[1], SPUK.Quixbolt, S.NAME)
    Res(out, "a warning, spell first, a player after it: ours, the name and its colours kept", seen == want, tostring(seen))
    Res(out, "the same warning reads back English (send safety)", said == S.Drawn(S.T.target, "Quixbolt", S.NAME), tostring(said))
    seen = Try("tcount", "Wobblefire", 3, "Wibbler")
    want = S.Drawn(TW.tcount[1], SPUK.Wobblefire, 3, "Wibbler")
    Res(out, "spell first, a count, a player with a raid icon: ours", seen == want, tostring(seen))
    seen = Try("scount", "Quixbolt", 2)
    Res(out, "spell first, a count after it, no player: ours", seen == S.Drawn(TW.scount[1], SPUK.Quixbolt, 2), tostring(seen))
    seen = Try("middle", "Wobblefire")
    Res(out, "a spell in the middle, nothing else: ours", seen == S.Drawn(TW.middle[1], SPUK.Wobblefire), tostring(seen))
    seen = Try("vmid", "Quixbolt", 4)
    Res(out, "a count first, the spell in the middle: ours", seen == S.Drawn(TW.vmid[1], SPUK.Quixbolt, 4), tostring(seen))
    seen = Try("mrun", "Wobblefire", S.NAME)
    Res(out, "the spell in the middle, a player after it: ours", seen == S.Drawn(TW.mrun[1], SPUK.Wobblefire, S.NAME), tostring(seen))
    seen = Try("plain", "Wobblefire", S.NAME)
    Res(out, "spell first, a player not recoloured after it: ours", seen == S.Drawn(TW.plain[1], SPUK.Wobblefire, S.NAME), tostring(seen))
    seen = Try("middle", S.NOSPELL)
    Res(out, "a spell no source has in the middle: whole English", seen == S.Drawn(S.T.middle, S.NOSPELL), tostring(seen))
    seen = Try("target", S.NOSPELL, S.NAME)
    Res(out, "a spell no source has: the whole warning stays English", seen == S.Drawn(S.T.target, S.NOSPELL, S.NAME), tostring(seen))
    seen = Try("target", "Quixbolt", "Quix and wobbly others")
    Res(out, "English words in the player's slot: the whole warning stays English",
        seen == S.Drawn(S.T.target, "Quixbolt", "Quix and wobbly others"), tostring(seen))
    for _ = 1, 3 do S.Warn(En("warn")) end               -- the warning lines back as the other steps know them
    return out
end

R[11] = function()
    local S, ns = M.S, M.ns
    local mt = getmetatable(ns.DBM)
    setmetatable(ns.DBM, { __index = function() error("dbm: planted error") end })
    for i = 1, 6 do pcall(ns.Words.Translate, "Plonk wibble " .. i) end
    setmetatable(ns.DBM, mt)
    M.wait(0.3) S.Redraw() S.Warn(En("warn")) M.wait(0.1)
    local b = Board()
    return Res({}, "5 errors turn the module off, English back", not ns.On() and Same(b, BoardWant("en")),
        tostring(ns.On()) .. " | " .. Show(b))
end
