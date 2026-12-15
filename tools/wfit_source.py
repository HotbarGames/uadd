"""Reads WoW Fitness's texts for UADD_WoWFitness: a thin config over tools/lua_literals.py. WoW Fitness has no licence file: all rights reserved.

Nothing here names its English. Rows: every key of the addon's own Russian table (`ns.LOCALES.ruRU` in Locales.lua:
the full list of its English texts, with the Russian as the translator's hint), the shown code literals that go
through no L (wfit_rules.keep), and the lines the code glues from pieces (GLUED). Left out: other locales, FILES_OUT,
EXCLUDE (lines sent to other players, debug lines), wfit_rules.py's keep, and news (lesson 43, tools/news_texts.py).
`python3 tools/wfit_source.py all` prints every literal of its files and why it is left out (for a look, never into a
tracked file); with no argument it prints the rows. Line numbers: WoW Fitness 0.8.0 (the pin, 2026-12-15).
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import news_texts as N  # noqa: E402
import wfit_rules as R  # noqa: E402

FOLDER, TOC = "WoWFitness", "WoWFitness.toc"
FILES_OUT = ("Libs/", "libs/", "Locales/", "locales/")
# Locales.lua: only the keys of the Russian table are read (the English texts); the other locales' values, the
# Russian values (hints only) and the language names of the Language setting (they stay as written) are no rows.
LOCALE_FILE, HINT_TABLE = "Locales.lua", "ruRU"
LANG_LIST = re.compile(r"^ns\.LANGUAGE_OPTIONS\s*=")
# Line ranges (first, last) left out (WoW Fitness 0.8.0):
# Share.lua 1-122: the share lines it sends to party, raid, guild or a whisper (they stay English for the others).
# Share.lua 176-186: the send call. Core.lua 994-999: /wf map (map id and the client's zone name, for its author) and
# /wf debug's on/off line. Events.lua 204-208 and 433-441: the game's chat words it matches (a flight path line, the
# profession names), never drawn; 336-339: a debug line.
EXCLUDE = {"Share.lua": [(1, 122), (176, 186)], "Core.lua": [(994, 999)],
           "Events.lua": [(204, 208), (336, 339), (433, 441)]}
# Code literals lua_literals.py or wfit_rules.keep leave out, but the addon shows them: the play-time units
# (Core.lua 306-307, FormatDuration: "<h>h <mm>m", "<m>m").
SHOWN = {"Code.a4d6890e", "Code.0b875d9b"}
# Lines the code glues from pieces (lessons 6, 7, 31): a row each, its parts in order: a piece's key (Code.<hash>),
# "%s" where the code puts a number, a name or our word, or a plain joiner with no letters. The pieces stay rows of
# their own too (the runtime may meet them alone). Each slot's letter is in wfit_rules.SORTS.
S_, M_ = "Code.00597938", "Code.00597872"      # the unit letters FormatExercise glues: seconds, metres (with a space)
GLUED = {
    # Core.lua 286/288/290 FormatExercise: one part of the alert line (and of history, challenge and quick rows):
    # amount, unit letter, exercise name (ours, or a custom name kept as typed)
    "Code.668e82e8": ("%s", S_, "%s"),
    "Code.668b38a2": ("%s", M_, "%s"),
    "Code.0adc27b5": ("%s", " ", "%s"),                                  # repetitions: no unit
    # SummaryTab.lua 190: an exercise's total and its unit letter
    "Code.0b875f90": ("%s", "Code.0002b618"),
    "Code.0b875f8a": ("%s", "Code.0002b612"),
    # ChallengesTab.lua 53-55, StatsTab.lua 16-22: amount and unit
    "Code.666268b8": ("%s", "Code.7c709240"),
    "Code.7c73474a": ("%s", "Code.00596ed2"),
    "Code.32aef577": ("%s", "Code.0a824fff"),
    "Code.efc2042a": ("%s", " / ", "%s", "Code.0a7acceb"),               # ChallengesTab.lua 183
    "Code.074cfd09": ("Code.b5b962e0", "%s", "Code.176fff56"),           # Core.lua 469
    "Code.4dacf3cc": ("Code.b5b962e0", "%s", "Code.19da4359"),           # Core.lua 692
    "Code.ec8f5ef0": ("Code.8ba83f12", "%s", "Code.7002442b"),           # Core.lua 684: the preset's name
    "Code.77f41d25": ("%s", "Code.920839ad"),                            # HallOfFameTab.lua 81 (count of 1)
    "Code.7677c238": ("%s", "Code.d30f6fc0"),                            # HallOfFameTab.lua 81
    "Code.b00de7e5": ("%s", "Code.75221f6d"),                            # MinimapButton.lua 69 (count of 1)
    "Code.b1cae4f8": ("%s", "Code.19660d80"),                            # MinimapButton.lua 69
    "Code.305bf9e9": ("%s", "Code.7d073271"),                            # SettingsTab.lua 439: a custom name
    "Code.102c73e1": ("%s", "Code.77c79c69"),                            # ChallengesTab.lua 159 (count of 1)
    "Code.889c65b4": ("%s", "Code.e39c9f3c"),                            # ChallengesTab.lua 159
    "Code.f6605677": ("Code.10a3f1d6", "%s", ")"),                       # ChallengesTab.lua 212
    "Code.66624fc1": ("%s", "Code.7c707949"),                            # SettingsTab.lua 263
    "Code.66e78abb": ("Code.513248c3", "%s"),                            # MainFrame.lua 150: a play time
    "Code.199d901d": ("Code.6a838da5", "%s"),                            # QuickPanel.lua 163: a play time
    "Code.982efd38": ("Code.5010f800", "%s"),                            # QuickPanel.lua 149: the preset's name
    "Code.835a0ba9": ("%s", "Code.5598b731"),                            # SettingsTab.lua 175: an exercise name
    "Code.66612a7b": ("%s", "Code.7c6f5403"),                            # SettingsTab.lua 175: an exercise name
}


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if not f.startswith(FILES_OUT)]


def wanted(f, line):
    return not any(a <= line <= b for a, b in EXCLUDE.get(f, []))


def locale_literals(addon):
    """[(value, line, kind)] of Locales.lua: kind "key" (a key of the Russian table), "hint" (its Russian value),
    "other locale", "language name" or "" (code)."""
    path = Path(addon) / LOCALE_FILE
    if not path.is_file():
        return []
    lines = path.read_text(encoding="utf-8", errors="replace").split("\n")
    blocks, start, name = [], None, None
    for i, ln in enumerate(lines, 1):
        m = re.match(r"^ns\.LOCALES\.(\w+)\s*=\s*\{", ln) or (LANG_LIST.match(ln) and re.match(r"^ns\.(\w+)", ln))
        if m and start is None:
            start, name = i, m.group(1)
        elif start is not None and re.match(r"^\}", ln):
            blocks.append((start, i, name))
            start = None
    where = lambda line: next((n for a, b, n in blocks if a <= line <= b), None)  # noqa: E731
    out, last_key = [], False
    for en, line, left, _ in LL.literals(path):
        b = where(line)
        if b == HINT_TABLE:
            kind = "key" if left == "table key" else "hint" if last_key else "other locale"
        elif b == "LANGUAGE_OPTIONS":
            kind = "language name"
        else:
            kind = "other locale" if b else ""
        last_key = kind == "key"
        out.append((en, line, kind))
    return out


def hints(addon):
    """{English: Russian} of the addon's Russian table, keys in order."""
    out, key = {}, None
    for en, _, kind in locale_literals(addon):
        if kind == "key":
            key = en
            out.setdefault(en, "")
        elif kind == "hint" and key is not None:
            out[key], key = en, None
    return out


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    ru = hints(addon)
    found, why, seen, places, out_only, at = {}, {}, {}, {}, {}, {}

    def count(reason):
        why[reason] = why.get(reason, 0) + 1

    for f in files(addon):
        if f == LOCALE_FILE:
            for en, line, kind in locale_literals(addon):
                if kind != "key":
                    count(kind or "locale code")
            continue
        for en, line, left, ctx in LL.literals(addon / f):
            key = "Code." + H.djb2(en)
            seen.setdefault(key, en)
            at.setdefault(key, (f, line))
            if en in ru:                              # one of its L texts: a row by the Russian table
                (places if wanted(f, line) else out_only).setdefault(en, []).append((f, line))
                continue
            kept, reason = False, "line left out"
            if wanted(f, line):
                kept, reason = ((True, "") if key in SHOWN and key not in R.STAY else
                                (False, left.split(" ")[0]) if left else R.keep(key, en, ctx))
            if not kept:
                count(reason)
            elif key in found:
                found[key][3].append((f, line))
            else:
                found[key] = [key, en, R.batch_of(f), [(f, line)], R.note(key, f, ctx)]
    for en, hint in ru.items():
        key = "Code." + H.djb2(en)
        seen.setdefault(key, en)
        live = places.get(en, [])
        if not live and en in out_only:
            count("only in lines left out (sent, debug)")
            continue
        if key in R.STAY:
            count("stays English")
            continue
        note = R.note(key, live[0][0] if live else "(not named in its code: built at run time)", "")
        found.setdefault(key, [key, en, R.batch_of(live[0][0] if live else ""), live, note])
        found[key][4] = found[key][4] + "; ru: " + hint if hint else found[key][4]
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    for r in rows:                                    # a usage line: its /wf command of choices cut to /wf (R.usage)
        cut = R.usage(r[1])
        if cut is not None:
            r[0], r[1], r[4] = "Code." + H.djb2(cut), cut, r[4] + "; " + R.USAGE_NOTE
            why["usage: command cut to /wf"] = why.get("usage: command cut to /wf", 0) + 1
    rows += glued(seen, at, why)
    return R.split(sorted(rows, key=lambda r: r[2])), why


