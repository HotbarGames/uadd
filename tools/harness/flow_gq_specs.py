"""UADD_GearQuestForever/Specs.lua on the GearQuest Forever stand-in: the spec lines of its item tooltips (the score
line, the grey line of the spec on screen, the other specs' lines) are whole Ukrainian when every spec label of the
class has a source word, else whole English (lessons 6, 9, 15). Its parts are added to the stand-in at load
(flow_gq_specs.lua), shaped and cached as the real ones; its templates come from the installed addon at run time
(keys only here). Spec labels and items are made up, their words through UADD.UALL.Text.

  1 all labels known: every line ours, exact. 2 one label a source's word in another sense (NO_WORD): every line its
  English, exact. 3 a word "not now": its English for the whole tooltip; once it comes, ours (its cache dropped).
  4 hold key, off, on: its English exactly (its cached lines dropped), ours again; off gives its own functions back.
  5 a rolled suffix's name in a line: those lines its English. 6 an off-hand pair's item: the score line its English.
  7 our part throws: its English, the error reported. 8 a line it builds outside these parts: its English.
  9 a later wrapper over ours stays on off; on wraps ours on top again. 10-11 (flow_gq_sets.py): its own sets.
  Mutants (--prove): each step fails with its fix cut out (halves: the check of flow_gq.py on this game).
"""
import os
import sys

import flow_gq as F
import halves_mods
import session
from flow_pawn_game import errors

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import gq_source as G  # noqa: E402
import hashtext  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402

HERE = F.HERE
ROLES = {"rank": "L.79f6a26b", "sel": "L.d0ad0ec3", "other": "L.796e4b7d", "notr": "L.42f9996b",
         "rolled": "L.a703ad46", "pair": "L.a4c1921f"}
CLASSES = {"QUIXA": ["Quixarm", "Quixfur", "Quixprot"], "QUIXB": ["Quixarm", "Subtlety"],
           "QUIXC": ["Quixarm", "Quixslow"],
           # flow_gq_sets.py: a spec the route names in another sense (SENSE), labels of its own set (SET)
           "QUIXD": ["Frost", "Quixarm", "Battle Mage (Frost)", "Battle Mage (Quixarm)"],
           "QUIXE": ["Quixarm", "Battle Mage (Quixnone)"], "QUIXF": ["Quixarm", "Quixset (Quixarm)"]}
WORDS = {"Quixarm": "Квіксзброя", "Quixfur": "Квікслють", "Quixprot": "Квіксзахист", "Subtlety": "Скритність",
         "Quixslow": "Квіксповільний", "Frost": "Іній", "Battle Mage": "Бойовий Маг"}   # what the route says
UK = dict(WORDS, Frost="Мороз", **{"Battle Mage (Frost)": "Бойовий маг (Мороз)",       # the labels ours shows
                                   "Battle Mage (Quixarm)": "Бойовий маг (Квіксзброя)"})
GREY, GOLD, TRAIL = "|cff9d9d9d", "|cffffd100", "|r  |cffffffff12.5|r"


def english():
    """{role: its English template}, by hash (dropped keys too: they are what the stand-in formats)."""
    a = G.addon_dir()
    ens = set(G.code_uses(a)) | set(G.dynamic_uses(a))
    by = {"L." + hashtext.djb2(en): en for en in ens}
    return {r: by[k] for r, k in ROLES.items()}


def specs_feed(K):
    cls = ",".join("%s = %s" % (c, F._list(v)) for c, v in CLASSES.items())
    return "GearQuestSpecsFeed = { %s, classes = { %s } }" % (",".join("%s = %s" % (r, F._q(v)) for r, v in K.items()),
                                                              cls)


def _lua(v):
    if isinstance(v, dict):
        return "{" + ",".join("%s = %s" % (k, _lua(x)) for k, x in v.items()) + "}"
    if isinstance(v, bool):
        return "true" if v else "false"
    return F._q(v) if isinstance(v, str) else str(v)


