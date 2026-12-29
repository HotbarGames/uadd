"""UADD_WhatsTraining: game names in What's Training?'s windows come from UALL Forever (UADD_WhatsTraining/Names.lua
ns.GameName, and the n slots of ns.Words with spells on), on the stand-in (tools/harness/whatstraining). UALL Forever is
a stand-in too: UADD.UALL.Spell, .Npc, .Zone, .Item and .Text answer from tables set here; every name is made up.

  1. A whole text that is one name it has (a spell row, a trainer): its Ukrainian, in our font (read back).
  2. A name it lacks stays English, whole.
  3. "Not now": English, not asked again within a second, then Ukrainian when the text is set again.
  4. The rank line ("%d ranks of %s", What's Training?'s own English): our words around its spell name.
  5. Hold key: English in our font; off, also while held: English in its own font; key up and on: Ukrainian again.
  6. Foreign frames (the CreateFontString hook, review 5b): a parented frame of another addon making many font
     strings is looked at once, then left at once; a forbidden frame is never asked for its regions, even when its
     name starts with "WhatsTraining"; a frame with no parent yet is not marked, and is ours once it gets one.
  7. A grimoire drawn without its rank: the item asked with "(Rank N)", the rank cut off the answer; an answer
     with no such rank, or none at all: English; "not now" is asked again. A title "<demon> • 17": the demon by
     the NPC route, the count kept; a name only another route knows: English.
  8. No Lua errors.

  python3 tools/harness/flow_whatstraining_names.py --prove: each cut of Names.lua (CUTS) breaks step 7.
"""
import gc
import sys

import flow_whatstraining as fw
import hashtext
from flow_whatstraining_texts import rows
from loader import lua_str, txt

RANK_ID = "22:f676e5eb"          # "%d ranks of %s" (data/text01.lua): a value, then a spell name
UK = {"Quix Bolt": "Квікс-стріла", "Zorp the Quixy": "Зорп Квіксовий", "Quix Tide": "Приплив Квікса"}
ROUTE = {"Quix Bolt": "Spell", "Zorp the Quixy": "Npc", "Quix Tide": "Spell"}
STUB = """
local N = { names = { Text = {}, Zone = {}, Npc = {}, Item = {}, Spell = {} }, later = {}, asked = {}, fs = {} }
HARNESS.wtNames = N
for route in pairs(N.names) do
    UADD.UALL[route] = function(en)
        N.asked[en] = (N.asked[en] or 0) + 1
        if N.later[en] then return nil, true end
        return N.names[route][en]
    end
end
local function Make(parent, key, text)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(WhatsTrainingStandIn.PATH, 12, "")
    fs:SetText(text)
    N.fs[key] = fs
    return fs
end
function N.make(key, text) return Make(WhatsTrainingFrame, key, text) end
function N.set(key, text) N.fs[key]:SetText(text) end
function N.shown(key) return N.fs[key]:GetText() or "" end
function N.cyr(key) return UADD.IsCyrFont((N.fs[key]:GetFont())) and true or false end
-- 6: another addon's parented frame making n font strings: how often it was looked at after the first.
function N.foreign(n, wait)
    local f = CreateFrame("Frame", "QuixOtherAddonFrame", UIParent)
    local looks, get = 0, f.GetParent
    f.GetParent = function(self) looks = looks + 1 return get(self) end
    Make(f, "foreign1", "Quix Bolt")
    wait()
    local first = looks
    for i = 1, n do Make(f, "foreign", "Quix Bolt") end
    wait()
    return first, looks - first, N.shown("foreign1")
end
function N.forbidden(wait)
    local asked = 0
    local f = CreateFrame("Frame", "WhatsTrainingForbiddenStandIn", WhatsTrainingFrame)
    f.IsForbidden = function() return true end
    f.GetRegions = function() asked = asked + 1 end
    local g = CreateFrame("Frame", nil, UIParent)
    g.IsForbidden = function() error("forbidden: no look") end
    g.GetRegions = function() asked = asked + 1 end
    for _ = 1, 3 do f:CreateFontString(nil, "OVERLAY") g:CreateFontString(nil, "OVERLAY") end
    wait()
    return asked
end
function N.orphan(wait)
    local f = CreateFrame("Frame")
    Make(f, "orphan", "Quix Bolt")
    wait()
    local before = N.shown("orphan")
    f:SetParent(WhatsTrainingFrame)
    Make(f, "orphan2", "Quix Bolt")
    wait()
    return before, N.shown("orphan2"), N.cyr("orphan2")
end
"""
ROWS = ["spell", "trainer", "missing", "later"]
ENGLISH = {"spell": "Quix Bolt", "trainer": "Zorp the Quixy", "missing": "Quix Gloom", "later": "Quix Tide"}


