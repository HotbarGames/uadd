"""The shared driver of the modules keyed by hashes of their addon's string literals ("Code.<hash>"):
LootTriage (tools/make_lt_text.py) and DeleteCheapestItem Reloaded (tools/make_dci_text.py).

A spec module gives NAME, TOOL, LOCAL, DATA, FILES, BATCHES, HELP, DATA_HEAD, check and sorts (see
tools/key_text.py), and its own source(addon) -> (rows, why), addon_dir(arg) and version(addon).

Draft files (the text agents' format): blocks of an "EN: " line and a "UA: " line, "#" lines are comments. EN is
the literal as written in its Lua source (\\n, \\" escapes). A draft fills only an empty UA, and only where its EN
is the row's English exactly. An empty UA means the row stays English.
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


def read_drafts(folder, only=None):
    """[(EN as written, UA)] of every draft file (or only those numbered in `only`), in file order. Missing folder
    or files: []."""
    out = []
    for p in sorted(Path(folder).glob("draft_*.txt")) if Path(folder).is_dir() else []:
        if not DRAFT.match(p.name) or (only is not None and int(p.name[6:8]) not in only):
            continue
        en = None
        for raw in p.read_text(encoding="utf-8-sig").replace("\r\n", "\n").split("\n"):
            if raw.startswith("#"):
                continue
            if raw.startswith("EN:"):
                en = raw[3:][1:] if raw[3:4] == " " else raw[3:]
            elif raw.startswith("UA:") and en is not None:
                ua = raw[3:][1:] if raw[3:4] == " " else raw[3:]
                out.append((en, K.unesc(ua)))
                en = None
    return out


def draft_fills(rows, folder, only=None):
    """({key: UA} for the rows, [EN of drafts that name no row]). The EN is read with its escapes; the raw text
    is tried too, for a draft that wrote a backslash as it is. A draft with an empty UA names a row too."""
    want, fills, unmatched = {r[0]: r[1] for r in rows}, {}, []
    for en, ua in read_drafts(folder, only):
        for cand in (K.unesc(en), en):
            key = draft_key(cand)
            if key in want and want[key] == cand:
                if ua.strip():
                    fills.setdefault(key, ua)
                break
        else:
            unmatched.append(en)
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


def main(spec, argv, doc):
    argv, only = list(argv), None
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
