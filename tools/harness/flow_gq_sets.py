"""More steps of flow_gq_specs.py (its Game, its stand-in): spec labels the sources do not give as they are.

  10 a spec the route names in another sense (Frost: the spell «Іній»): the spec's word from the glossary (SENSE);
     labels of its own set, "<set> (<spec>)": ours from the set's glossary word and the spec's word (SET), never
     the route's word for the set; every line ours, exact, with each label on screen; each label back to English.
  11 a set label whose spec has no word, a label with brackets that is no set of ours: every line its English.
  Mutants (flow_gq_specs.py --prove): each step fails with its fix cut out.
Labels are made up, but for the real ones these fixes are for (a few, as the check allows).
"""
from loader import lua_str, txt

E10 = {"id": 10, "rank": 4, "ranks": {"s2": 2, "s4": 6}}


def sp10(check, g):
    got, want = [], []
    for spec in (1, 3):
        g.at("QUIXD", spec)
        e = dict(E10, id=100 + spec)
        got.append(g.lines(e))
        want.append(g.want("uk", "QUIXD", spec, e))
    S = g.c.H.ns.UADD_GearQuestForever.Specs
    import flow_gq_specs as F
    labels = F.CLASSES["QUIXD"]
    backs = [txt(S.Label(lua_str(F.UK[en]), True)) for en in labels]
    ok = got == want and len(got[0]) == 5 and backs == labels
    check("specs 10: a spec named in another sense (glossary word), labels of its own set (set word + spec word): "
          "every line ours, exact; each label back to its English", ok, [got, backs])
    return ok


def sp11(check, g):
    got, want = [], []
    for cls in ("QUIXE", "QUIXF"):
        g.at(cls)
        e = dict(E10, id=110 + len(got), ranks={"s2": 3})
        got.append(g.lines(e))
        want.append(g.want("en", cls, 1, e))
    ok = got == want
    check("specs 11: a set label whose spec has no word, a bracketed label that is no set: every line its English",
          ok, got)
    return ok


STEPS = [sp10, sp11]

SP = "Specs.lua"
CUTS = {
    "sense": (SP, "    if SENSE[en] then return Keep(en, Gloss(SENSE[en])) end\n", "", "sp10"),
    "set": (SP, "    if set and SET[set] then\n", "    if false then\n", "sp10"),
    "setroute": (SP, "local h, w = Gloss(SET[set]), Word(spec)", "local h, w = Word(set), Word(spec)", "sp10"),
    "keep": (SP, "if uk then back[uk] = en end return uk", "return uk", "sp10"),
    "setneed": (SP, 'h and w and h .. " (" .. w .. ")"', 'h and h .. " (" .. (w or spec) .. ")"', "sp11"),
}