GRIM = {"grim1": "Grimoire of Quix Pact", "grim2": "Grimoire of Quix Lash", "grimodd": "Grimoire of Quix Odd",
        "grimnone": "Grimoire of Quix None", "grimlater": "Grimoire of Quix Later",
        "demon": "Zorpling • 17", "nodemon": "Quix Spell • 17"}
GRIM_UK = {"grim1": "Гримуар Пакту Квікса", "grim2": "Гримуар Удару Квікса", "grimlater": "Гримуар Чекання Квікса",
           "demon": "Зорпік • 17"}
CUTS = {        # --prove: a cut of Names.lua: the text there, what stands in its place
    "rank": ("not en:find(RANKED)", "true"),
    "ranks": ("RANKED, RANKS = { \"Item\" }, \"^Grimoire of %u\", 3", "RANKED, RANKS = { \"Item\" }, \"^Grimoire of %u\", 1"),
    "tail": ("return uk:match(\"^([^()]+) %(Ранг \" .. rank .. \"%)$\")", "return uk"),
    "wait": ("if wait then return nil, true end", ""),
    "count": ("if head then", "if false then"),
    "npc": ("ns.Words.Name(head, NPC)", "ns.Words.Name(head, BARE)"),
}


def _grimoires(check, c, N, wait):
    item = N.names["Item"]
    for key, rank in (("grim1", 1), ("grim2", 2), ("grimlater", 1)):
        item[lua_str(f"{GRIM[key]} (Rank {rank})")] = lua_str(f"{GRIM_UK[key]} (Ранг {rank})")
    item[lua_str(GRIM["grimodd"] + " (Rank 1)")] = lua_str("Гримуар Дива Квікса")
    N.names["Npc"][lua_str("Zorpling")] = lua_str("Зорпік")
    N.names["Spell"][lua_str("Quix Spell")] = lua_str("Чари Квікса")
    late = lua_str(GRIM["grimlater"] + " (Rank 1)")
    N.later[late] = True
    for key, en in GRIM.items():
        N.make(key, lua_str(en))
    wait()
    got = {k: txt(N.shown(k)).replace("·", "•") for k in GRIM}
    N.later[late] = None
    c.H.time = c.H.time + 1.1
    N.set("grimlater", lua_str(GRIM["grimlater"]))
    got["again"] = txt(N.shown("grimlater"))
    want = {**GRIM, **{k: GRIM_UK[k] for k in ("grim1", "grim2", "demon")}, "again": GRIM_UK["grimlater"]}
    check("names 7: a grimoire without its rank: the item's name by rank, the rank cut off; a demon's title with its count",
          got == want and N.cyr("grim1"), {k: v for k, v in got.items() if v != want[k]})


def _rank():
    """What's Training?'s own English of the rank line, from the installed addon (None: no such line)."""
    for en, kind in rows():
        for line in en.split("\n"):
            if hashtext.key(line) == RANK_ID:
                return line
    return None


def prove():
    """Each cut: a fresh game without that part of Names.lua; step 7 must fail. Returns the exit code."""
    bad = 0
    for name, (old, new) in CUTS.items():
        got = []

        def pre(c, M, name=name, old=old, new=new):
            M.addCut(lua_str(name), "Names.lua", lua_str(old), lua_str(new))
            M.cut = lua_str(name)
            c.H.boxQuiet = True             # a mutant's boxes are its point, not a finding
        c, M = fw._game([fw._stand_in(), fw._addon("UADD"), fw._addon(fw.MODULE)], "enUS", pre=pre)
        c.lua.execute(STUB)
        _grimoires(lambda n, ok, d="", got=got: got.append(bool(ok)), c, c.H.wtNames, lambda M=M: M.wait(0.1))
        fine = bool(M.wasCut) and got == [False]
        bad += not fine
        print(("ok    " if fine else "FAIL  ") + f"cut {name}: cut={bool(M.wasCut)}, step 7 ok={got}")
        del c, M
        gc.collect()
    return 1 if bad else 0


