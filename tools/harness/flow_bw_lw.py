"""LittleWigs for flow_bw.py step 14: the real texts a LittleWigs_Forever boss shows on BigWigs' runtime, read from the
installed addons at run time and handed to the stand-in (tools/harness/bw/LittleWigs_Forever) as BigWigsStandIn.LW.
LittleWigs and BigWigs are all rights reserved: nothing here names their English.

  boss        the first boss file's own locale value (its boss name, a game name: the name routes give its word)
  active      the common word its warmup bar shows (CL.active)
  option      the name and description of the common option "warmup" (L.warmup, L.warmup_desc)

Missing LittleWigs_Forever (or BigWigs): None, the step says what it skipped. Installed but a text not found: an error,
so the step FAILS (lesson 63).

For step 15 (flow_bw6.lua), BigWigsStandIn.BW: the boss tabs' list header (the server's name, which stays English) and
two lines its options page glues after a piece (the slash commands' title and one command's line)."""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bw_source as S  # noqa: E402
from bw_locale import locales  # noqa: E402

PACK = "LittleWigs_Forever"
OWN_L = re.compile(r"SetDefaultLocale\(\s*\{\s*\w+\s*=\s*\"([^\"]+)\"")
PATHS = {"active": "CL.active", "option": "L.warmup", "optionDesc": "L.warmup_desc"}


def real():
    """{boss, active, option, optionDesc} or None when the pack or BigWigs is not installed."""
    loader = S.addon_dir()
    pack = loader.parent / PACK
    if not (loader / S.TOC).is_file() or not (pack / (PACK + ".toc")).is_file():
        return None
    boss = None
    for rel in S.toc_files(pack, PACK + ".toc"):
        p = pack / rel
        m = OWN_L.search(p.read_text(encoding="utf-8", errors="replace")) if p.is_file() else None
        if m:
            boss = m.group(1)
            break
    loc = locales(loader)
    out = {k: loc.get(path) for k, path in PATHS.items()}
    out["boss"] = boss
    gone = [k for k, v in out.items() if not isinstance(v, str) or not v]
    if gone:
        raise ValueError(f"{PACK}: not found in the installed addons: {', '.join(gone)}")
    return out


REAL = {"header": "L.forever", "slashTitle": "L.slashDescTitle", "slashPull": "L.slashDescPull"}


def real_bw():
    """For step 15: {header, slashTitle, slashPull} (the boss tabs' list header; the options page's slash commands'
    title and a line, glued after a piece) or None when BigWigs is not installed."""
    loader = S.addon_dir()
    if not (loader / S.TOC).is_file():
        return None
    loc = locales(loader)
    out = {k: loc.get(path) for k, path in REAL.items()}
    gone = [k for k, v in out.items() if not isinstance(v, str) or not v]
    if gone:
        raise ValueError(f"BigWigs: not found in the installed addons: {', '.join(gone)}")
    return out


def give(c, lua_str):
    """Put the real texts on the stand-in (before the pack loads); an error is kept for the step to FAIL with."""
    stand = c.lua.globals().BigWigsStandIn
    try:
        b = real_bw()
    except Exception as e:  # noqa: BLE001 - step 15 fails with it
        stand.BWERR = lua_str(f"{type(e).__name__}: {e}")
        b = None
    if b is not None:
        stand.BW = c.lua.table(**{k: lua_str(v) for k, v in b.items()})
    try:
        r = real()
    except Exception as e:  # noqa: BLE001 - the step fails with it
        stand.LWERR = lua_str(f"{type(e).__name__}: {e}")
        return
    if r is not None:
        stand.LW = c.lua.table(**{k: lua_str(v) for k, v in r.items()})
