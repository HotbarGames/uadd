"""Reads the pinned TellMeWhen for tools/make_tmw_text.py: its English (the AceLocale table of
Localization/TellMeWhen-enUS.lua, one row per locale key), where its code names each key, which keys
Localization/StaticFormats.lua rewrites at load (and with what, as slot letters), and the Russian hint of
Localization/TellMeWhen-ruRU.lua (a meaning hint for the git-ignored review files only: never copied, never
written into a tracked file). TellMeWhen is GPL-3.0. Which keys are kept and how: tools/tmw_rules.py.

  python3 tools/tmw_source.py            print the rows (batch, row key, note, English start)
  python3 tools/tmw_source.py why        print the keys left out and why
  python3 tools/tmw_source.py static     print the slot letters StaticFormats gives each key (for tmw_rules STATIC)
  python3 tools/tmw_source.py slots      the keys with a %s slot nobody sorted yet, with the code that formats them
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import lua_literals as LL  # noqa: E402
import luatok  # noqa: E402
import tmw_rules as R  # noqa: E402

FOLDER, TOC = "TellMeWhen", "TellMeWhen.toc"
LOC = Path("Localization")
LOCALE, RU, STATIC = LOC / "TellMeWhen-enUS.lua", LOC / "TellMeWhen-ruRU.lua", LOC / "StaticFormats.lua"
SKIP_DIRS = ("Libs", "libs", "Localization")
SKIP_FILES = ("CHANGELOG.lua",)          # the changelog stays English (lesson 43)
S, N, Y = luatok.STR, luatok.NAME, luatok.SYM
USE = re.compile(r"""\bL\[\s*(?:"([^"\n]+)"|'([^'\n]+)')\s*(\]|\.\.)""")
STATIC_STMT = re.compile(r'^L\["([^"]+)"\]\s*=\s*(.*)$')


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def read_locale(path):
    """[(key, English, line)] of every `L["key"] = "..."` (or a long string) of an AceLocale file, in file order.
    A value that is not one plain string (a call, a concatenation) is no row. A key given twice: the last wins."""
    t, out = list(luatok.tokens(luatok.read(path))), {}
    for i in range(len(t) - 5):
        if t[i][:2] == (N, "L") and t[i + 1][:2] == (Y, "[") and t[i + 2][0] == S \
                and t[i + 3][:2] == (Y, "]") and t[i + 4][:2] == (Y, "=") and t[i + 5][0] == S:
            nxt = t[i + 6] if i + 6 < len(t) else None
            if nxt and nxt[:2] in ((Y, "."), (Y, ":")):      # "a" .. L["b"]  or  "a":format(..)
                continue
            out[t[i + 2][1]] = (t[i + 5][1], t[i][2])
    return [(k, en, line) for k, (en, line) in out.items()]


def _code_files(addon):
    for p in sorted(Path(addon).rglob("*")):
        if p.suffix.lower() in (".lua", ".xml") and p.name not in SKIP_FILES \
                and not any(x in SKIP_DIRS for x in p.relative_to(addon).parts[:-1]):
            yield p


def code_uses(addon):
    """({locale key: [(file, line)]}, {key prefix: [(file, line)]}): every `L["key"]` of the code (plain text scan;
    a comment may add a hit, a hint only) and every `L["PREFIX_" .. x]` (a dynamic key, by its prefix)."""
    uses, dyn = {}, {}
    for p in _code_files(addon):
        rel = p.relative_to(addon).as_posix()
        for n, line in enumerate(p.read_text(encoding="utf-8-sig", errors="replace").splitlines(), 1):
            if "L[" not in line:
                continue
            for m in USE.finditer(line):
                key = m.group(1) or m.group(2)
                (dyn if m.group(3) == ".." else uses).setdefault(key, []).append((rel, n))
    return uses, dyn


def _args(text):
    """Top-level comma split of a call's argument text."""
    out, depth, cur, quote = [], 0, "", ""
    for c in text:
        if quote:
            cur += c
            quote = "" if c == quote else quote
        elif c in "\"'":
            quote, cur = c, cur + c
        elif c in "([{":
            depth, cur = depth + 1, cur + c
        elif c in ")]}":
            depth, cur = depth - 1, cur + c
        elif c == "," and depth == 0:
            out.append(cur.strip())
            cur = ""
        else:
            cur += c
    if cur.strip():
        out.append(cur.strip())
    return out


