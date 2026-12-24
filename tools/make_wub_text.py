"""Makes UADD_Wuber's Ukrainian from review files. Wuber is GPL-3.0-only: its English keys stand in our data.

  python3 tools/make_wub_text.py review [DIR]   write local/wub/review_NN.txt (keeps every UA by key; fills an empty
                                                UA from the draft files; --only 03 reads only those drafts)
  python3 tools/make_wub_text.py build  [DIR]   write UADD_Wuber/data/text01..NN.lua
  python3 tools/make_wub_text.py stats  [DIR]   count done / left / refused per batch
  python3 tools/make_wub_text.py check FILE     the refused rows of a draft or review file, with why

A draft is local/wub/draft_NN.txt: an "EN:" line exactly as in the review file, then its "UA:" line.
The data: T["full key"] = "Ukrainian", for the table of Wuber's own locale (W.L's keys, "plural few: ..." and
"context: text" ones too). Rules: tools/wub_rules.py; the checks of a text: tools/wub_check.py; source:
tools/wub_source.py (`left` prints every key left out); machinery: tools/key_text.py, tools/make_code_text.py.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_code_text as C  # noqa: E402
import wub_rules as R  # noqa: E402
from wub_check import AGAIN, AGAIN_TRY, check, fix, together  # noqa: E402,F401
from wub_source import addon_dir, source, version  # noqa: E402,F401

NAME = "Wuber"
TOOL = "tools/make_wub_text.py"
LOCAL = ROOT / "local" / "wub"
DATA = ROOT / "UADD_Wuber" / "data"
FILES = 32 # the TOC lists all of them; the last ones are room for an update
BATCHES = R.BATCHES
HELP = """\
# Slots: v a value (a number, a time, money), f a player's own name (kept as it is), n a game name, t another text of
#   ours, ? not known. "1=f:name" is slot 1, its kind, and the code that fills it.
# Another word order is fine, but then number EVERY slot: "%2$s ... %1$d" (1 is the English text's first slot).
# Plurals: three rows, one after another: 1/21/31, then 2/3/4/22 ("plural few: "), then 0/5/11/25. All three or none.
#   The first is also used for 21 and 31: keep its number slot, never write "один" or "одна".
# A key "plural few: text" or "meaning: text": write only the Ukrainian of the text after the ": ".
# "box N": at most N letters without the slots, the text stands in a small box.
# "·", "—", "–", "…" and "›" only where the English has them. Commands (/wuber ...) and {places} stay as they are.
"""
WRONG = (  # what key_text's shared head says and Wuber does otherwise
    ("as they are in the EN and IN THE SAME ORDER (Lua's string.format has no %2$s):", "as they are in the EN:"),
    ("# Never commit this file: it holds Wuber's English (local/ is git-ignored).\n", ""),
    (" Never the middle dot (the Cyrillic font has none).", ""),
)
DATA_HEAD = [
    "-- Made by tools/make_wub_text.py build from Wuber {ver} (GPL-3.0-only). Do not edit: change the review files",
    "-- (local/wub/review_NN.txt) and build again. T: Wuber's own locale key = our Ukrainian.",
    "local _, ns = ...",
    "local T = ns.T or {}; ns.T = T",
]
sorts = R.sorts
SPEC = sys.modules[__name__]
DRAFT, HEADER = C.DRAFT, C.HEADER
draft_key, read_drafts, draft_fills, fill_review = C.draft_key, C.read_drafts, C.draft_fills, C.fill_review


def check_file(rows, path, skip=False, out=print):
    """make_code_text's check of a file, then the texts of the file together. (rows, refused, not found)."""
    n, bad, lost = C.check_file(SPEC, rows, path, skip, out)
    en_of, ua_of = {r[0]: r[1] for r in rows}, {}
    stripped, exact = C.by_stripped([(r[0], r[1]) for r in rows]), {r[1]: r[0] for r in rows}
    en, hint = None, None
    for raw in Path(path).read_text(encoding="utf-8-sig").replace("\r\n", "\n").split("\n"):
        if raw.startswith("#"):
            hint = (HEADER.match(raw) or [None, None])[1]
        elif raw.startswith("EN:"):
            en = raw[3:].removeprefix(" ")
        elif raw.startswith("UA:") and en is not None:
            key, _, _ = C.find_row(exact, stripped, [K.unesc(en), en], hint)
            ua, en, hint = K.unesc(raw[3:].removeprefix(" ")), None, None
            if key and ua.strip() and not check(key, en_of[key], ua):
                ua_of[key] = fix(en_of[key], ua)
    more = together(en_of, ua_of)
    for key, problems in more:
        out(f"{key} | " + "; ".join(problems) + f" ({en_of[key]!r})")
    if more:
        out(f"{len(more)} more refused, together with the other rows of this file")
    return n, bad + len(more), lost


