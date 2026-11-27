"""Proofs for flow_att.py (run by `python3 tools/harness/flow_att.py --prove`): each mutant cuts one fix out of
UADD_Attune and wants its step to fail.

  * drop: Fonts.Give back to the old Drop (T.Forget forgets the record and leaves our font on a line that is
    no longer Attune's): "lent label taken" fails.
  * forced: Fonts.Give without U.FontsForced (held, the core keeps ours on a line no one gives back later):
    "lent label taken while held" fails.
  * left: Fonts.Restore gives the fonts back but keeps each record: "off: no record of its font left" fails
    (flow_att.py `_left` can fail).
"""
import os

import flow_att_game as G
import loader
import session

FONTS = "UADD_Attune/Fonts.lua"
GIVE = "    pcall(UADD.FontsForced, UADD.CyrUnfix, fs, changed)\n"
RESTORE = "        pcall(UADD.CyrUnfix, fs, changed)\n        guard = false\n    end\nend"

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    "drop": (FONTS, GIVE, "    changed[fs] = nil\n", "att: lent label taken: "),
    "forced": (FONTS, GIVE, "    pcall(UADD.CyrUnfix, fs, changed)\n", "att: lent label taken while held"),
    "left": (FONTS, RESTORE, "        pcall(UADD.CyrUnfix, fs, { [fs] = changed[fs] })\n        guard = false\n    end\nend",
             "att: off: no record of its font left"),
}


def _cut(path, old, new):
    with open(os.path.join(session.REPO, path), encoding="utf-8") as f:
        text = f.read()
    assert text.count(old) == 1, (path, old)
    return text.replace(old, new)


def prove(run_checks):
    """Runs each mutant through run_checks(); returns how many proofs were bad."""
    plain, game, bad = loader.read_text, G.game, 0
    for name, (path, old, new, step) in MUTANTS.items():
        text = _cut(path, old, new)

        def read(p, text=text, path=path):
            if p.replace("\\", "/").endswith("/" + path):
                return text.encode("utf-8").decode("latin-1")   # as read_text: bytes as they are
            return plain(p)

        def quiet(*a, **k):
            c, M = game(*a, **k)
            c.H.boxQuiet = True          # a mutant's boxes are wanted (its step fails), not a finding (lesson 45)
            return c, M
        loader.read_text, G.game = read, quiet
        try:
            cs, _ = run_checks()
            failed = [f"{x.name} [{x.detail}]" for x in cs if x.name.startswith(step) and not x.ok]
        except Exception as e:           # the cut itself broke the flow: no proof
            failed = []
            print(f"  flow stopped: {e!r}"[:300])
        finally:
            loader.read_text, G.game = plain, game
        print(("proof ok  " if failed else "PROOF BAD ") + name + ": " + "; ".join(failed)[:300])
        bad += not failed
    return bad
