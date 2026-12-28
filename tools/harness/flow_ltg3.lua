-- Last step and one odd game for flow_ltg.py (see flow_ltg.lua): a name source that throws (it turns the module off for
-- the session, so it is the last step), and letters our file lacks (M.letters, a game of its own).
local H, G = HARNESS, HARNESS.ltw
local M = H.ltg
local R, List = M.R, M.List

R[13] = function()                                   -- a name source that throws
    local out, Res = List()
    local LT, ns = M.LT, M.ns
    M.save("npc", "Zorpnak", 448)
    M.open(true)
    M.source = "throw"
    LT.RefreshWindow()
    Res("a throwing source: the game's name, the words ours", M.Row(1):GetText() == "Zorpnak" and ns.On()
        and M.cyr(LT.For(M.Row(1)).save), M.Row(1):GetText())
    for _ = 1, 6 do LT.RefreshWindow() end
    M.wait(0.5)
    Res("5 errors: the module is off, all English in its own fonts", not ns.On() and not M.wrong("en", nil, "own"),
        M.wrong("en", nil, "own") or ns.Status())
    M.source = nil
    M.clearErrors()
    M.uadd("on")                                     -- off for the session is the core's rule (UADD/Safe.lua)
    Res("on by hand after that: whole English, no error", not M.wrong("en", nil, "own") and M.errorCount() == 0,
        M.wrong("en", nil, "own") or M.errorCount())
    return out
end

-- A character of `text` that the file drawing it lacks, by the client's own table (UADD.GlyphHas), or nil.
local function Box(fs, text)
    local CF = M.U.CharFix
    local path = M.U.Glue.FamilyCyr(fs, text, true) and CF.CYR or M.path(fs)
    for c in text:gmatch("[\192-\255][\128-\191]*") do
        if UADD.GlyphHas(path, CF.Decode(c)) == false then return text .. ": " .. c .. " in " .. path end
    end
end
local function WindowBox()
    for _, x in ipairs(M.shown(M.LT.window)) do local bad = Box(x[1], x[2]) if bad then return bad end end
end
local function TipBox()
    for i, t in ipairs(G.tip()) do local bad = Box(G.line(i), t) if bad then return bad end end
end

-- boxes.lua judges each of our files by the main one's letters, so a letter drawn in another file of ours counts there
-- as a box: this game is quiet for it (flow_ltg.py) and is judged by the file really drawn.
function M.letters(what)
    local out, Res = List()
    local LT = M.LT
    M.NPC[450] = "Зʼявень"                           -- ClassicUA's apostrophe
    local function Tip(name)                         -- the icon's first lines, by Last Target's own code
        LT.OpenTip(UIParent, "ANCHOR_LEFT", function()
            LT.TipLine(function(words) return words.savedName:format(LT.ShownName(name, words)) end, "white")
            LT.TipLine("clickToOpen", "grey")
        end)
        M.wait(0.1)
        return G.tip()
    end
    M.wait(5)
    M.open(true)
    M.save("npc", "Zorpnak", 448)
    M.save("player", M.CZECH)                        -- into the row that has our font
    Res(what .. ": a player's name in our font's row: as it is, no box", M.Row(1):GetText() == M.CZECH and not WindowBox(), WindowBox())
    Res(what .. ": it is saved as it is", M.lists().recent[1].name == M.CZECH, M.lists().recent[1].name)
    local lines = Tip(M.POLISH)
    Res(what .. ": in a tooltip that line is English, no box, the next one ours", not M.cyr(lines[1])
        and lines[1]:find(M.POLISH, 1, true) and M.cyr(lines[2]) and not TipBox(), TipBox() or M.Tip())
    lines = Tip(M.CZECH)                             -- the game itself draws a box for ř there
    Res(what .. ": letters the game's own file lacks too: that line is as without UADD", lines[1] == "Saved target: " .. M.CZECH, M.Tip())
    lines = Tip(M.PLAYER)
    Res(what .. ": a name our file has: the line is ours", M.cyr(lines[1]) and lines[1]:find(M.PLAYER, 1, true) and not TipBox(),
        TipBox() or M.Tip())
    M.save("npc", "Blorp", 450)
    Res(what .. ": an apostrophe our file lacks, in the window", M.cyr(M.Row(1):GetText()) and not WindowBox(), WindowBox())
    lines = Tip("Blorp")
    Res(what .. ": and in a tooltip line", M.cyr(lines[1]) and lines[1]:find("явень", 1, true) and not TipBox(), TipBox() or M.Tip())
    local bad
    for i = 1, 2 do bad = bad or M.touched(G.line(i)) end
    Res(what .. ": the tooltip's lines have no hook or font of ours", not bad, bad)
    LT.Forget(M.lists().recent, M.CZECH)
    M.save("player", M.POLISH)
    M.uadd("off")
    Res(what .. ": off: all English, its own fonts, no box", not M.wrong("en", nil, "own") and not WindowBox(),
        M.wrong("en", nil, "own") or WindowBox())
    M.uadd("on")
    Res(what .. ": and on again: no box", not WindowBox(), WindowBox())
    return out
end