class Game:
    def __init__(self, cut=None, cuts=None):
        addons = [Addon(F.TARGET, os.path.join(HERE, "gearquest", F.TARGET), session.FLAVOR)]
        addons += [Addon(n, os.path.join(session.REPO, n), session.FLAVOR) for n in ("UADD", F.MODULE)]
        self.c = c = Client(addons, None, "enUS")
        for f in ("flow_gq.lua", "flow_gq_menu.lua", "flow_gq_specs.lua"):
            c.lua.execute(read_text(os.path.join(HERE, f)))
        self.M, self.P = c.H.gq, c.H.gqsp
        self.K, self.T = english(), F.ours()
        for code in (F.locale_src(), F.feed(), specs_feed(self.K)):
            self.M.feed(lua_str(code))
        for name, (file, old, new, _) in (cuts or {}).items():
            self.M.addCut(lua_str(name), lua_str(file), lua_str(old), lua_str(new))
        self.M.cut = lua_str(cut) if cut else None
        c.start()
        c.H.pump(20)
        self.P.stub()
        for en, uk in WORDS.items():
            self.P.say(lua_str(en), lua_str(uk))

    def lines(self, e):
        self.M.wait(0.05)                                   # a new frame: a new tooltip
        t = self.P.lines(self.c.lua.eval(_lua(e)))
        return [txt(x) for x in self.c.lines(t)]

    def at(self, cls, spec=1):
        self.P.at(lua_str(cls), lua_str("s%d" % spec))

    def want(self, which, cls, spec, e, part=None):
        """Its lines for e, whole English (which "en") or whole ours ("uk"), as the stand-in builds them; part:
        only "score", "current" or "others"."""
        uk = which == "uk"
        tp = (lambda r: self.T[ROLES[r]]) if uk else (lambda r: self.K[r])
        lab = (lambda en: UK[en]) if uk else (lambda en: en)
        labels, out = CLASSES[cls], {"score": [], "current": [], "others": []}
        cur = labels[spec - 1]
        if e.get("rank"):
            r = tp("sel") % (lab(cur), tp("rank") % e["rank"])
            if e.get("pair"):
                r += " " + self.K["pair"] % e["pair"]
            out["score"].append(GOLD + r + TRAIL)
        if not e.get("ranked"):
            out["current"].append(GREY + tp("notr") % lab(cur) + "|r")
        for i, en in enumerate(labels, 1):
            if i == spec:
                continue
            rk, rolled = e.get("ranks", {}).get("s%d" % i), e.get("rolled", {}).get("s%d" % i)
            if rk and e.get("suffix") and rolled:
                out["others"].append(self.K["rolled"] % (en, rk, rolled))
            elif rk:
                out["others"].append(tp("other") % (lab(en), rk))
            else:
                out["others"].append(GREY + tp("notr") % lab(en) + "|r")
        if part:
            return out[part]
        return out["score"] + out["current"] + out["others"]


E1 = {"id": 1, "rank": 7, "ranks": {"s2": 3}}


def sp1(check, g):
    g.at("QUIXA")
    got = g.lines(E1)
    ok = got == g.want("uk", "QUIXA", 1, E1) and len(got) == 4
    check("specs 1: every label known: every spec line ours, exact", ok, got)
    return ok


def sp2(check, g):
    g.at("QUIXB")
    e = dict(E1, id=2)
    got = g.lines(e)
    ok = got == g.want("en", "QUIXB", 1, e)
    check("specs 2: a label whose source word has another sense (NO_WORD): every line its English", ok, got)
    return ok


def sp3(check, g):
    g.P.say(lua_str("Quixslow"), lua_str(WORDS["Quixslow"]), 1)
    g.at("QUIXC")
    e = dict(E1, id=3)
    a, b = g.lines(e), g.lines(e)
    ok = a == g.want("en", "QUIXC", 1, e) and b == g.want("uk", "QUIXC", 1, e)
    check("specs 3: a word 'not now': the whole tooltip English; once it comes, ours", ok, [a, b])
    return ok


def sp4(check, g):
    g.at("QUIXA")
    e = dict(E1, id=4)
    uk, en = g.want("uk", "QUIXA", 1, e), g.want("en", "QUIXA", 1, e)
    got = [g.lines(e)]
    g.M.key(True)
    got.append(g.lines(e))
    g.M.key(False)
    got.append(g.lines(e))
    g.M.uadd("gq off")
    got.append(g.lines(e))
    own = bool(g.P.own())
    g.M.uadd("gq on")
    got.append(g.lines(e))
    ok = got == [uk, en, uk, en, uk] and own and not g.P.own()
    check("specs 4: hold key and off: its English exactly; on: ours; off gives its own functions back", ok,
          [own, got])
    return ok


def sp5(check, g):
    g.at("QUIXA")
    e = {"id": 5, "rank": 5, "suffix": "of the Quix", "ranks": {"s2": 4}, "rolled": {"s2": "of the Quixbear"}}
    got = g.lines(e)
    ok = got == g.want("uk", "QUIXA", 1, e, "score") + g.want("uk", "QUIXA", 1, e, "current") \
        + g.want("en", "QUIXA", 1, e, "others")
    check("specs 5: a rolled suffix's name in a line: the other specs' lines its English, whole", ok, got)
    return ok


def sp6(check, g):
    g.at("QUIXA")
    e = {"id": 6, "rank": 2, "pair": "Zorp Shield", "ranked": True, "ranks": {"s2": 1, "s3": 2}}
    got = g.lines(e)
    ok = got == g.want("en", "QUIXA", 1, e, "score") + g.want("uk", "QUIXA", 1, e, "others")
    check("specs 6: an off-hand pair's item in the score line: that line its English, whole", ok, got)
    return ok


def sp7(check, g):
    g.at("QUIXA")
    e = dict(E1, id=7)
    g.P.boom(True)
    got = g.lines(e)
    g.P.boom(False)
    err = txt(g.P.lastError()) or ""
    ok = got == g.want("en", "QUIXA", 1, e) and "a spec template broke" in err
    check("specs 7: our part throws: every line its English, the error reported", ok, [got, err[:120]])
    return ok


