"""The keys ForeverDungeonJournal's own files set late (journal 4.0.3): `if t.KEY == nil then t.KEY = text end` in a
locale table as the file loads, or from a list of quoted keys, with the texts in a table by language that names no key.

No reader of `enUS = { KEY = "text" }` tables finds them. Here only their names, for test_dj_strings.py ("our key is
one the journal knows"); that its enUS table really has each, its English, its shape and "no late key is missed" are
checked in the loaded addon, where the texts are whole: tools/harness/flow_dj_late.py.
"""
import re

SET = re.compile(r"\.([A-Z][A-Z0-9_]*)\s*[=,]")        # t.KEY = text; t.KEY, t.KEY_TIP = pair[1], pair[2]
FIELD = re.compile(r"\b([A-Z][A-Z0-9]*_[A-Z0-9_]+)\s*=\s*\{")     # KEY = { enUS = "text", ... }
QUOTED = re.compile(r'"([A-Z][A-Z0-9]*_[A-Z0-9_]+)"')             # a list of keys, or FDJ.L("KEY")
BUILT = re.compile(r'"([A-Z][A-Z0-9_]*_)"\s*\.\.\s*id\b')          # "KEY_" .. id: the start, then a quest's number


def unknown(ours, texts):
    """Those of our keys the given Lua texts neither set nor name."""
    out, starts = set(), set()
    for text in texts:
        for rx in (SET, FIELD, QUOTED):
            out |= set(rx.findall(text))
        starts |= set(BUILT.findall(text))
    return sorted(k for k in set(ours) - out
                  if not any(k.startswith(s) and k[len(s):].isdigit() for s in starts))
