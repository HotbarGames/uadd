"""UADD_FitCraft: whole real lines the addon builds, checked on flow_fcr.py's game (2026-12-16, the owner's check).

tip_gate: every real tooltip template whose slots are values and our texts, filled, is ours and passes the tooltip gate.
combo_titles: a reminder title of several parts is ours, or English whole.
mutants(check, game): each fix cut out of Words.lua in memory; its check must fail (run with --prove).
Real texts are read from the installed addon at run time, never written here (FitCraft has no licence file).
"""
import gc
import re

from loader import lua_str, txt

TIP_CALL = ("GameTooltip", "extraTip", "AddLine", "AddDoubleLine")


def tip_gate(check, M):
    """Every real template a tooltip shows whose slots are only values and our texts (`v`, `t`), filled as the addon
    fills it (a number; a real workout type of ours), must come out ours and pass the tooltip gate (Words.Maybe): a line
    the gate keeps out stays English in the game ("Current: <type>", "Active (<type>)", "... on <type>; ...", and
    "day <n> of 7", where one number is the slot and the other is written in the template)."""
    name = "real tooltip templates with ours pass the tooltip gate"
    try:
        import fcr_source as S
        addon = S.addon_dir()
        rows, why = S.source(addon)
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: addon not readable ({type(e).__name__})")
    word = next((r[1] for r in rows if r[0] == "Code.e0b24476"), None)    # a workout type of ours (FitCraft.lua label=)
    if not word:
        return check(name, None, "SKIP: no workout type in the addon")
    lines = {}
    n, bad = 0, []
    for key, en, _b, places, _note in rows:
        if "%s" not in en and "%d" not in en:
            continue
        tip = False
        for f, line in places:
            if f not in lines:
                lines[f] = (addon / f).read_text(encoding="utf-8", errors="replace").split("\n")
            if 0 < line <= len(lines[f]) and any(w in lines[f][line - 1] for w in TIP_CALL):
                tip = True
        sorts = M.sorts(lua_str(en))
        if not tip or not sorts or set(sorts) - set("tv"):
            continue
        it = iter(sorts)
        filled = re.sub(r"%[sd]", lambda m: "12" if next(it, "v") == "v" else word, en)
        ok, ours = M.gate(lua_str(filled))
        n += 1
        if not ok or ours is None:
            bad.append(f"{key} {'gate' if ok else 'kept out'} {'ours' if ours is not None else 'English'}")
    if not n:
        return check(name, None, f"SKIP: no real tooltip template ({why})")
    check(name, not bad, f"{n} lines; wrong: {bad}")


def combo_titles(check, M):
    """The reminder's title when several triggers share one popup (the owner's shot: "<quest> + <water and eye break>"
    English): the addon joins its parts' names (PartName: the quest's word, COMBO_NAMES, a stacked one with " x<n>") by
    its own joiner. Parts and joiner are read from the installed Prompts.lua. All parts ours: the whole title Ukrainian,
    no Latin letter but the stack's "x"; one part not ours: the exact English."""
    name = "a reminder title of several parts is ours, or English whole"
    try:
        import fcr_source as S
        src = (S.addon_dir() / "Prompts.lua").read_text(encoding="utf-8", errors="replace")
        block = src[src.index("COMBO_NAMES = {"):src.index("function PartName")]
        combo = re.findall(r'\w+ = "([^"]+)"', block)
        quest = re.search(r'\) or "([^"]+)"', src[src.index("function PartName"):]).group(1)
        join = re.search(r'table\.concat\(names, "([^"]+)"\)', src).group(1)
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: Prompts.lua not readable ({type(e).__name__}: {e})")
    ours = [p for p in [quest] + combo if txt(M.title(lua_str(p))) != p]
    if len(ours) < 3:
        return check(name, False, f"only {len(ours)} parts ours alone")
    whole = [join.join(ours[i:i + 2]) for i in range(0, len(ours) - 1)] + [join.join(ours[:3]),
                                                                         f"{ours[1]} x2{join}{ours[0]}"]
    bad = []
    for t in whole:
        got = txt(M.title(lua_str(t)))
        if got == t or re.search(r"[A-Za-z]", re.sub(r" x\d+", "", re.sub(r"\|c\w{8}|\|r", "", got))):
            bad.append(f"{t} -> {got}")
    half = join.join([ours[0], "Wobbly Gizmo"])
    if txt(M.title(lua_str(half))) != half:
        bad.append(f"half line: {half} -> {txt(M.title(lua_str(half)))}")
    M.real(None)
    check(name, not bad, f"{len(whole)} titles; wrong: {bad[:3]}")


CUTS = {        # name: (the check that must fail, (file, old text, new text))
    "gate": (tip_gate, ("Words.lua", "return #s <= MAXPROBE and OneSlot(s)", "return false")),   # gate's one-slot shapes
    "word": (tip_gate, ("Words.lua", "P.Shapes(s) or Word(s) or OneNum(s)", "P.Shapes(s) or OneNum(s)")),  # mid-line word
    "onenum": (tip_gate, ("Words.lua", "P.Shapes(s) or Word(s) or OneNum(s)", "P.Shapes(s) or Word(s)")),  # one number
    "parts": (combo_titles, ("Words.lua", "local uk = Whole(s) or Parts(s)", "local uk = Whole(s)")),   # a title's parts
}


def checks(check, M):
    tip_gate(check, M)
    combo_titles(check, M)


def mutants(check, game):
    for name, (fn, cut) in CUTS.items():
        got = []
        c, M, box = game(None, cut)
        fn(lambda _n, ok, detail="": got.append((ok, detail)), M)
        was = bool(box.wasCut)
        del c
        gc.collect()
        check(f"mutant {name}: {cut[0]} fix cut, the {fn.__name__} check fails",
              was and bool(got) and got[0][0] is False, f"cut={was}; {got[:1]}")
