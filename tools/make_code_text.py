"""The shared driver of the modules keyed by hashes of their addon's string literals ("Code.<hash>"):
LootTriage (tools/make_lt_text.py) and DeleteCheapestItem Reloaded (tools/make_dci_text.py).

A spec module gives NAME, TOOL, LOCAL, DATA, FILES, BATCHES, HELP, DATA_HEAD, check and sorts (see
tools/key_text.py), and its own source(addon) -> (rows, why), addon_dir(arg) and version(addon).

Draft files (the text agents' format): blocks of an "EN: " line and a "UA: " line, "#" lines are comments. EN is
the literal as written in its Lua source (\\n, \\" escapes). A draft fills only an empty UA, and only where its EN
is the row's English exactly. An empty UA means the row stays English.
`check FILE [--skip-unsorted]` runs the build's check on a draft or review file (a translator's own output): one
line `key | problems` per refused row, then `N rows, M refused, K EN lines not found`; exit 1 if M or K is above 0.
--skip-unsorted leaves out "slot N is not sorted" (sorting slots is the lead's step).
`review --only 28-31` (or 28,30) reads only those draft files: a row cleared on purpose after an earlier merge
(its UA emptied) is not refilled from an older draft that still holds it.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402

DRAFT = re.compile(r"^draft_\d\d\.txt$")
HEADER = re.compile(r"^#\d+ \S.*?\[(%s)\]" % K.KEY)


def draft_key(en):
    """The row key a draft EN names (its text as Lua reads it)."""
    return "Code." + H.djb2(en)


def parse_only(text):
    """The draft numbers of an --only value: "28-31", "28,30" or "28". ValueError on anything else."""
    out = set()
    for part in text.split(","):
        a, _, b = part.strip().partition("-")
        lo, hi = int(a), int(b or a)
        if lo > hi:
            raise ValueError(text)
        out.update(range(lo, hi + 1))
    return out


def read_drafts(folder, only=None, keyed=False):
    """[(EN as written, UA)] of every draft file (or only those numbered in `only`), in file order. Missing folder
    or files: []. keyed: [(EN, UA, KEY or None)], KEY from a "#N kind [KEY]" line just before the row."""
    out = []
    for p in sorted(Path(folder).glob("draft_*.txt")) if Path(folder).is_dir() else []:
        if not DRAFT.match(p.name) or (only is not None and int(p.name[6:8]) not in only):
            continue
        en, hint = None, None
        for raw in p.read_text(encoding="utf-8-sig").replace("\r\n", "\n").split("\n"):
            if raw.startswith("#"):
                m = HEADER.match(raw)
                hint = m.group(1) if m else None
                continue
            if raw.startswith("EN:"):
                en = raw[3:][1:] if raw[3:4] == " " else raw[3:]
            elif raw.startswith("UA:") and en is not None:
                ua = raw[3:][1:] if raw[3:4] == " " else raw[3:]
                out.append((en, K.unesc(ua), hint) if keyed else (en, K.unesc(ua)))
                en, hint = None, None
    return out


def by_stripped(pairs):
    """{English without edge spaces: [(key, English)]} of (key, English) pairs."""
    out = {}
    for key, en in pairs:
        out.setdefault(en.strip(K.WS), []).append((key, en))
    return out


def find_row(exact, stripped, cands, hint=None):
    """(key, the key's English, why) of the row a draft EN names. `exact`: {English: key}; `stripped`: by_stripped.
    The exact English wins. An editor strips the spaces at a line's ends, so a stripped EN may name the one row
    whose English differs only by those spaces; two such rows, or a [KEY] hint that names another English: no
    row (key None) and why."""
    if hint:
        real = next((e for k, e in stripped.get(cands[0].strip(K.WS), []) if k == hint), None)
        if real is None:
            return None, None, f"the [KEY] {hint} and the EN disagree"
        return hint, real, ""
    for cand in cands:
        if cand in exact:
            return exact[cand], cand, ""
    for cand in cands:
        group = stripped.get(cand.strip(K.WS), [])
        if len(group) == 1:
            return group[0][0], group[0][1], ""
        if group:
            return None, None, "the EN fits several rows that differ by edge spaces: give the [KEY]"
    return None, None, "not found"


def draft_fills(rows, folder, only=None):
    """({key: UA} for the rows, [EN of drafts that name no row]). The EN is read with its escapes; the raw text
    is tried too, for a draft that wrote a backslash as it is. A draft with an empty UA names a row too.
    Edge spaces lost in an editor come back from the row's English (find_row, K.restore_edges)."""
    pairs = [(r[0], r[1]) for r in rows]
    exact, stripped = {en: k for k, en in pairs if k == draft_key(en)}, by_stripped(pairs)
    fills, unmatched = {}, []
    for en, ua, hint in read_drafts(folder, only, keyed=True):
        key, real, _ = find_row(exact, stripped, (K.unesc(en), en), hint)
        if key is None:
            unmatched.append(en)
        elif ua.strip():
            fills.setdefault(key, K.restore_edges(real, ua))
    return fills, unmatched


def fill_review(folder, fills):
    """Write each fill into an empty "UA: " line of the review files. Returns how many were filled."""
    n = 0
    for p in K.review_files(folder):
        lines, key, changed = p.read_text(encoding="utf-8").split("\n"), None, False
        for i, line in enumerate(lines):
            m = HEADER.match(line)
            if m:
                key = m.group(1)
            elif line == "UA: " and key in fills:
                lines[i], changed, key = "UA: " + K.esc(fills[key]), True, None
                n += 1
        if changed:
            p.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    return n


def review(spec, rows, folder=None, drafts=None, only=None):
    """Review files for `rows` in `folder`, then fill empty UAs from the drafts (only those numbered in `only`,
    when given). (sizes, gone, filled, unmatched)."""
    folder = Path(folder or spec.LOCAL)
    sizes, gone = K.review(spec, rows, folder)
    fills, unmatched = draft_fills(rows, drafts or folder, only)
    return sizes, gone, fill_review(folder, fills), unmatched


def check_file(spec, rows, path, skip_unsorted=False, out=print):
    """Check a draft/review-format file (EN line, UA line) the way build would. A row's key is found by its exact
    English. Prints "key | problems" per refused row. Returns (rows with a UA, refused, EN lines not found)."""
    key_of = {}
    for r in rows:
        key_of.setdefault(r[1], r[0])
    stripped = by_stripped([(r[0], r[1]) for r in rows])
    en, hint, n, bad, lost = None, None, 0, 0, 0
    for raw in Path(path).read_text(encoding="utf-8-sig").replace("\r\n", "\n").split("\n"):
        if raw.startswith("#"):
            m = HEADER.match(raw)
            hint = m.group(1) if m else None
        elif raw.startswith("EN:"):
            en = raw[3:][1:] if raw[3:4] == " " else raw[3:]
        elif raw.startswith("UA:") and en is not None:
            ua = K.unesc(raw[3:][1:] if raw[3:4] == " " else raw[3:])
            cands = [K.unesc(en), en]
            key, en_row, why = find_row(key_of, stripped, cands, hint)
            en, hint = None, None
            if key is None:
                lost += 1
                out(("EN line not found among the rows: " if why == "not found" else why + ": ") + cands[0][:60])
                continue
            if not ua.strip():
                continue
            n += 1
            ua = K.restore_edges(en_row, ua)
            probs = list(spec.check(key, en_row, ua))
            if skip_unsorted:
                probs = [p for p in probs if "not sorted" not in p]
            if probs:
                bad += 1
                out(f"{key} | " + "; ".join(probs))
    out(f"{n} rows, {bad} refused, {lost} EN lines not found")
    return n, bad, lost


def main(spec, argv, doc):
    argv, only = list(argv), None
    skip = "--skip-unsorted" in argv
    if skip:
        argv.remove("--skip-unsorted")
    if argv[1:2] == ["check"]:
        if len(argv) < 3:
            print("check takes a file: check FILE [--skip-unsorted]")
            return 2
        rows, _ = spec.source(spec.addon_dir(None))
        if not rows:
            print(f"{spec.NAME} not found (set UADD_ADDONS_DIR)")
            return 1
        _, bad, lost = check_file(spec, rows, argv[2], skip)
        return 1 if bad or lost else 0
    if skip:
        print("--skip-unsorted works with check")
        return 2
    if "--only" in argv:
        import inspect
        i = argv.index("--only")
        try:
            only = parse_only(argv[i + 1])
        except (IndexError, ValueError):
            print("--only takes draft numbers: 28-31, 28,30 or 28")
            return 2
        if argv[1:2] != ["review"] or "only" not in inspect.signature(spec.review).parameters:
            print(f"--only works with review, for a module whose review takes it ({spec.TOOL})")
            return 2
        del argv[i:i + 2]
    if len(argv) < 2 or argv[1] not in ("review", "build", "stats"):
        print(doc)
        print("Also: check FILE [--skip-unsorted]  (refused rows of a draft/review file, with why)")
        return 2
    addon = spec.addon_dir(argv[2] if len(argv) > 2 else None)
    rows, why = spec.source(addon)
    if not rows:
        print(f"{spec.NAME} not found in {addon} (pass its folder or set UADD_ADDONS_DIR)")
        return 1
    if argv[1] == "review":
        # the spec's own: it may fill more (join rows)
        sizes, gone, filled, unmatched = spec.review(rows, only=only) if only else spec.review(rows)
        print(f"{len(rows)} keys in {len(sizes)} batches " + " ".join(f"{b:02d}:{n}" for b, n in sorted(sizes.items()))
              + f"; gone with UA: {gone}; filled from drafts: {filled} -> {spec.LOCAL}")
        print("left out: " + ", ".join(f"{k} {v}" for k, v in sorted(why.items())))
        if unmatched:
            print(f"draft lines that match no row ({len(unmatched)}): " + " | ".join(unmatched[:20]))
        return 0
    if argv[1] == "stats":
        K.print_stats(spec, rows)
        return 0
    from glossary import Glossary
    entries, res = K.build(spec, rows, Glossary())
    K.write_data(spec, entries, spec.version(addon))
    for key, problems in res["bad"]:
        print(f"refused [{key}]: " + "; ".join(problems))
    print(f"built {res['done']} keys; untranslated {res['left']}; refused {len(res['bad'])} -> {spec.DATA} "
          f"(text01.lua ... text{spec.FILES:02d}.lua)")
    return 1 if res["bad"] else 0
