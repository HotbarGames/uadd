"""The details file tools/drift.py writes per drifted module (local/drift/<module>.txt, git-ignored: it holds the
addon's English), with our Ukrainian for each old text, for the translator. Moved out of drift.py (its size).
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import hashtext as H  # noqa: E402


def our_uk(lines, row, allowed=False):
    """The first line of our data that names the row's key or hash (holds our Ukrainian), or ""."""
    if not row:
        return ""
    tag, key, en, _ = row
    terms = [H.key(en), H.djb2(en)] + ([key, H.key(key), H.djb2(key)] if key else [])
    if allowed:
        terms.append(en)
    pat = re.compile("|".join(r"(?<![\w:])" + re.escape(t) + r"(?![\w:])" for t in terms if t))
    return next((ln[:200] for ln in lines if pat.search(ln)), "")


def esc(s):
    return (s or "").replace("\\", "\\\\").replace("\n", "\\n")


def detail(mod, info, lines, allowed=False):
    out = [f"# {mod}: {info['addon']} {info['old']} -> {info['new']}. Made by tools/drift.py.",
           "# Holds the addon's English: never commit. uk: is the first line of our data naming the old key or hash.", ""]
    if not info["exact"]:
        out += ["# No local/drift/base.json for this record: new = every text our data does not name (texts kept",
                "# English on purpose too); gone is a count only.", ""]
    for r in info["newTexts"]:
        out += [f"== new {r[0]}", "key: " + esc(r[1]), "en: " + esc(r[2]),
                "slots: " + " ".join(m.group(0) for m in H.SLOT.finditer(r[2])), "where: " + r[3], ""]
    for o, n, ratio in info["changedTexts"]:
        out += [f"== changed {n[0]} ratio {ratio or 'same key'}", "key: " + esc(n[1]),
                "old: " + (esc(o[2]) if o[2] is not None else "(old English not kept)"), "en: " + esc(n[2]),
                "slots: " + " ".join(m.group(0) for m in H.SLOT.finditer(n[2])), "where: " + n[3],
                "uk: " + our_uk(lines, o if o[2] is not None else n, allowed), ""]
    for i, o in info["goneTexts"]:
        out += [f"== gone {i}", "en: " + (esc(o[2]) if o else "(English not kept)"), "uk: " + our_uk(lines, o, allowed), ""]
    if not info["exact"] and info["goneCount"]:
        out += [f"== gone: at least {info['goneCount']} text(s), count only (no local/drift/base.json)", ""]
    out += [f"== new file {f}" for f in info["newFiles"]] + [f"== gone file {f}" for f in info["goneFiles"]]
    return "\n".join(out) + "\n"
