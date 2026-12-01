"""UADD_Mastercraft with the installed UALL Forever itself (no stub routes, no ClassicUA), as on the owner's character
of 2026-11-29: a supply faction's line.

  * A supply faction's line: UALL Forever has the faction's word, but no hook of its looks a faction up by its English
    name (lesson 49), so with UALL Forever alone the line stays whole English. With ClassicUA it is ours
    (flow_mc_sources: the faction through a route).
  * Mastercraft 2.3.1 dropped the camping objects' blueprint lines (CampData "reported", Tabs/Forever HowText): the
    cases that read them from the installed CampData are gone.

Alone: python3 tools/harness/flow_mc_reported.py [--prove]; --prove also runs MUTANTS, each must fail its step."""
import gc
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import session  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402

GREY = "|cff8a93a6"
ROUTES = ("Text", "Zone", "Npc", "Item")      # UADD_Mastercraft/Words.lua ROUTES, in its order
MUTANTS = {}
ASK = """function(s)
    for _, k in ipairs({ %s }) do
        local look = UADD.UALL and UADD.UALL[k]
        if type(look) == "function" then
            local ua = look(s)
            if type(ua) == "string" and ua ~= "" then return ua end
        end
    end
end""" % ", ".join(f'"{r}"' for r in ROUTES)


def uallf_dir():
    d = os.path.join(session.addons_dir(), "UALLF")
    return d if os.path.isfile(os.path.join(d, "UALLF.toc")) else None


def supply_faction(d):
    """A supply faction UALL Forever has a word for, by its English name (UALLF/Factions.lua, read at test time)."""
    try:
        data = open(os.path.join(d, "Factions.lua"), encoding="utf-8", errors="replace").read()
    except OSError:
        return None
    m = re.search(r'\["([A-Za-z\' ]+ Supply and Logistics)"\] = "[^"]+"', data)
    return m and m[1]


def _game(F, d, cut=None):
    c = Client([F._stand_in(), F._addon("UADD"), Addon("UALLF", d, session.FLAVOR), F._addon(F.MODULE)], None, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_mastercraft.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_mc_code.lua")))
    if cut:
        import mc_prove
        c.lua.execute(mc_prove.CUT_LUA)
        m = c.H.mccut
        m.addon, m.file, m.old, m.new = map(lua_str, (F.MODULE,) + tuple(cut))
        c.H.boxQuiet = True
    c.start()
    c.H.pump(200)
    return c, c.H.mcCode


def steps(check, F, src, cut=None):
    d = uallf_dir()
    if not d:
        check("real UALL Forever (skipped: UALLF is not installed)", True, "")
        return False
    faction = supply_faction(d)
    check("real UALL Forever: a supply faction read from the installed addon", bool(faction), faction)
    if not faction:
        return False
    c, C = _game(F, d, cut)
    look = c.ev(ASK)

    def ask(s):
        ua = look(lua_str(s))
        return txt(ua) if ua else None
    C.text(lua_str("rp1"))
    line = f"{faction}  {GREY}Neutral  75 / 3000|r"
    got = txt(C.set(lua_str("rp1"), lua_str(line)))
    check("real UALL Forever alone: no route knows a faction by its English (lesson 49), the line stays English",
          ask(faction) is None and got == line, (ask(faction), got))
    was = bool(c.H.mccut.wasCut) if cut else False
    del c, C
    gc.collect()
    return was if cut else True


def run(check, F, src):
    steps(check, F, src)
    gc.collect()


def mutants(check, F, src):
    for name, (f, old, new, step) in MUTANTS.items():
        k = read_text(os.path.join(session.REPO, F.MODULE, *f.split("/"))).count(old)
        if k != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {k} times")
            continue
        got = []
        was = steps(lambda what, ok, detail="": got.append((what, ok)), F, src, (f, old, new))
        bad = [w for w, ok in got if not ok]
        check(f"mutant {name}: {f} fix cut, '{step}' fails", was and any(step in w for w in bad), f"cut={was}; failed: {bad}")


if __name__ == "__main__":
    import flow_mastercraft as F
    out = []

    def check(name, ok, detail=""):
        out.append((name, bool(ok), detail))
    rows = F.rows()
    if not rows:
        check("real UALL Forever (skipped: Mastercraft is not installed)", True)
    else:
        run(check, F, rows)
        if "--prove" in sys.argv:
            mutants(check, F, rows)
    for name, ok, detail in out:
        print(("ok    " if ok else "FAIL  ") + name + (f"  [{detail}]" if detail != "" and not ok else ""))
    print(f"{sum(ok for _, ok, _ in out)}/{len(out)} passed")
    sys.exit(0 if all(ok for _, ok, _ in out) else 1)
