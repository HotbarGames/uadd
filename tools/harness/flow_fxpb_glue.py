"""ForeverXP Bar glue proof (lesson 51): cut Fonts.lua's U.Glue.Watch in memory; the held bullet step must fail.

Run by `python3 tools/harness/flow_fxpb.py --prove`.
"""
import os

import loader
import session
from loader import read_text

GLUE_STEP = "Shift: Completed and Rested English, its bullet swapped"


def glue_proof(run_checks, module):
    """Mutant `glue`: without the swap the held line keeps its bullet in our file, so its step fails."""
    path = os.path.join(session.REPO, module, "Fonts.lua")
    old = '    UADD.Glue.Watch(fs, "fxpb")'
    src = read_text(path)
    if src.count(old) != 1:
        print(f"PROOF BAD glue: its line is in Fonts.lua {src.count(old)} times")
        return False
    plain = loader.read_text
    loader.read_text = lambda p: src.replace(old, "") if p.replace("\\", "/").endswith("/" + module + "/Fonts.lua") \
        else plain(p)
    try:
        failed = [f"{x.name} [{x.detail}]" for x in run_checks()[0] if GLUE_STEP in x.name and not x.ok]
    finally:
        loader.read_text = plain
    print(("proof ok  " if failed else "PROOF BAD ") + "glue (" + GLUE_STEP + "): " + "; ".join(failed)[:300])
    return bool(failed)