def run(check, facts):
    c, M = fw._game([fw._stand_in(), fw._addon("UADD"), fw._addon(fw.MODULE)], "enUS")
    c.lua.execute(STUB)
    N = c.H.wtNames
    for en, uk in UK.items():
        N.names[ROUTE[en]][lua_str(en)] = lua_str(uk)
    N.later[lua_str("Quix Tide")] = True

    def wait():
        M.wait(0.1)
    for key in ROWS:
        N.make(key, lua_str(ENGLISH[key]))
    wait()

    def shown():
        return {k: txt(N.shown(k)) for k in ROWS}
    first = shown()
    check("names 1: a spell row and a trainer from UALL Forever, in our font",
          (first["spell"], first["trainer"], N.cyr("spell"), N.cyr("trainer"))
          == (UK["Quix Bolt"], UK["Zorp the Quixy"], True, True), first)
    check("names 2: a name UALL Forever lacks stays English", first["missing"] == "Quix Gloom", first)
    check("names 3: a name 'not now' stays English at first", first["later"] == "Quix Tide", first)
    N.later[lua_str("Quix Tide")] = None
    asked = int(N.asked[lua_str("Quix Tide")])
    N.set("later", lua_str("Quix Tide"))
    check("names 3: not asked again within a second of 'not now' (no garbage)",
          txt(N.shown("later")) == "Quix Tide" and int(N.asked[lua_str("Quix Tide")]) == asked,
          (txt(N.shown("later")), asked, N.asked[lua_str("Quix Tide")]))
    c.H.time = c.H.time + 1.1
    N.set("later", lua_str("Quix Tide"))
    on = shown()
    check("names 3+1: after a second, set again: Ukrainian in our font",
          on["later"] == UK["Quix Tide"] and N.cyr("later"), on)
    _rank_line(check, M, N, wait)
    # cyr: the spell row in our font? Held keeps ours (the owner, 2026-11-27); off, also while held, gives its own.
    for step, act, want, cyr in (("hold key down", lambda: M.key(True), ENGLISH, True),
                                 ("hold key up", lambda: M.key(False), on, True),
                                 ("/uadd whatstraining off", lambda: M.uadd("whatstraining off"), ENGLISH, False),
                                 ("/uadd whatstraining on", lambda: M.uadd("whatstraining on"), on, True),
                                 ("hold key down again", lambda: M.key(True), ENGLISH, True),
                                 ("/uadd whatstraining off while held", lambda: M.uadd("whatstraining off"),
                                  ENGLISH, False),
                                 ("hold key up after off", lambda: M.key(False), ENGLISH, False),
                                 ("/uadd whatstraining on again", lambda: M.uadd("whatstraining on"), on, True)):
        act()
        wait()
        now = shown()
        check(f"names 5: {step} (font too)", now == want and N.cyr("spell") == cyr, (now, N.cyr("spell")))
    first, again, text = N.foreign(200, wait)
    check("names 6: another addon's frame: looked at once, then 200 font strings leave at once, its text as it is",
          int(first) > 0 and int(again) == 0 and txt(text) == "Quix Bolt", (first, again, txt(text)))
    check("names 6: a forbidden frame (also one named WhatsTraining..., one whose look errors): no GetRegions",
          int(N.forbidden(wait)) == 0, "")
    before, after, cyr = N.orphan(wait)
    check("names 6: a frame with no parent yet is not marked: once under What's Training?'s window, ours",
          (txt(before), txt(after), bool(cyr)) == ("Quix Bolt", UK["Quix Bolt"], True), (txt(before), txt(after), cyr))
    _grimoires(check, c, N, wait)
    fw._errors(c, check, "names")


def _rank_line(check, M, N, wait):
    if not fw.installed():
        return check("names 4: rank line (skipped: What's Training? not installed)", True, fw.addon_folder())
    en = _rank()                    # errors raise; only a missing addon skips (docs/LESSONS7.md lesson 63)
    if not en:
        return check("names 4: rank line found in What's Training?'s English", False, f"no line with id {RANK_ID}")
    line = en % (3, "Quix Bolt")
    N.make("rank", lua_str(line))
    N.make("rank2", lua_str(en % (3, "Quix Gloom")))
    wait()
    want = txt(M.fill(lua_str(RANK_ID), lua_str("3"), lua_str(UK["Quix Bolt"])) or "")
    got, miss = txt(N.shown("rank")), txt(N.shown("rank2"))
    check("names 4: the rank line: ours around UALL Forever's spell name, in our font; an unknown spell: English",
          got == want and want != line and N.cyr("rank") and miss == en % (3, "Quix Gloom"), (got, want, miss))


if __name__ == "__main__":
    sys.exit(prove())