def arg_letter(arg):
    """The slot letter of one StaticFormats :format argument: n a spell name or a game text (a global, a name
    made by the game), f the player's name, t one of TellMeWhen's own texts (our word), v a number, f a literal
    "%s" the code formats later."""
    if arg == "pname":
        return "f"
    if arg.startswith('L["'):
        return "t"
    if re.fullmatch(r"\d+", arg):
        return "v"
    if arg == '"%s"':
        return "f"
    return "n"          # Spell(..), GetSpellInfo(..), a game global, a name made from one


def static_formats(addon):
    """{key: (letters, how)}: the keys StaticFormats.lua rewrites. letters: one per :format argument ("" when none),
    how: 'format' (the key's own template is formatted), 'other:KEY' (another key's template), 'concat' (another
    key's text is appended), 'value' (the value is built by code: not a template)."""
    p = Path(addon) / STATIC
    out = {}
    if not p.is_file():
        return out
    for raw in p.read_text(encoding="utf-8-sig", errors="replace").splitlines():
        m = STATIC_STMT.match(re.sub(r"\s--.*$", "", raw).strip())
        if not m:
            continue
        key, rhs = m.group(1), m.group(2)
        f = re.match(r'L\["([^"]+)"\]\s*:format\((.*)\)\s*$', rhs)
        if f:
            how = "format" if f.group(1) == key else "other:" + f.group(1)
            out[key] = ("".join(arg_letter(a) for a in _args(f.group(2))), how)
        elif re.match(r'L\["[^"]+"\]\s*\.\.', rhs):
            out[key] = ("", "concat")
        else:
            out[key] = ("", "value")
    return out


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order, key "L.<hash of locale key>",
    the note starts with the locale key; why: {reason: count} of the keys left out."""
    addon = Path(addon)
    loc = addon / LOCALE
    if not loc.is_file():
        return [], {}
    uses, dyn = code_uses(addon)
    static = static_formats(addon)
    dyn_keys = sorted(dyn.items(), key=lambda kv: -len(kv[0]))
    rows, why = [], {}
    for lk, en, line in read_locale(loc):
        kept, reason = R.keep(lk, en)
        if kept and static.get(lk, ("", ""))[1] == "value":
            kept, reason = False, "built from game names by StaticFormats"
        if not kept:
            why[reason] = why.get(reason, 0) + 1
            continue
        live = uses.get(lk) or next((v for k, v in dyn_keys if lk.startswith(k)), None) or [(LOCALE.as_posix(), line)]
        # a carriage return (\r\n in the locale) would split a review line: the row's English drops it; \n stays
        rows.append(("L." + H.djb2(lk), en.replace("\r", ""), R.batch_of(lk), live, R.note(lk, static.get(lk))))
    return R.split(rows), why


def locale_key(note):
    """The locale key a row's note starts with."""
    return note.split(";")[0]


def ru_hints(addon):
    """{locale key: Russian text}: a meaning hint for the review files (local only)."""
    p = Path(addon) / RU
    return {k: en for k, en, _ in read_locale(p)} if p.is_file() else {}


def _show(addon, what):
    if what == "why":
        print(source(addon)[1])
    elif what == "static":
        for k, (letters, how) in static_formats(addon).items():
            print(f'    "{k}": "{letters}",  # {how}')
    elif what == "slots":
        rows, _ = source(addon)
        uses = {}
        for p in _code_files(addon):
            for n, line in enumerate(p.read_text(encoding="utf-8-sig", errors="replace").splitlines(), 1):
                for m in USE.finditer(line):
                    uses.setdefault(m.group(1) or m.group(2), []).append(f"{p.name}:{n}: {line.strip()[:110]}")
        todo = 0
        for key, en, _, _, note in rows:
            lk = locale_key(note)
            if None in R.sorts(key, en):
                todo += 1
                print(f"{lk} slots {K.slots(en)}")
                for u in uses.get(lk, [])[:2]:
                    print("    " + u)
        print(f"{todo} keys with unsorted slots")
    else:
        for r in source(addon)[0]:
            print(r[2], r[0], r[4][:50], repr(r[1])[:60], r[3][:1])


if __name__ == "__main__":
    _show(addon_dir(None), sys.argv[1] if len(sys.argv) > 1 else "")
