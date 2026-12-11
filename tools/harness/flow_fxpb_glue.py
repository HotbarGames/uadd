"""ForeverXP Bar proofs: each mutant cuts the module's code in memory; its flow step must fail.

  * glue (lesson 51): Fonts.lua's U.Glue.Watch cut; the held bullet step fails.
  * fonthook (lesson 84): the SetFont hook put on only after our own SetFont, as before; a label that starts in
    a Cyrillic font has none, stays settled and keeps a Latin font it gets later (flow_fxpb_settled.py).
  * stalesettled (lesson 84): Sync marks a hidden text stale but leaves it settled; shown by a child frame while
    held, it stays Ukrainian.

Run by `python3 tools/harness/flow_fxpb.py --prove`.
"""
import os

import loader
import session
from flow_fxpb_settled import FONT_STEP, HELD_STEP
from loader import read_text

GLUE_STEP = "Shift: Completed and Rested English, its bullet swapped"
HOOK = ("    if not hookedFont[fs] then\n        hookedFont[fs] = true\n        hooksecurefunc(fs, \"SetFont\", OnFont)\n"
        "        if fs.SetFontObject then hooksecurefunc(fs, \"SetFontObject\", OnFont) end\n    end\n")
SETFONT = "    if not ok then error(err, 0) end\n    UADD.Glue.Watch"
# name: (file, [(old, new)], step)
MUTANTS = {
    "glue": ("Fonts.lua", [('    UADD.Glue.Watch(fs, "fxpb")', "")], GLUE_STEP),
    "fonthook": ("Fonts.lua", [(HOOK + "    local t = ", "    local t = "),
                               (SETFONT, "    if not ok then error(err, 0) end\n" + HOOK + "    UADD.Glue.Watch")], FONT_STEP),
    "stalesettled": ("Texts.lua", [("stale[fs], settled[fs] = true, nil end", "stale[fs] = true end")], HELD_STEP),
}


def one_proof(run_checks, module, name):
    fname, cuts, step = MUTANTS[name]
    path = os.path.join(session.REPO, module, fname)
    src = read_text(path)
    for old, new in cuts:
        if src.count(old) != 1:
            print(f"PROOF BAD {name}: its line is in {fname} {src.count(old)} times")
            return False
        src = src.replace(old, new)
    plain = loader.read_text
    loader.read_text = lambda p: src if p.replace("\\", "/").endswith("/" + module + "/" + fname) else plain(p)
    try:
        failed = [f"{x.name} [{x.detail}]" for x in run_checks()[0] if step in x.name and not x.ok]
    finally:
        loader.read_text = plain
    print(("proof ok  " if failed else "PROOF BAD ") + f"{name} ({step}): " + "; ".join(failed)[:300])
    return bool(failed)


def glue_proof(run_checks, module):
    """Every mutant above; False when one of them leaves its step passing."""
    return all([one_proof(run_checks, module, name) for name in MUTANTS])
