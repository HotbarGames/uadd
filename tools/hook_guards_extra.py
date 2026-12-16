"""The show-hook and ender-hook scans of tools/test_hook_guards.py (lesson 19: a hook under U.Safe stops after 5 errors).
Split out so that file stays under check_repo's line budget; the test imports every name here."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import luatok  # noqa: E402
import hook_scan  # noqa: E402
from hook_scan import args_at, chain_end, function_defs, safe_hits_in_text  # noqa: E402

SHOWS, SHOW_HIT = {"hooksecurefunc": "Show", "HookScript": "OnShow"}, "a show hook under U.Safe"
# Show hooks under U.Safe found at the widening (2026-12-01), lesson-19 gaps: fix with a Guard, take out; add none.
SHOW_OPEN = {"UADD_Mastercraft/Language.lua": "its window's OnShow (language button install) and a menu's Paint path",
             "UADD_WowheadQuickLink/Module.lua": "its config window's OnShow (Apply)"}

# Hooks that end the module under U.Safe found when the check widened (2026-12-16), lesson-19 gaps: fix with a Guard,
# take out; add none.
ENDER_OPEN = {}

ENDERS = {"End", "Other", "Off"}      # functions that take the module's work out (the language row's pick, ns.End)
ENDER_HIT = "a hook that ends the module under Safe: use a Guard (pcall, U.ReportError, U.Fault)"


def _show_hooks(toks):
    """[(line, (start, end) of the handler)] of each Show or OnShow hook: hook_scan's _text_hooks, for shows."""
    out = []
    for i, (kind, value, line) in enumerate(toks):
        if kind == luatok.NAME and value in SHOWS and i + 2 < len(toks) and toks[i + 1][1] in ("(", ","):
            args = args_at(toks, i + 2)
            at = [k for k, (a, b) in enumerate(args[:3]) if b - a == 1 and toks[a][:2] == (luatok.STR, SHOWS[value])]
            if at and at[0] + 1 < len(args):
                out.append((line, args[at[0] + 1]))
    return out


def show_hits_in_text(path, text):
    """[(path, line, what)]: a Show or OnShow hook under U.Safe, read as hook_scan reads a text hook (lesson 19 again,
    Leatrix Maps 2026-12-01: its pin tooltip's Show hook stayed dead after "/uadd lm on")."""
    was, hook_scan._text_hooks = hook_scan._text_hooks, _show_hooks
    try:
        return [(p, n, SHOW_HIT + w.split("U.Safe", 1)[1]) for p, n, w in safe_hits_in_text(path, text)]
    finally:
        hook_scan._text_hooks = was


def ender_hits_in_text(path, text):
    """[(path, line, what)]: HookScript(..., Safe(F)) or hooksecurefunc(..., Safe(F)) where F is an ender or calls one
    (lesson 19 again: after 5 errors U.Safe stops, and the hook that takes ours out never runs)."""
    toks = list(luatok.tokens(text))
    bodies = {d[0]: d for d in function_defs(toks).values() if d[0]}
    found = []
    for i, (kind, value, line) in enumerate(toks):
        if kind != luatok.NAME or value not in ("HookScript", "hooksecurefunc") or i + 2 >= len(toks) \
                or toks[i + 1][1] != "(":
            continue
        args = args_at(toks, i + 2)
        if not args:
            continue
        a, b = args[-1]
        fn, after = chain_end(toks, a)
        if fn != "Safe" or after >= len(toks) or toks[after][1] != "(":
            continue
        inner, _ = chain_end(toks, after + 1)
        d = bodies.get(inner)
        calls = d and any(toks[k][1] in ENDERS and toks[k + 1][1] == "(" for k in range(d[2], d[3] - 1))
        if inner in ENDERS or calls:
            found.append((path, line, ENDER_HIT))
    return found