def glued(seen, at, why):
    """A row per GLUED recipe whose pieces are all read: their English in order, at the first piece's place."""
    out = []
    for key, parts in GLUED.items():
        pieces = [p for p in parts if p.startswith("Code.")]
        if any(p not in seen for p in pieces):
            why["glued: a piece gone"] = why.get("glued: a piece gone", 0) + 1
            continue
        en = "".join(seen[p] if p.startswith("Code.") else p for p in parts)
        if any("%" in seen[p] for p in pieces) or "Code." + H.djb2(en) != key:
            why["glued: a piece changed"] = why.get("glued: a piece changed", 0) + 1
            continue
        first = at.get(pieces[0]) if pieces else None
        out.append([key, en, 1, [first] if first else [],
                    R.note(key, first[0] if first else "code", "glued in code: one line")])
    return out


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "hash":
        for s in sys.argv[2:]:
            print(H.djb2(s), repr(s))
        sys.exit(0)
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] == "all":
        ru = hints(a)
        for f in files(a):
            if f == LOCALE_FILE:
                for en, line, kind in locale_literals(a):
                    print(f, line, H.djb2(en), "KEEP (L text)" if kind == "key" else kind or "locale code", repr(en)[:90])
                continue
            for en, line, left, ctx in LL.literals(a / f):
                key = "Code." + H.djb2(en)
                if en in ru:
                    print(f, line, H.djb2(en), "L text" + ("" if wanted(f, line) else ", line left out"), ctx, repr(en)[:90])
                    continue
                kept, reason = ((True, "") if key in SHOWN else (False, left) if left else R.keep(key, en, ctx))
                print(f, line, H.djb2(en), ("KEEP" if wanted(f, line) else "outside") if kept else reason, ctx, repr(en)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:60])
        print(len(rs), "rows", w)
