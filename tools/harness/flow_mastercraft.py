"""UADD_Mastercraft on a stand-in for Mastercraft (tools/harness/mastercraft), which holds none of its English: this
flow reads the texts from the installed addon (tools/mc_text_lib.py) and gives them to the stand-in before the game
starts. The expected Ukrainian is the module's own data (ns.MC, read by M.want and M.fill in flow_mastercraft.lua).
  * Game A (English client): stand-in, UADD, UADD_Mastercraft. Font strings made the way Mastercraft makes them
    (mcSetText, mcRaw, mcUpper, mcFitTo), in MastercraftFrame (at load) and MastercraftGoals (after login, found
    by the CreateFontString hook). Ours where we have it, an unknown line English; Ukrainian capitals; colour and
    outer spaces kept; a button label shrinks to fit; fonts read back; a tooltip line from Mastercraft's code
    changes, from other code not; chat likewise; hold key and off: English, key up and on: ours; no half lines.
    The hold key on a shown tooltip: flow_mc_hold.py.
  * Game C (ruRU client): the module does nothing and says why.
"""
import collections
import gc
import os
import re
import sys

import flow_mc_games                        # games A and C, split out for the size budget
import halves_mods
import session
from halves_cover import kinds

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import hashtext  # noqa: E402
import mc_text_lib as L  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE = "UADD_Mastercraft"
DATA = os.path.join(session.REPO, MODULE, "data")
UNKNOWN = "Glimmering quixberry pudding"
COLOUR = "|cffffd100"


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def addon_dir():
    try:
        import make_mc_text
        return make_mc_text.addon_dir()
    except Exception:                       # mc_rules may be half-edited: the same lookup
        from pathlib import Path
        import addons_path
        base = addons_path.addons_dir()
        return Path(base) / "Mastercraft"


def shipped():
    """(exact keys {key: uk}, templates {id: [sort letters]}) parsed from the module's data files."""
    exact, temps = {}, {}
    for name in sorted(os.listdir(DATA)):
        with open(os.path.join(DATA, name), encoding="utf-8") as f:
            for line in re.sub(r'" \.\.\n    "', "", f.read()).splitlines():   # joins make_mc_text's wrap() cuts
                m = re.match(r'E\["([^"]+)"\] = "(.*)"$', line.rstrip("\n"))
                if m:
                    exact[m.group(1)] = m.group(2)
                m = re.match(r'T\[#T \+ 1\] = \{ id = "([^"]+)".*sort = \{([^}]*)\}', line)
                if m:
                    temps[m.group(1)] = re.findall(r'"(\w)"', m.group(2))
    return exact, temps


def rows():
    """Mastercraft's English: [(en, kind)], or [] when it is not installed."""
    d = addon_dir()
    if not os.path.isdir(d):
        return []
    return [(en, kind) for en, kind, _, _, _ in L.source(d)]


def picks(src, exact, temps):
    """Real texts for each path: plain English, single line, whole texts we ship."""
    plain = [en for en, kind in src if kind == "exact" and "|" not in en and hashtext.key(en) in exact]
    plain.sort(key=len)
    short = [e for e in plain if 4 <= len(e) <= 14]
    mid = [e for e in plain if 15 <= len(e) <= 40]
    longer = [e for e in plain if 60 <= len(e) <= 200]
    fit = [e for e in short if len(exact[hashtext.key(e)].encode()) > len(e) + 4]
    tpl = [en for en, kind in src if kind == "template" and hashtext.key(en) in temps
           and set(kinds(en)) == {"d"} and set(temps[hashtext.key(en)]) == {"v"}
           and "|" not in en and len(en) < 80]
    if len(short) < 3 or len(mid) < 5 or not longer or not fit or not tpl:
        return None
    return {"label": short[0], "colour": short[1], "spaces": short[2], "fit": fit[0], "upper": mid[0],
            "long": longer[0], "tip": mid[1], "tip2": mid[2], "tip3": mid[3], "chat": mid[4], "tpl": tpl[0]}


def _feed(M, p):
    tv = tuple(range(3, 3 + len(kinds(p["tpl"]))))
    p["tpl_en"] = p["tpl"] % tv
    p["tpl_vals"] = tuple(str(v) for v in tv)
    load = [("label", p["label"], "", 12, 0), ("colour", COLOUR + p["colour"] + "|r", "", 12, 0),
            ("spaces", "  " + p["spaces"] + " ", "", 12, 0), ("upper", p["upper"], "upper", 14, 0),
            ("fit", p["fit"], "fit", 12, len(p["fit"]) * 6 + 12), ("unknown", UNKNOWN, "", 12, 0)]
    later = [("goals:long", p["long"], "", 12, 0), ("goals:tpl", p["tpl_en"], "", 12, 0),
             ("goals:unknown", UNKNOWN, "", 12, 0)]
    for where, rows_ in (("load", load), ("later", later)):
        for name, text, how, size, width in rows_:
            M.feed(where, name, lua_str(text), how, size, width)


