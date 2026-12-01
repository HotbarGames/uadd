-- The steps of flow_ls.py that get a game of their own (R.popups, R.shapes, R.lang, R.auto). Run after flow_ls.lua:
-- its helpers come from M.lib, and M.onEnv gives this file the stand-in and the module when L.Setup() runs.
-- No English of Leatrix Sounds here: the stand-in's texts are read from Leatrix_SoundsStandIn.T.
local H = HARNESS
local M = H.ls
local R, L = M.R, M.lib
local CyrFont, Res, Key, Texts, Wanted, Is, Show, Setup = L.CyrFont, L.Res, L.Key, L.Texts, L.Wanted, L.Is, L.Show, L.Setup
local UK = M.UK
local S, U, ns, T
M.onEnv = function(s, u, n, t) S, U, ns, T = s, u, n, t end

-- 13 pop-ups and a sibling's frame (lesson 66, lesson 12), in a game of their own
local function SiblingButton()        -- another addon's (this file's) pop-up: frame on UIParent, button on it
    local f = CreateFrame("Frame", nil, UIParent)
    local b = CreateFrame("Button", nil, f)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetText(S.T.late)
    f:Show()
    return fs
end
function R.popups()
    Setup()
    for k, uk in pairs(UK) do ns.LS[Key(T[k])] = uk end
    ns.Words.Forget() ns.Screen.W.Forget()
    local out, SC = {}, ns.Screen
    local one = SiblingButton()
    M.wait(0.4)
    Res(out, "another addon's pop-up (a nameless frame and a button on UIParent) is not taken",
        one:GetText() == T.late and SC.Popups() == 0, tostring(one:GetText()) .. " | " .. tostring(SC.Popups()))
    -- a random-name frame in UISpecialFrames made by another addon's file (lesson 66)
    local f = CreateFrame("Frame", S.RandomName(), UIParent)
    table.insert(UISpecialFrames, f:GetName())
    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetText(T.late)
    f:Show()
    M.wait(0.4)
    Res(out, "a random-name frame from another addon's file in UISpecialFrames is never taken",
        fs:GetText() == T.late and not SC.Made(f:GetName()), tostring(fs:GetText()))
    local a = S.Popup()
    M.wait(0.4)
    Res(out, "its own pop-up is found and ours", a:GetText() == UK.late and SC.Popups() == 1, tostring(a:GetText()))
    local b = S.Popup()
    M.wait(0.4)
    Res(out, "its second pop-up is ours", b:GetText() == UK.late and SC.Popups() == 2, tostring(b:GetText()))
    Res(out, "the sibling's frame is still English after a later walk of the roots",
        fs:GetText() == T.late and not SC.Made(f:GetName()), tostring(fs:GetText()))
    local c = S.Popup()
    M.wait(0.4)
    Res(out, "after both are found, later frames are not looked at", c:GetText() == T.late and SC.Popups() == 2,
        tostring(c:GetText()) .. " | " .. tostring(SC.Popups()))
    return out
end

-- 14 the really built shapes (the real English comes from Python, by hash; never written here)
local E = {}
function M.add(hash, en) E[hash] = en end
local function Put(en) S.title:SetText(en) M.wait(0.15) return S.title:GetText() end
local function Fill(hash, ...) return (ns.LS[hash]:format(...)) end
function R.shapes()
    Setup()
    local out = {}
    local function Eq(name, got, want) Res(out, name, got == want, tostring(got) .. " <> " .. tostring(want)) end
    for _, h in ipairs({ "Code.192fd704", "Code.3f2ab7f7" }) do
        if E[h] then
            for _, n in ipairs({ "1", "3", "5", "240,412" }) do
                local en = "|cffffffaa" .. n .. " " .. E[h]
                Eq("results header " .. n .. " (" .. h .. ")", Put(en), "|cffffffaa" .. U.Plural(n .. " " .. ns.LS[h], true))
            end
        end
    end
    local kit = E["Code.5d1aa896"]
    if kit and E["Code.05fbbe57"] then
        local n = #H.chat
        S.AddLine(kit .. " 77 (" .. string.format(E["Code.05fbbe57"], 5) .. ")")
        local got = H.chat[n + 1]
        local want = ns.LS["Code.5d1aa896"] .. " 77 (" .. U.Plural(Fill("Code.05fbbe57", 5), true) .. ")"
        Eq("kit chat line with two numbers is ours", got, want)
        S.AddLine("Gizmo wobble 77 (" .. string.format(E["Code.05fbbe57"], 5) .. ")")
        Eq("kit chat line of an unknown word stays", H.chat[n + 2], "Gizmo wobble 77 (" .. string.format(E["Code.05fbbe57"], 5) .. ")")
    end
    local inner = E["Code.5c3c2ecc"]
    local selected = inner and string.format(inner, 7)
    local selectedUk = inner and U.Plural(Fill("Code.5c3c2ecc", 7), true)
    for _, t in ipairs({ { "Code.4457dc28", "%s" }, { "Code.b0745bbb", "%s" }, { "Code.bfcc6492", 2, 5, "%s" } }) do
        local h = t[1]
        if E[h] then
            for _, arg in ipairs({ { "12345", "12345" }, selected and { selected, selectedUk } or nil }) do
                local en, uk
                if #t == 2 then en, uk = string.format(E[h], arg[1]), Fill(h, arg[2])
                else en, uk = string.format(E[h], 2, 5, arg[1]), Fill(h, 2, 5, arg[2]) end
                Eq("kit title " .. h .. " with " .. (arg[1] == "12345" and "a file number" or "the selected-sounds text"),
                    Put(en), U.Plural(uk, true))
            end
            local mob = #t == 2 and string.format(E[h], "Wobbly Gizmo") or string.format(E[h], 2, 5, "Wobbly Gizmo")
            Eq("kit title " .. h .. " with a mob name stays English", Put("Wobbly Gizmo " .. mob), "Wobbly Gizmo " .. mob)
        end
    end
    local v, t = E["Code.d3b8d42b"], E["Code.57c04fdc"]
    if v and t then
        Eq("version line with the game title is whole ours", Put(v .. " 1.60.38 " .. t), ns.LS["Code.d3b8d42b"] .. " 1.60.38 " .. ns.LS["Code.57c04fdc"])
        Eq("version line with no title is whole ours", Put(v .. " 1.60.38"), ns.LS["Code.d3b8d42b"] .. " 1.60.38")
    end
    Eq("a text holding # is never changed", Put(T.title .. " #12"), T.title .. " #12")
    return out
end

-- 10 its own language set to another one: the module is off, its English stays, one note in the chat
function R.lang()
    Setup()
    for k, uk in pairs(UK) do ns.LS[Key(T[k])] = uk end
    ns.Words.Forget()
    S.Redraw()
    M.wait(0.3)
    S.Redraw()
    M.wait(0.3)
    local out = {}
    Res(out, "its language is another one: the module is off and its texts stay English",
        not ns.On() and Is(Texts(), Wanted(false)), tostring(ns.On()) .. " | " .. Show(Texts()))
    Res(out, "its language is another one: not in our font", not CyrFont(S.title), "")
    local notes = 0
    for _, line in ipairs(H.chat) do if tostring(line):find("Leatrix Sounds: ", 1, true) then notes = notes + 1 end end
    Res(out, "its language is another one: the module says so in the chat, once", notes == 1, notes)
    return out
end

-- 11 its language is Automatic (1) or English (2): the module is on
function R.auto()
    M.inject()
    return Res({}, "its language is Automatic or English: ours", ns.On() and Is(Texts(), Wanted(true)), Show(Texts()))
end