def sp8(check, g):
    g.at("QUIXA")
    got = txt(g.P.preview(lua_str("Quixarm"), 3))
    ok = got == g.K["other"] % ("Quixarm", 3)
    check("specs 8: a spec line it builds outside these parts: its English", ok, got)
    return ok


def sp9(check, g):
    g.at("QUIXA")
    e = dict(E1, id=9)
    g.P.later()
    g.M.uadd("gq off")
    stays, a = bool(g.P.top()), g.lines(e)
    g.M.uadd("gq on")
    top, b = not g.P.top(), g.lines(e)
    ok = stays and top and a == g.want("en", "QUIXA", 1, e) and b == g.want("uk", "QUIXA", 1, e)
    check("specs 9: a later wrapper stays on off (its English); on wraps ours on top again (ours)", ok,
          [stays, top, a, b])
    return ok


def halves(check, g):
    out = []
    halves_mods.gq(lambda name, ok, detail="": out.append(bool(ok)), g.c)
    return bool(out) and all(out)


STEPS = [sp1, sp2, sp3, sp4, sp5, sp6, sp7, sp8, sp9]


def run(check):
    if not F.module_there() or not F.installed():
        check("specs: skipped (GearQuest Forever or the module not there)", True)
        return
    import flow_gq_sets
    g = Game()
    for step in STEPS + flow_gq_sets.STEPS:
        step(check, g)
    errors(g.c, check, "specs")


# ── Mutants: each cuts one fix out of the module; its step must fail ─────────────────────────────

SP, LC, MD = "Specs.lua", "Locale.lua", "Module.lua"
CUTS = {
    "block": (LC, "pcall(Lc.block or Ours, key)", "pcall(Ours, key)", "sp1"),
    "install": (MD, "    U.SafeCall(ns.Specs.Install)\n", "", "sp1"),
    "noword": (SP, " or NO_WORD[en] then return nil end", " then return nil end", "sp2"),
    "sig": (SP, "    if sig ~= last then\n", "    if false then\n", "sp3"),
    "frame": (SP, "    if now and decided.at == now then", "    if false then", "sp3"),
    "sync": (MD, "    U.SafeCall(ns.Specs.Sync)  ", "  ", "sp4"),
    "restore": (MD, "    U.SafeCall(ns.Specs.Restore)\n", "", "sp4"),
    "spoil": (SP, "    if Spoils(key) then spoiled = true end\n", "", "sp5"),
    "rerun": (SP, '        sp, r = Build("en", nil, own, ...)\n', "", "sp6"),
    "hookerr": (SP, "    Fault(r)\n    spoiled = true\n", "    Fault(r)\n", "sp7"),
    "pref": (LC, 'if ours and type(s) == "string" and s:find("p", 1, true) then pkeys[key], ours = ours, nil end',
             "", "sp8"),
    # wraps each part once ever: on after a later wrapper, ours is not on top again
    "ontop": (SP, '        if type(cur) == "function" and not under[cur] then\n            local mine = Make(p[3])\n'
              '            under[mine] = cur\n            t[p[2]] = mine\n',
              '        if type(cur) == "function" and not under[cur] and not (Sp.made or {})[p[2]] then\n'
              '            local mine = Make(p[3])\n            under[mine] = cur\n            t[p[2]] = mine\n'
              '            Sp.made = Sp.made or {}; Sp.made[p[2]] = true\n', "sp9"),
    "screen": ("Screen.lua", "        local o = ns.Specs.Label(v, toEnglish)\n", "        local o = v\n", "halves"),
}


def prove():
    import flow_gq_sets as S
    cuts = dict(CUTS, **S.CUTS)
    bad = []
    for name, (_, _, _, step) in cuts.items():
        g = Game(cut=name, cuts=cuts)
        ok = getattr(S if name in S.CUTS else sys.modules[__name__], step)(lambda *_: None, g)
        cut = bool(g.M.wasCut)
        print(("ok    " if cut and ok is False else "FAIL  ") + f"cut {name}: cut={cut}, step {step} ok={ok}")
        if not (cut and ok is False):
            bad.append(name)
    print(f"{len(cuts) - len(bad)}/{len(cuts)} cuts break their step")
    return 1 if bad else 0


if __name__ == "__main__":       # alone: python3 tools/harness/flow_gq_specs.py [--prove]
    if "--prove" in sys.argv:
        sys.exit(prove())
    res = []
    run(lambda name, ok, detail="": res.append((name, bool(ok), str(detail))))
    for n, ok, d in res:
        print(("ok    " if ok else "FAIL  ") + n + (f"  [{d[:600]}]" if d and not ok else ""))
    print(f"{sum(ok for _, ok, _ in res)}/{len(res)} passed")
    sys.exit(0 if all(ok for _, ok, _ in res) else 1)
