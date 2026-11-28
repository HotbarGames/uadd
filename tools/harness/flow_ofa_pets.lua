-- Step 17 of flow_ofa.py (after flow_ofa.lua, whose helpers it uses): Hunter Pets > Families (the owner's shot,
-- 2026-11-28, the Bat page). Its box titles are "small caps" (UI.SmallCaps: one font string per letter group, so no
-- walk sees them); its family names, diets, abilities, beasts and zones come from its pet data (Data/HunterPets.lua,
-- Data/HunterPetTames.lua). Made-up English and data; game names through stubbed UADD.UALL routes (lesson 20).
local H = HARNESS
local M = H.ofa
local R, h = M.R, M.h
local CyrFont, Res, Key, Uadd = h.CyrFont, h.Res, h.Key, h.Uadd

-- ours no wider than its English (Caps.lua measures it, lesson 5); step 18 (flow_ofa_pets2.lua) one that is wider
local TITLE, TITLE_UK, STRANGE = "Wobble modifiers", "Хиткі зміни", "Plonk stranger box"

local function Chain(parent, n)
    local f = parent
    for _ = 1, n do f = CreateFrame("Frame", nil, f) end
    return f
end

local function Strings(f)
    local out = {}
    for _, r in ipairs({ f:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "FontString" then out[#out + 1] = r end
    end
    return out
end

-- A small-caps title: what shows (its English letters, or the twin of ours), its pieces' fonts Cyrillic or not.
local function Caps(holder)
    local en, twin = Strings(holder), nil
    for _, c in ipairs({ holder:GetChildren() }) do twin = c end
    local shown = {}
    local allEn = true
    for _, fs in ipairs(en) do if fs:IsShown() then shown[#shown + 1] = fs:GetText() else allEn = false end end
    local cyr = true
    if twin and twin:IsShown() then
        for _, fs in ipairs(Strings(twin)) do
            shown[#shown + 1] = fs:GetText()
            cyr = cyr and CyrFont(fs)
        end
    end
    return table.concat(shown), allEn and not (twin and twin:IsShown()), cyr
end
M.caps = Caps                                       -- for step 18 (flow_ofa_pets2.lua)

-- Another addon's wrapper of UI.SmallCaps, for the checks: it calls `below()` (looked up at each call). A chain that
-- comes back through it more than SPINS times in one title is a loop. Made of tail calls (`return f(...)`), a loop
-- never runs out of stack: the game freezes (2026-11-28, mutant capsoff ran --prove for 70 minutes). Here it throws,
-- so the title's check fails at once.
local SPINS, spins = 20, 0
local function Theirs(below, count)
    return function(...)
        spins = spins + 1
        if spins > SPINS then error("a loop through another addon's wrapper: the game would freeze", 0) end
        if count then count() end
        return below()(...)
    end
end

-- One title built through its UI.SmallCaps now: no error (a loop of ours is the client's "stack overflow", or a
-- freeze, game-breaking), and `twins` twins of ours in it (1 on, 0 off).
local function Build(host, text)
    spins = 0
    local ok, h = pcall(OneForAll.UI.SmallCaps, host, text or TITLE, 15, 11, { 1, 0.8, 0.2 })
    local kids = (ok and type(h) == "table" and h.GetChildren) and select("#", h:GetChildren()) or -1
    return ok, kids, ok and "" or tostring(h):sub(1, 160), ok and h
end

-- Install and undo in any order (lesson 37; 2026-11-28: step 14 swapped OneForAll.UI while on, our wrap stayed on the
-- old table, and the next install took our own function as its own: a stack overflow).
function M.capsOrder(out, host)
    local ns, F, own = H.ns.UADD_OneForAll, OneForAll, OneForAllStandIn.SmallCaps
    local function Call(what, twins)
        local ok, kids, err = Build(host)
        Res(out, what .. ": a title built, no loop, " .. twins .. " twin(s) of ours", ok and kids == twins, err .. " kids " .. kids)
    end
    ns.Caps.Install() ns.Caps.Install()
    Call("installed twice", 1)
    ns.Caps.Remove() ns.Caps.Remove()
    Res(out, "removed twice: its own UI.SmallCaps", F.UI.SmallCaps == own, "")
    ns.Caps.Install()
    for _ = 1, 100 do SlashCmdList.UADD("oneforall off") SlashCmdList.UADD("oneforall on") end
    Call("off/on 100 times", 1)
    local ui = F.UI
    F.UI = {}                                       -- its UI table swapped while on (as step 14 does)
    Uadd("off")
    Res(out, "its UI table swapped while on: off puts its own back on the table we wrapped", ui.SmallCaps == own, "")
    Uadd("on")
    F.UI = ui
    Uadd("off") Uadd("on")
    Call("its UI table back, off, on", 1)
    Uadd("off")
    Res(out, "its UI table back: off, its own UI.SmallCaps", F.UI.SmallCaps == own, "")
    Uadd("on")
    local under, calls = F.UI.SmallCaps, 0
    local theirs = Theirs(function() return under end, function() calls = calls + 1 end)
    F.UI.SmallCaps = theirs                         -- another addon wraps it after ours
    Uadd("off")
    Res(out, "a wrapper set after ours: off leaves theirs", F.UI.SmallCaps == theirs, "")
    calls = 0
    Call("off, theirs over ours", 0)
    Res(out, "off, theirs over ours: theirs called once, ours passes its own through", calls == 1, "calls " .. calls)
    Uadd("on")
    calls = 0
    Call("on over theirs over ours", 1)
    Res(out, "on over theirs: theirs called once a title", calls == 1, "calls " .. calls)
    Uadd("off")
    Res(out, "off over theirs: theirs back", F.UI.SmallCaps == theirs, "")
    F.UI.SmallCaps = under                          -- it lets go: back to what it saw (ours)
    Uadd("on")
    calls = 0
    Call("theirs let go, on", 1)
    Uadd("off")
    Res(out, "theirs let go: off, its own UI.SmallCaps, theirs never called", F.UI.SmallCaps == own and calls == 0,
        "calls " .. calls)
    Uadd("on")
    local mid = F.UI.SmallCaps                      -- theirs over ours, off, on (ours over theirs), and it lets go
    F.UI.SmallCaps = Theirs(function() return mid end, function() calls = calls + 1 end)
    Uadd("off") Uadd("on")
    F.UI.SmallCaps = mid                            -- while ours is on top of it: back to what it saw
    calls = 0
    Call("theirs let go while on", 1)
    Uadd("off")
    Res(out, "theirs let go while on: off, its own UI.SmallCaps, theirs never called",
        F.UI.SmallCaps == own and calls == 0, "calls " .. calls)
    Uadd("on")
end

-- The chaos shake (chaos_mods.py `_ofa`, lesson 21): odd texts through its UI.SmallCaps across off, on, the hold key
-- and a wrapper of another addon. Returns a list of problems (empty: fine).
function M.capsShake(seed)
    local ns, F, own = H.ns.UADD_OneForAll, OneForAll, OneForAllStandIn.SmallCaps
    local host = CreateFrame("Frame", nil, OneForAllFrame)
    local bad, state, under = {}, "on", nil
    local was = ns.OFA[Key(TITLE)]
    ns.OFA[Key(TITLE)] = TITLE_UK ns.Words.Forget()  -- a title of ours, so twins are built (and counted)
    local odd = { nil, "", ("Zorp "):rep(2000), "Хиткі модифікатори", "|cffff0000Wobble|r modifiers", "|", "%s %d",
        TITLE, TITLE .. " ", "  ", "\n" .. TITLE, 42 }
    local rnd = seed or 1
    local function Next(n) rnd = (rnd * 1103515245 + 12345) % 2147483648 return rnd % n + 1 end
    for i = 1, 300 do
        local act = Next(9)
        if act == 1 then SlashCmdList.UADD("oneforall off") state = "off"
        elseif act == 2 then SlashCmdList.UADD("oneforall on") state = "on"
        elseif act == 3 then M.key(true) elseif act == 4 then M.key(false)
        elseif act == 5 and not under then
            under = F.UI.SmallCaps
            local below = under
            F.UI.SmallCaps = Theirs(function() return below end)
        elseif act == 6 and under then F.UI.SmallCaps, under = under, nil
        else
            local text = odd[Next(13)]
            local ok, kids, err, h = Build(host, text)
            -- Cyrillic fed to its own code: its letters in its own Latin font are its own, not ours (the box check)
            if type(h) == "table" and type(text) == "string" and text:find("[\208\209]") then h:Hide() end
            if not ok and type(text) == "string" then bad[#bad + 1] = i .. " " .. state .. ": " .. err end
            if ok and kids > 1 then bad[#bad + 1] = i .. " " .. state .. ": " .. kids .. " twins" end
        end
    end
    M.key(false)
    if under then F.UI.SmallCaps = under end
    SlashCmdList.UADD("oneforall on") SlashCmdList.UADD("oneforall off")
    if F.UI.SmallCaps ~= own then bad[#bad + 1] = "after it all: off, not its own UI.SmallCaps" end
    SlashCmdList.UADD("oneforall on")
    local ok, kids, err = Build(host)
    if not (ok and kids == 1) then bad[#bad + 1] = "after it all: a title of ours not built " .. err .. " " .. kids end
    host:Hide()
    ns.OFA[Key(TITLE)] = was ns.Words.Forget()
    return table.concat(bad, "; ")
end

R.pets = function()
    local out = {}
    M.inject()
    local ns = H.ns.UADD_OneForAll
    local U, F, UA = UADD, OneForAll, UADD.UALL
    for en, uk in pairs({ [TITLE] = TITLE_UK, Dungeon = "Підземелля", Plonkfruit = "Плонкфрукти",
        Wobblemeat = "Хитке м'ясо" }) do
        ns.OFA[Key(en)] = uk
    end
    local old = { F.PET_FAMILIES, F.PET_ABILITIES, F.PET_TAMES_EXTRA, F.PET_RARES, UA.Npc, UA.Text, UA.Spell, UA.Zone }
    F.PET_FAMILIES = { { name = "Wobblebat", diet = { "Plonkfruit", "Gizmofungus" }, abilities = { "Wobble Bite" },
        tames = { { name = "Wobble Screecher", level = "38-39", zone = "Plonk Plaguelands" },
            { name = "Gizmo Screecher", level = "40", zone = "Gizmo Depths (Dungeon)" } } },
        { name = "Gizmobat", diet = { "Plonkfruit", "Wobblemeat" }, abilities = { "Gizmo Dive" } } }
    F.PET_ABILITIES = { { name = "Wobble Bite", ranks = { { learnFrom = { { zone = "Plonk Shore; Wobble Vale" } } } } } }
    F.PET_TAMES_EXTRA = { Wobblebat = { { zone = "Plonk Shore; Gizmo Vale" }, { zone = "Gizmo Depths (Battleground)" } } }
    local oldBg = ns.OFA[Key("Battleground")]
    ns.OFA[Key("Battleground")] = nil                -- no word of ours for this tag, whatever its data has
    F.PET_RARES = {}
    UA.Npc = function(n) return ({ ["Wobble Screecher"] = "Хиткий верескун" })[n] end
    UA.Text = function(n) return ({ Wobblebat = "Хиткокажан" })[n] end
    UA.Spell = function(n) return ({ ["Wobble Bite"] = "Хиткий укус" })[n] end
    UA.Zone = function(n)
        return ({ ["Plonk Plaguelands"] = "Плонкові Чумні Землі", ["Gizmo Depths"] = "Гаджетові надра",
            ["Plonk Shore"] = "Плонковий берег", ["Wobble Vale"] = "Хитка долина" })[n]
    end
    ns.Words.Forget()
    -- its small-caps titles, built while on
    local host = Chain(OneForAllFrame, 3)
    local caps = F.UI.SmallCaps(host, TITLE, 15, 11, { 1, 0.8, 0.2 })
    caps:SetPoint("TOPLEFT", 12, -9)
    local strange = F.UI.SmallCaps(host, STRANGE, 15, 11, { 1, 0.8, 0.2 })
    local BIG = (U.UpperUk(TITLE_UK):gsub(" ", ""))
    local function Ours(what)
        local t, en, cyr = Caps(caps)
        Res(out, what .. ": its small-caps title ours, in Ukrainian capitals, a Cyrillic font", t == BIG and not en and cyr,
            t)
    end
    local function English(what)
        local t, en = Caps(caps)
        Res(out, what .. ": its small-caps title English, its own letters", t == "WOBBLEMODIFIERS" and en, t)
    end
    Ours("built on")
    local st, sen = Caps(strange)
    Res(out, "a small-caps title not ours: its English, untouched", st == "PLONKSTRANGERBOX" and sen, st)
    M.key(true) English("held") M.key(false) Ours("let go")
    -- its rows (UI/HunterPets.lua): the list, the title, a diet, an ability, a tame row and its zone
    local function Row(t) local fs = host:CreateFontString(nil, "OVERLAY", "GameFontNormal") fs:SetText(t) return fs end
    local want = {
        { "Wobblebat", "Хиткокажан", "a family a source knows: the game's word" },
        { "Gizmobat", "Gizmobat", "a family no source knows: English" },
        { "Plonkfruit", "Плонкфрукти", "a diet of ours" },
        { "Plonkfruit, Wobblemeat", "Плонкфрукти, Хитке м'ясо", "a diet list, each word ours: ours whole" },
        { "Plonkfruit, Gizmofungus", "Plonkfruit, Gizmofungus", "a diet with one word not ours: whole English" },
        { "Wobble Bite", "Хиткий укус", "a pet ability: the Spell route" },
        { "Gizmo Dive", "Gizmo Dive", "an ability no source knows: English" },
        { "Wobble Screecher  |cff9d9d9d(38-39)|r", "Хиткий верескун  |cff9d9d9d(38-39)|r",
            "a tame row (beast and its level): ours" },
        { "Gizmo Screecher  |cff9d9d9d(40)|r", "Gizmo Screecher  |cff9d9d9d(40)|r", "a beast no source knows: English" },
        { "Plonk Plaguelands", "Плонкові Чумні Землі", "a zone only in its families' tames: ours (one zone, one word)" },
        { "Gizmo Depths (Dungeon)", "Гаджетові надра (Підземелля)", "a zone with its Dungeon tag: ours whole" },
        { "Gizmo Depths (Battleground)", "Gizmo Depths (Battleground)", "a tag with no word of ours: whole English" },
        { "Plonk Shore; Wobble Vale", "Плонковий берег; Хитка долина", "two zones of a teacher: both ours" },
        { "Plonk Shore; Gizmo Vale", "Plonk Shore; Gizmo Vale", "two zones, one unknown: whole English" },
    }
    local rows = {}
    for i, w in ipairs(want) do rows[i] = Row(w[1]) end
    M.wait(0.3)
    ns.Screen.Sync() M.wait(0.3)
    for i, w in ipairs(want) do
        local t = rows[i]:GetText()
        Res(out, w[3], t == w[2] and (w[1] == w[2] or CyrFont(rows[i])), tostring(t))
    end
    Res(out, "its tooltip line with an ability or a family alone passes the cheap gate",
        ns.Words.Maybe("Wobble Bite") and ns.Words.Maybe("Wobblebat"), "")
    Uadd("off")
    English("off")
    Res(out, "off: its own UI.SmallCaps back (the same function)", F.UI.SmallCaps == OneForAllStandIn.SmallCaps, "")
    local back = true
    for i, w in ipairs(want) do back = back and rows[i]:GetText() == w[1] end
    Res(out, "off: every row English", back, tostring(rows[1]:GetText()))
    Uadd("on")
    Ours("on again")
    Res(out, "on: a row ours again", rows[1]:GetText() == "Хиткокажан", tostring(rows[1]:GetText()))
    M.capsOrder(out, host)
    host:Hide()
    F.PET_FAMILIES, F.PET_ABILITIES, F.PET_TAMES_EXTRA, F.PET_RARES = old[1], old[2], old[3], old[4]
    UA.Npc, UA.Text, UA.Spell, UA.Zone = old[5], old[6], old[7], old[8]
    ns.OFA[Key("Battleground")] = oldBg
    ns.Words.Forget()
    return out
end
