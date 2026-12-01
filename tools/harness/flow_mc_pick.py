"""UADD_Mastercraft: the pickpocket source row of the missed log (called from flow_mc_missed.steps, in its game; its
mutants are in flow_mc_missed.MUTANTS). Every name here is made up, but the label."""
from loader import lua_str, txt

PICK, PICK_UK = "Pick Pocket", "Кишеньковий тест"   # its label (a spell); the Ukrainian a made-up Spell route answer


def pick_row(check, c, C):
    """Mastercraft's pickpocket source row (2026-11-27 missed log, 28 times): a double line whose label is a spell
    (a game name, lesson 9: the Spell route only) and "<NPC> <percent>" on the right. Both ours, or both English."""
    from flow_mc_missed import NO_NPC, NPC, NPC2, NPC2_UK, NPC_UK   # the made-up NPCs the game's routes know
    M = c.H.mc

    def row(what, right, ok):
        got = M.tip(lua_str(PICK), lua_str(right))
        l, r, cyr = txt(got[0] or ""), txt(got[1] or ""), bool(got[2])
        good = (l, r) == ok and (cyr if ok[0] else True)
        check(f"missed: tooltip: the pickpocket row: {what}", good, f"{l} | {r} / wanted {ok[0]} | {ok[1]}")

    english = ("", "")                     # the harness draws no text itself: "" is the row left as it was
    row("whole English while the spell has no Ukrainian", f"{NPC} 31%", english)
    C.names(lua_str(PICK), lua_str(PICK_UK), lua_str("Spell"))
    row("ours, a whole percent", f"{NPC} 31%", (PICK_UK, NPC_UK + " 31%"))
    row("ours, a percent with a dot", f"{NPC2} 1.3%", (PICK_UK, NPC2_UK + " 1.3%"))
    row("ours, no percent", NPC, (PICK_UK, NPC_UK))
    row("an NPC the sources lack: whole English", f"{NO_NPC} 9.7%", english)
    row("English after the NPC: whole English", f"{NPC} and wobbles 2%", english)
    C.hold(lua_str(NPC), True)
    row("an NPC that must wait: whole English", f"{NPC} 31%", english)
    C.hold(lua_str(NPC), False)
    row("ours on the next fill after the wait", f"{NPC} 31%", (PICK_UK, NPC_UK + " 31%"))
    C.hold(lua_str(PICK), True)
    row("a spell that must wait: whole English", f"{NPC} 31%", english)
    C.hold(lua_str(PICK), False)
    row("ours again after the spell's wait", f"{NPC} 31%", (PICK_UK, NPC_UK + " 31%"))
    other = txt(M.tipOther(lua_str(PICK)))
    check("missed: tooltip: the pickpocket label from other code stays English", other == "", other)
    # /uadd missed on: a "not now" is no missed text (it may be ours on the next fill); a name the sources lack is
    c.lua.execute("""
local U, H = UADD, HARNESS
H.pickNotes, H.pickWas = {}, { U.MissedOn, U.Missed }
U.MissedOn = function() return true end
U.Missed = function(key, text) if key == "mastercraft" then H.pickNotes[#H.pickNotes + 1] = text end end
H.pickNpc = U.UALL.Npc            -- no source has it: no answer and no "not now"
U.UALL.Npc = function(s, ...) if s == "%s" then return nil end return H.pickNpc(s, ...) end
""" % NO_NPC)
    C.hold(lua_str(NPC), True)
    M.tip(lua_str(PICK), lua_str(f"{NPC} 31%"))
    C.hold(lua_str(NPC), False)
    waits = len(c.H.pickNotes)
    M.tip(lua_str(PICK), lua_str(f"{NO_NPC} 31%"))
    notes = [txt(x) for x in c.H.pickNotes.values()]
    c.lua.execute("UADD.MissedOn, UADD.Missed, UADD.UALL.Npc = HARNESS.pickWas[1], HARNESS.pickWas[2], HARNESS.pickNpc")
    check("missed: tooltip: the pickpocket row: no missed note on a wait, one for an NPC the sources lack",
          waits == 0 and notes == [PICK], f"{waits} on a wait; notes {notes}")
    # the right side takes no Cyrillic font (a Latin file, both font helpers fail): the left gets its English back
    c.lua.execute("""
local U, H, R = UADD, HARNESS, GameTooltipTextRight1
H.pickFont = { U.CyrOnLocked, U.CyrOnOwn, rawget(R, "GetFont") }
R.GetFont = function() return "Fonts\\\\FRIZQT__.TTF", 12, "" end
U.CyrOnLocked = function(fs, ...) if fs == R then return false end return H.pickFont[1](fs, ...) end
U.CyrOnOwn = function(fs, ...) if fs == R then return false end return H.pickFont[2](fs, ...) end
""")
    got = M.tip(lua_str(PICK), lua_str(f"{NPC} 31%"))
    c.lua.execute("local F = HARNESS.pickFont GameTooltipTextRight1.GetFont = F[3] "
                  "UADD.CyrOnLocked, UADD.CyrOnOwn = F[1], F[2]")
    l, r, cyr = txt(got[0] or ""), txt(got[1] or ""), bool(got[2])
    check("missed: tooltip: the pickpocket row: no Cyrillic font on the right: whole English",
          (l, r, cyr) == (PICK, "", False), f"{l} | {r} | left Cyrillic font {cyr}")
    # the label alone on a line (no right side) goes to the words like any line (a made-up word of ours)
    c.lua.execute("""
local ix = HARNESS.ns.UADD_Mastercraft.Words.Index()
HARNESS.pickExact = rawget(ix, "Exact")
local real = ix.Exact
ix.Exact = function(self, s, ...) if s == "%s" then return "%s" end return real(self, s, ...) end
HARNESS.ns.UADD_Mastercraft.Words.Forget()
""" % (PICK, lua_str("Мітка-тест")))
    alone = txt(M.tip(lua_str(PICK))[0] or "")
    c.lua.execute("HARNESS.ns.UADD_Mastercraft.Words.Index().Exact = HARNESS.pickExact "
                  "HARNESS.ns.UADD_Mastercraft.Words.Forget()")
    check("missed: tooltip: the pickpocket label alone goes to the words", alone == "Мітка-тест", alone)
