"""The family member step (family_member.lua) for the flows of modules that font their labels on game family objects
(flow_autopotion.py, flow_lsw.py), and its mutant.

UADD's self-test of 2026-12-11 found AutoPotion's and LayerSwap's labels left in Fonts\\FRIZQT___CYR.TTF after
"/uadd <module> off": the client draws a family's Cyrillic in its own member and then reports that file and no
object, so the module saved that file as the label's own and gave it back at off (lessons 18, 32, 45)."""
import os

import loader
import session
from loader import read_text

HERE = os.path.dirname(os.path.abspath(__file__))
NAME = "family member: off gives each label its own font back"
REDO = "family member: a Latin font set later redoes ours"
SKIP = ("    if not changed[fs] and UADD.CyrHolds(fs) and not UADD.OurObject(fs:GetFontObject()) then family[fs] = "
        "UADD.OwnCyr(fs) return true end\n")
HOOKS = ('    if not hookedFont[fs] then              -- before the skip below (as UADD/AceFont.lua): a Latin font set'
         ' later redoes ours\n        hookedFont[fs] = true\n        hooksecurefunc(fs, "SetFont", OnFont)\n'
         '        if fs.SetFontObject then hooksecurefunc(fs, "SetFontObject", OnFont) end\n    end\n')


def step(check, c, key):
    """The step on a running game (its window shown): some labels Ukrainian, none left in UADD's file at off."""
    c.lua.execute(read_text(os.path.join(HERE, "family_member.lua")))
    uk, bad = c.H.MemberStep(key)
    bad = [str(x) for x in bad.values()]
    check(NAME, int(uk) > 0 and not bad, f"{int(uk)} Ukrainian; " + "; ".join(bad)[:300])


def before_login(c):
    """The model on in a fresh game before c.start(): the member draws every family label from the first frame."""
    c.lua.execute(read_text(os.path.join(HERE, "family_member.lua")))
    c.H.MemberOn()


def redo(check, c, key):
    """In a game started after before_login (its window shown): a Latin font set later must redo ours, no boxes."""
    n, bad = c.H.MemberRedo(key)
    bad = [str(x) for x in bad.values()]
    check(REDO, int(n) > 0 and not bad, f"{int(n)} tried; " + "; ".join(bad)[:300])


def prove(run_checks, module):
    """Each fix undone in <module>/Fonts.lua (served, never written): its step must fail. Returns how many did not."""
    path = os.path.join(session.REPO, module, "Fonts.lua")
    with open(path, encoding="utf-8") as f:
        src = f.read()
    bad = 0
    for name, swaps in ((NAME, ((SKIP, ""),)), (REDO, ((HOOKS, ""), (SKIP, SKIP + HOOKS)))):   # REDO: hooks after it
        if any(src.count(old) != 1 for old, _ in swaps):
            print(f"PROOF BAD {name}: its fix is not in {module}/Fonts.lua exactly once")
            bad += 1
            continue
        cut = src
        for old, new in swaps:
            cut = cut.replace(old, new)
        bad += _prove(run_checks, module, cut, name)
    return bad


def _prove(run_checks, module, cut, name):
    plain = loader.read_text
    want = "/" + module + "/Fonts.lua"

    def read(p):
        if p.replace("\\", "/").endswith(want):
            return cut.encode("utf-8").decode("latin-1")   # as read_text: bytes as they are
        return plain(p)
    loader.read_text = read
    try:
        cs, _ = run_checks()
        failed = [f"{x.name} [{x.detail}]" for x in cs if name in x.name and not x.ok]
    except Exception as e:  # noqa: BLE001
        failed = []
        print(f"  flow stopped: {e!r}"[:300])
    finally:
        loader.read_text = plain
    print(("proof ok  " if failed else "PROOF BAD ") + name + ": " + "; ".join(failed)[:300])
    return 0 if failed else 1