# ── Review, build ────────────────────────────────────────────────────────────────────────────

def review(rows, folder=None, drafts=None, only=None):
    """Review files for `rows` in `folder`, then fill empty UAs from the drafts. (sizes, gone, filled, unmatched)."""
    folder = Path(folder or LOCAL)
    done = C.review(SPEC, rows, folder, drafts, only)
    for p in K.review_files(folder):
        if int(p.name[7:9]) > len(BATCHES):                    # its rows moved to the other files
            p.unlink()
            continue
        text = p.read_text(encoding="utf-8")
        for old, new in WRONG:
            text = text.replace(old, new, 1)
        p.write_text(text, encoding="utf-8", newline="\n")
    return done


def pieces(text):
    """A Lua string, cut into `"..." ..` pieces on several lines when it is long."""
    if len(H.lua_str(text)) <= K.CHUNK:
        return H.lua_str(text)
    return " ..\n\t".join(H.lua_str(text[i:i + K.CHUNK]) for i in range(0, len(text), K.CHUNK))


def lua_entry(en, ua):
    left, right = f"T[{pieces(en)}] =", pieces(ua)
    return left + (" " if len(left.rsplit("\n", 1)[-1]) + len(right.split("\n", 1)[0]) < K.MAX_LINE else "\n\t") + right


def build(rows, folder=None):
    """(Lua entries, result). result: done, left, bad [(key, [problem])]. A plural goes in whole or not at all."""
    from glossary import Glossary
    words, had, good, bad, left = Glossary(), K.read_all(folder or LOCAL), {}, [], 0
    en_of = {r[0]: r[1] for r in rows}
    for key, en in en_of.items():
        old, ua = had.get(key, ("", ""))
        if not ua.strip():
            left += 1
            continue
        ua, problems = K.expand(fix(en, ua), words)
        if old.strip(K.WS) != en.strip(K.WS):
            problems.append("the review row's English differs from the key")
        problems += check(key, en, ua)
        if problems:
            bad.append((key, problems))
        else:
            good[key] = ua
    for key, problems in together(en_of, good):
        bad.append((key, problems))
        good.pop(key)
    return [lua_entry(en_of[k], good[k]) for k in en_of if k in good], {"done": len(good), "left": left, "bad": bad}


def main(argv):
    if argv[1:2] == ["check"] and len(argv) > 2:
        rows, _ = source(addon_dir())
        if not rows:
            print("Wuber not found (set UADD_ADDONS_DIR)")
            return 1
        _, bad, lost = check_file(rows, argv[2], "--skip-unsorted" in argv)   # an unsorted slot is allowed here
        return 1 if bad or lost else 0
    if argv[1:2] != ["build"]:
        return C.main(SPEC, argv, __doc__)
    addon = addon_dir(argv[2] if len(argv) > 2 else None)
    rows, _ = source(addon)
    if not rows:
        print(f"Wuber not found in {addon} (pass its folder or set UADD_ADDONS_DIR)")
        return 1
    entries, res = build(rows)
    K.write_data(SPEC, entries, version(addon))
    en_of = {r[0]: r[1] for r in rows}
    for key, problems in res["bad"]:
        print(f"refused [{key}] {en_of[key][:60]!r}: " + "; ".join(problems))
    print(f"built {res['done']} keys; untranslated {res['left']}; refused {len(res['bad'])} -> {DATA} "
          f"(text01.lua ... text{FILES:02d}.lua)")
    return 1 if res["bad"] else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