def _game(addons, locale, p=None, pre=None):
    c = Client(addons, None, locale)
    if pre:
        pre(c)                              # mc_prove: a fix cut out before the flow's Lua
    c.lua.execute(read_text(os.path.join(HERE, "flow_mastercraft.lua")))
    M = c.H.mc
    if p:
        _feed(M, p)
    c.start()
    c.H.pump(60)
    return c, M


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def _stand_in():
    return Addon("Mastercraft", os.path.join(HERE, "mastercraft"), session.FLAVOR)


def _snap(M):
    return {txt(k): txt(v) for k, v in M.snap().items()}


def _errors(c, check, step):
    errs = c.errors()
    check(f"{step}: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))


def _diff(a, b):
    names = sorted(n for n in set(a) | set(b) if a.get(n) != b.get(n))
    return len(names), names[:4]


def _want(M, en):
    return txt(M.want(lua_str(hashtext.key(en))) or "")


def run(check, facts, prove=False):
    if not module_there():
        check("UADD_Mastercraft is there", False, "no UADD_Mastercraft/UADD_Mastercraft.toc")
        return
    src = rows()
    if not src:
        check("Mastercraft checks (skipped: Mastercraft is not installed)", True, "")
        halves_mods.mc(check, None, None, None)
        return
    exact, temps = shipped()
    p = picks(src, exact, temps)
    check("real texts for each path read from the installed Mastercraft", p, len(src))
    if not p:
        return
    flow_mc_games.game_a(sys.modules[__name__], check, facts, p, src, temps)
    gc.collect()
    import flow_mc_code                     # lines it builds in code: a game of their own
    flow_mc_code.run(check, sys.modules[__name__], src)
    gc.collect()
    import flow_mc_code2                    # the lines of the owner's screenshots (2026-11-20)
    flow_mc_code2.run(check, sys.modules[__name__], src)
    gc.collect()
    import flow_mc_sources                  # the lines `/uadd missed` caught (2026-11-28)
    flow_mc_sources.run(check, sys.modules[__name__], src)
    gc.collect()
    import flow_mc_reported                 # the blueprint lines with the installed UALL Forever (2026-11-29)
    flow_mc_reported.run(check, sys.modules[__name__], src)
    gc.collect()
    import flow_mc_readback                # its SetFont of our file read back (lesson 48)
    flow_mc_readback.run(check, sys.modules[__name__], src)
    gc.collect()
    import flow_mc_hold, flow_mc_glue       # the hold key on a shown tooltip; 2.3.2's glued lines (2026-12-02)
    import flow_mc_recipe                   # 2.3.3's "<recipe> (<profession> N)" lines (2026-12-02)
    import flow_mc_tipdeep                  # its rows on an item's tooltip, many hooks after ours (2026-12-02)
    import flow_mc_shot1216                 # a material tooltip's title, the share button, the cost line
    import flow_mc_shot1221                 # the YOU tag, half lines from slots, names on its window's tooltips
    import flow_mc_home                     # 2.5.4's Crafters start page, the real one (2026-12-29)
    import flow_mc_dots                     # " · " on its own strings, held: no box (2026-12-29)
    import flow_selftest_mc                 # /uadd audit with its recipe (UADD_Mastercraft/SelfTest.lua)
    for f in (flow_mc_hold, flow_mc_glue, flow_mc_recipe, flow_mc_tipdeep, flow_mc_shot1216, flow_mc_shot1221,
              flow_mc_home, flow_mc_dots, flow_selftest_mc):
        f.run(check, sys.modules[__name__], src)
        gc.collect()
    flow_mc_games.game_c(sys.modules[__name__], check, p)
    if prove:
        gc.collect()
        import mc_prove                     # one fix cut out of Font.lua: the refill step must fail
        mc_prove.mutants(sys.modules[__name__], check, p)
        gc.collect()
        for f in (flow_mc_readback, flow_mc_reported, flow_mc_hold, flow_mc_glue, flow_mc_recipe, flow_mc_tipdeep,
                  flow_mc_shot1216, flow_mc_shot1221, flow_mc_home, flow_mc_dots,
                  flow_selftest_mc):
            f.mutants(check, sys.modules[__name__], src)


Check = collections.namedtuple("Check", "name ok detail")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks, facts = [], {}

    def check(name, ok, detail=""):
        checks.append(Check("mc: " + name, bool(ok), str(detail)))
    run(check, facts, prove)
    return checks, facts


if __name__ == "__main__":       # alone: python3 tools/harness/flow_mastercraft.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
