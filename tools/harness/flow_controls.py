"""Checks for the texts of Questie 12.8's own options controls (UADD_Questie/ControlFont.lua).

Questie 12.8 draws row titles, descriptions, container titles, slider texts, a dropdown's value and
the entries of its menu in the client's shared fonts, which have no "і", "ї", "є", "ґ". Each such
Ukrainian text must be in our font at its own size and flags, stay so when its frame is set up
again, keep ours (its record too) with the show-original key held (owner, 2026-11-27: only the text changes),
and get exactly its own font back on "off" and on an English text after combat.
The Lua side is flow_controls.lua.
"""
from loader import txt


def first(f, c, step):
    """Every settings-panel tab: labels in our font, after re-layout, the menu, the key, combat."""
    counts, bad = (txt(x) for x in c.F.controlFonts())
    kinds = dict(p.split(" ") for p in counts.split(", ") if p)
    full = all(n.split("/")[0] == n.split("/")[1] for n in kinds.values())
    want = ("title", "description", "container", "slider", "dropdown")
    missing = [k for k in want if k not in kinds]
    f.check(f"{step}: options labels, descriptions, slider and dropdown text in our font, size kept",
            full and not missing and not bad, counts + (f"; missing {missing}" if missing else "") + (f"; {bad}" if bad else ""))
    ok, n = c.F.controlRecycle()
    f.check(f"{step}: options texts still ours after re-layout and frame set-up again", n > 0 and ok == n, f"{ok}/{n}")
    ok, detail = c.F.controlMenu()
    f.check(f"{step}: dropdown menu entries ours while open, own font after", ok, txt(detail))
    ok, detail = c.F.controlShift()
    f.check(f"{step}: show-original key keeps our font on option texts (record kept); combat gives their exact own",
            ok, txt(detail))
    label, ok, n, swapped = c.F.controlSearch()
    f.check(f"{step}: Questie window: search label in our font", bool(label), str(label))
    f.check(f"{step}: Questie window: a tab its search builds again has its texts in our font",
            bool(swapped) and n > 0 and ok == n, f"{ok}/{n}, content swapped {swapped}")


def snapshot(c):
    """Before "/uadd questie off": how many control texts are in our font."""
    return c.F.controlSnapshot()


def after_off(f, c, before, step):
    cyr, ok, n, bad = c.F.controlAfterOff()
    tail = f"; {txt(bad)}" if txt(bad) else ""
    f.check(f"{step}: options control texts still Ukrainian keep a Cyrillic font (no boxes)",
            before > 0 and cyr == n == before, f"{cyr}/{n} of {before}{tail}")
    f.check(f"{step}: options control texts set English get their exact own font back",
            before > 0 and ok == n == before, f"{ok}/{n} of {before}{tail}")


# Alone, with --prove: each mutant cuts one part of C.Back's hold code (UADD_Questie/ControlFont.lua), only in
# memory, and names the step that must fail. holdkeep: held, the record dropped and its font given back (the old
# way); forced: the give-back after off not inside U.FontsForced, so with the key held the label keeps ours.
MUTANTS = {
    "holdkeep": (" or (active and UADD.FontsKept(fs))", "", "first login: show-original key"),
    "forced": ("if active then pcall(UADD.FontBack, fs, was) else pcall(UADD.FontsForced, UADD.FontBack, fs, was) end",
               "pcall(UADD.FontBack, fs, was)", "off: options control texts set English"),
}


def run_checks():
    """Login, the options controls (held too), off, and the off steps with the key held."""
    import flow
    f = flow.Flow()
    c = f.start()
    first(f, c, "first login")
    before = snapshot(c)
    c.slash("questie off")
    after_off(f, c, before, "off")
    f.no_errors(c, "controls")
    return f.checks, f.facts


def _cut(old, new):
    import os
    import loader
    import session
    path = os.path.join(session.REPO, "UADD_Questie", "ControlFont.lua")
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    assert text.count(old) == 1, (old, text.count(old))
    cut = text.replace(old, new).encode("utf-8").decode("latin-1")   # as read_text: bytes as they are
    plain = loader.read_text
    return plain, lambda p: cut if p.replace("\\", "/").endswith("/UADD_Questie/ControlFont.lua") else plain(p)


def prove():
    import loader
    good = True
    for name, (old, new, step) in MUTANTS.items():
        plain, loader.read_text = _cut(old, new)
        try:
            cs, _ = run_checks()
        finally:
            loader.read_text = plain
        failed = [f"{x.name[:50]} [{str(x.detail)[:160]}]" for x in cs if x.name.startswith(step) and not x.ok]
        good = good and bool(failed)
        print(("proof ok  " if failed else "PROOF BAD ") + f"questie {name}: " + "; ".join(failed)[:300])
    return good


if __name__ == "__main__":       # alone: python3 tools/harness/flow_controls.py [--prove]
    import sys
    cs, _ = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    good = all(x.ok for x in cs) and ("--prove" not in sys.argv or prove())
    sys.exit(0 if good else 1)
