-- Steps 14 and 15 of flow_gb.lua, on a fresh game after step 1 (flow_gb.py runs them so; the --prove mutants too).
-- 14 the player's profile names (lesson 13): the Profiles window's rows as the addon builds them (nameless rows with
--    optionVariable, a button each, drop-down lists anchored to their button: Stand3.lua), with profiles named "Tank"
--    and "Healer", words we have Ukrainian for. They stay as typed on the buttons and in every list, on, held and off;
--    the rows' labels and the list's own first line ("this character's own") are ours.
-- 15 notices: a name route that says "not now" first, then the name, inside a template line (the party count): English
--    first, ours on the retry (lesson 34: no kept "wait"); the shared text made later by ANOTHER addon of the author
--    (not Glowing Bars' file): Glowing Bars' line drawn on it is still ours; a walked label with that template line:
--    English while the name waits, ours on the next walk though its text never changed.
-- 14 also: a profile named exactly like the own line stays as typed on the new characters' button and in the lists.
local H = HARNESS
local M = H.gb
local R, X = M.R, M._

local UK = { optActive = "Набір плонку в ужитку", optNew = "Набір плонку для нових гаджетів",
    optDelete = "Розплонкнути набір", own = "Власний набір гаджета" }
local NAMES = { Tank = "Танк", Healer = "Цілитель" }

local function Key(en) return "Code." .. X.U.Hash(en) end

local function Lines(b)
    local t = {}
    for _, l in ipairs(b.list and b.list.lines or {}) do
        if l.button:IsShown() then t[#t + 1] = l.label:GetText() end
    end
    return table.concat(t, ",")
end

-- What shows: { name, got, want } per part; ours: our words are Ukrainian (else English); the names never change.
local function Parts(P, ours, newName)
    local S = X.S
    local function W(k) return ours and UK[k] or S.T[k] end
    return {
        { "active button", P.active:GetText(), "Tank" },
        { "new characters button", P.new:GetText(), newName or W("own") },
        { "row labels", P.activeLabel:GetText() .. "|" .. P.newLabel:GetText() .. "|" .. P.deleteLabel:GetText(),
          W("optActive") .. "|" .. W("optNew") .. "|" .. W("optDelete") },
        { "active list", Lines(P.active), "Healer,Quix,Tank" },
        { "new characters list", Lines(P.new), W("own") .. ",Healer,Quix,Tank" },
        { "delete list", Lines(P.delete), "Healer,Quix" },
    }
end
local function Same(list)
    local bad = {}
    for _, p in ipairs(list) do if p[2] ~= p[3] then bad[#bad + 1] = p[1] .. "=" .. tostring(p[2]) end end
    return #bad == 0, table.concat(bad, " ; ")
end
local function Click(b) b:GetScript("OnClick")(b) M.wait(0.1) end
local function Reopen(b)
    if b.list and b.list.frame:IsShown() then Click(b) end
    Click(b)
end

R[14] = function()
    local out, S, ns = {}, X.S, X.ns
    for k, uk in pairs(UK) do ns.GB[Key(S.T[k])] = uk end
    for en, uk in pairs(NAMES) do ns.GB[Key(en)] = uk end
    ns.Words.Forget() ns.Screen.W.Forget()
    local P = S.ProfileRows()
    M.wait(0.3)
    Click(P.active) Click(P.new) Click(P.delete)       -- the three lists open (made at the first click)
    local ok, why = Same(Parts(P, true))
    X.Res(out, "profile names stay as typed on the buttons and in the lists; our labels and the own line are ours", ok, why)
    GlowingBarsDB.newCharacterProfile = "Tank"         -- the new characters' profile picked: its button names it
    S.RefreshProfiles()
    M.wait(0.1)
    ok, why = Same(Parts(P, true, "Tank"))
    X.Res(out, "the new characters' button naming a profile keeps the name", ok, why)
    M.key(true)
    ok, why = Same(Parts(P, false, "Tank"))
    M.key(false)
    local ok2, why2 = Same(Parts(P, true, "Tank"))
    X.Res(out, "hold key: our words English, the names as typed; release: ours again", ok and ok2, why .. " | " .. why2)
    X.Uadd("off")
    ok, why = Same(Parts(P, false, "Tank"))
    S.RefreshProfiles() Click(P.active) Click(P.active)  -- a redraw and a list opened again while off
    M.wait(0.1)
    ok2, why2 = Same(Parts(P, false, "Tank"))
    X.Uadd("on")
    M.wait(0.3)
    local ok3, why3 = Same(Parts(P, true, "Tank"))
    X.Res(out, "off: English and the names; on: ours, the names still as typed", ok and ok2 and ok3,
        why .. " | " .. why2 .. " | " .. why3)
    -- a profile named exactly like the own line: ours while the own line shows, as typed once it names the profile
    -- (no kept answer of the own line may skip the player test), and as typed in the lists
    local own = S.T.own
    GlowingBarsDB.newCharacterProfile = nil
    S.RefreshProfiles()
    M.wait(0.1)
    local before = P.new:GetText()
    GlowingBarsDB.profiles[own] = {}
    GlowingBarsDB.newCharacterProfile = own
    S.RefreshProfiles()
    M.wait(0.1)
    Reopen(P.new) Reopen(P.copy)
    local parts = {
        { "new characters button, own line", before, UK.own },
        { "new characters button naming the profile", P.new:GetText(), own },
        { "new characters list", Lines(P.new), UK.own .. ",Healer," .. own .. ",Quix,Tank" },
        { "copy list", Lines(P.copy), "Healer," .. own .. ",Quix" },
    }
    ok, why = Same(parts)
    X.Res(out, "a profile named like the own line: as typed on the new characters' button and in the lists", ok, why)
    GlowingBarsDB.profiles[own], GlowingBarsDB.newCharacterProfile = nil, nil
    S.RefreshProfiles()
    return out
end

R[15] = function()
    local out, S, U, ns = {}, X.S, X.U, X.ns
    -- the shared text made later by another addon of the author (this file is not Glowing Bars'): its draw is ours
    if WowkitNotices == nil then
        local fr = CreateFrame("Frame", nil, UIParent)
        fr:SetSize(700, 40)
        fr:SetFrameStrata("FULLSCREEN_DIALOG")
        local fs = fr:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
        fs:SetWidth(700)
        WowkitNotices = { frame = fr, text = fs, entries = {} }
    end
    M.wait(0.1)
    local low = X.NoticeCases().low
    local got = S.Notice({ low[1] }):GetText()
    X.Res(out, "the shared text made by another addon: Glowing Bars' line on it is ours", got == low[2], got)
    -- a name route that says "not now" inside a template line (the party count), then answers
    local RT, wait = UADD.UALL, true
    local spell = RT.Spell
    RT.Spell = function(en)
        if wait and en == "Wobble Bolt" then return nil, true end
        return spell(en)
    end
    U.NameForget() ns.Words.Forget() ns.NoticeRead.Forget()
    local count = X.NoticeCases().partyCount
    local first = S.Notice({ count[1] }):GetText()
    wait = false
    M.wait(2.3)                                          -- Notice.lua asks again after 2 s
    local again = WowkitNotices.text:GetText()
    RT.Spell = spell
    X.Res(out, "a name that said \"not now\" in a template line: English first, ours on the retry",
        first == count[1] and again == count[2], tostring(first) .. " | " .. tostring(again))
    -- the same in a walked label (a window's title with a name slot, drawn before the name is known): English first,
    -- ours on the next look though its text never changed (the walker keeps no "wait": Screen.lua Lookup)
    local en, uk = count[1]:match("^|cff%x%x%x%x%x%x(.*)|r$"), count[2]:match("^|cff%x%x%x%x%x%x(.*)|r$")
    local win = S.OpenProfiles()
    local label = S.waitLabel or win:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    S.waitLabel = label
    label:SetPoint("TOPLEFT", win, "TOPLEFT", 10, -230)
    wait = true
    RT.Spell = function(name)
        if wait and name == "Wobble Bolt" then return nil, true end
        return spell(name)
    end
    U.NameForget() ns.Words.Forget() ns.Screen.W.Forget()
    label:SetText(en)
    ns.Screen.Later()
    M.wait(0.3)
    first = label:GetText()
    wait = false
    ns.Screen.Later()
    M.wait(0.3)
    again = label:GetText()
    RT.Spell = spell
    X.Res(out, "a walked label whose name said \"not now\": English first, ours on the next look",
        en ~= nil and first == en and again == uk, tostring(first) .. " | " .. tostring(again))
    return out
end
