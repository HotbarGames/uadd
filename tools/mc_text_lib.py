"""Mastercraft's texts for UADD_Mastercraft: the source, the review batches and the checks.

Mastercraft is all rights reserved: its English is read from the installed addon (the keys of
Locales/ru.lua and Locales/ru_data.lua, the union of all its locales) and goes only into the
git-ignored local/mastercraft/NN.txt batches. tools/make_mc_text.py is the command line.
Keys are stored the way Mastercraft's Locale.lua stores them (Strip: no spaces around, no colour code
around the whole text); a multi-line key with a slot is one text per line there, so it is here too.
The parts every hash-keyed module shares (batches, review files, checks) live in tools/text_lib.py.
"""
import re
from pathlib import Path

import hashtext as H
import luatok
import mc_rules as R
from text_lib import (CYR, GREF, IS_PATTERN, LATIN_WORD, PLURAL, WS, batches, block, check,  # noqa: F401
                      ends, esc, expand, is_pattern, kind_of, read_review, unesc)

COLOUR = re.compile(r"^\|c[0-9A-Fa-f]{8}")
SECTION_RULE = re.compile(r"^-{20,}\s*$")
SOURCES = ("Locales/ru.lua", "Locales/ru_data.lua")


def strip(en):
    """Locale.lua Strip: no spaces around, then no colour code around the whole text (again)."""
    en = en.strip(WS)
    if COLOUR.match(en) and en.endswith("|r") and en.count("|c") == 1 and en.count("|r") == 1:
        return strip(en[10:-2])
    return en


def sections(text):
    """{line number: (section, sub)}: the top-level comment just before an Add({ (under a ---- rule or
    not), and the last indented comment inside it."""
    out, sec, sub = {}, "Other", ""
    lines = text.split("\n")
    for n, line in enumerate(lines, 1):
        s = line.strip()
        after = [x for x in lines[n:n + 3] if not SECTION_RULE.match(x)]
        if line.startswith("--") and not SECTION_RULE.match(line) and after and after[0].startswith("Add("):
            sec, sub = s.lstrip("- ").strip(), ""
        elif line.startswith((" ", "\t")) and s.startswith("--") and not SECTION_RULE.match(s):
            sub = s.lstrip("- ").strip()
        out[n] = (sec, sub)
    return out


def read_keys(path):
    """[(English key, line)] of every ["key"] = ... entry of one locale file."""
    text = luatok.read(path)
    t = list(luatok.tokens(text))
    keys = []
    for i in range(len(t) - 3):
        if t[i][:2] == (luatok.SYM, "[") and t[i + 1][0] == luatok.STR and t[i + 2][:2] == (luatok.SYM, "]") \
                and t[i + 3][:2] == (luatok.SYM, "="):
            keys.append((t[i + 1][1], t[i + 1][2]))
    return keys, sections(text)


# Mastercraft 2.3.1: the guides' own texts live in two files of their own. Each English is a local string
# (`local A = "..."` or `local A, B = "...", "..."`) used as a key ([A] = ...) of the language tables there,
# which Locale.lua's LocaleAdd adds to its locales; the window shows the English through ns.L like the rest.
LOCAL_SOURCES = ("GuideLocale.lua", "GatherLocale.lua")


def local_keys(path):
    """[(English, line)] of the local strings one file uses as table keys ([NAME] = ...), in the order set.
    A local whose value is not only plain strings (a concat, a call) is skipped."""
    t = list(luatok.tokens(luatok.read(path)))
    val, used = {}, set()
    for i, tok in enumerate(t):
        if tok[:2] != (luatok.NAME, "local"):
            continue
        names, j = [], i + 1
        while j < len(t) and t[j][0] == luatok.NAME:
            names.append(t[j][1])
            j += 1
            if j < len(t) and t[j][:2] == (luatok.SYM, ","):
                j += 1
            else:
                break
        if not names or j >= len(t) or t[j][:2] != (luatok.SYM, "="):
            continue
        j, vals = j + 1, []
        while j < len(t) and t[j][0] == luatok.STR:
            vals.append(t[j])
            j += 1
            if j + 1 < len(t) and t[j][:2] == (luatok.SYM, ",") and t[j + 1][0] == luatok.STR:
                j += 1
            else:
                break
        if len(vals) == len(names) and not _concat(t, j):
            for n, v in zip(names, vals):
                val[n] = (v[1], v[2])
    for i in range(len(t) - 3):
        if t[i][:2] == (luatok.SYM, "[") and t[i + 1][0] == luatok.NAME and t[i + 2][:2] == (luatok.SYM, "]") \
                and t[i + 3][:2] == (luatok.SYM, "="):
            used.add(t[i + 1][1])
    return [v for n, v in val.items() if n in used]


def _concat(t, j):
    return j + 1 < len(t) and t[j][:2] == (luatok.SYM, ".") and t[j + 1][:2] == (luatok.SYM, ".")


def code_shapes(text):
    """{English: line} of the shapes one Lua file builds in code: each string literal (stripped like
    Locale.lua); a literal that starts with a space (glued after a value) as "%s" + it (a "|r" end with
    no colour start dropped: the colour is taken off around the whole); `.. "a" .. x .. "b"` as
    "%s" + a + "%s" + b."""
    t, out = list(luatok.tokens(text)), {}
    for i, (kind, v, line) in enumerate(t):
        if kind != luatok.STR:
            continue
        out.setdefault(strip(v), line)
        if not v.startswith(" "):
            continue
        out.setdefault("%s" + (v[:-2] if v.endswith("|r") and "|c" not in v else v), line)
        if i < 2 or not _concat(t, i - 2):
            continue
        j = i + 1
        if _concat(t, j) and j + 2 < len(t) and t[j + 2][0] == luatok.NAME:
            j += 2
            while j + 2 < len(t) and t[j + 1][:2] == (luatok.SYM, ".") and t[j + 2][0] == luatok.NAME \
                    and not _concat(t, j + 1):
                j += 2
            if _concat(t, j + 1) and j + 3 < len(t) and t[j + 3][0] == luatok.STR:
                out.setdefault("%s" + v + "%s" + t[j + 3][1], line)
    return out


def code_rows(addon, keys):
    """[(English, kind, "Code", file:line, file)] of the texts Mastercraft builds in its code (not in its
    locales) whose hash is in `keys` (tools/mc_rules.py IN_CODE), each once."""
    rows, seen = [], set()
    for path in sorted(Path(addon).rglob("*.lua")):
        if "Locales" in path.parts:
            continue
        rel = path.relative_to(addon).as_posix()
        for en, line in code_shapes(luatok.read(path)).items():
            if en and en not in seen and H.key(en) in keys:
                seen.add(en)
                rows.append((en, kind_of(en), "Code", f"{rel}:{line}", path.name))
    return rows


def source(addon):
    """[(English, kind, section, sub, file)] in source order, each English once (stripped like Locale.lua);
    then the texts built in code that tools/mc_rules.py IN_CODE names."""
    rows, seen = [], set()
    for rel in SOURCES:
        path = Path(addon) / rel
        if not path.is_file():
            continue
        keys, secs = read_keys(path)
        for raw, line in keys:
            en = strip(raw)
            if not en or en in seen:
                continue
            seen.add(en)
            sec, sub = secs.get(line, ("Other", ""))
            rows.append((en, kind_of(en), sec, sub, Path(rel).name))
    if rows:
        for rel in LOCAL_SOURCES:
            path = Path(addon) / rel
            for raw, line in (local_keys(path) if path.is_file() else []):
                en = strip(raw)
                if en and en not in seen:
                    seen.add(en)
                    rows.append((en, kind_of(en), "Guides", rel, rel))
        rows += [r for r in code_rows(addon, R.IN_CODE) if r[0] not in seen]
        rows += [r for r in named_rows(rows) if r[0] not in seen]
        have = {r[0] for r in rows}
        for en, kind, sec, sub, f in list(rows):
            tail = R.DERIVED.get(H.key(en))
            if tail and en + tail not in have:
                have.add(en + tail)
                rows.append((en + tail, kind_of(en + tail), sec, sub, f))
    return rows


# A gathering guide's step "<game name> - <our words>" (a leather, then the beasts that drop it): also
# as the template "%s - <our words>", so the name comes from UALL Forever (we write no game names).
NAMED = re.compile(r"^[A-Z][A-Za-z']*(?: (?:of )?[A-Z][A-Za-z']*)* - ([a-z][^%|\n]*)$")
NAMED_SECTION = "Gathering guides"


def named_rows(rows):
    out, seen = [], set()
    for en, kind, sec, sub, f in rows:
        m = NAMED.match(en) if kind == "exact" and sec == NAMED_SECTION else None
        t = m and "%s - " + m.group(1)
        if t and t not in seen:
            seen.add(t)
            out.append((t, kind_of(t), sec, sub, f))
    return out


WRAP = 300                      # check_repo.py allows 400 chars a line; a longer E line is cut into pieces


def wrap(line):
    """An E line whose value is one long string literal, as `"a " ..` lines of at most WRAP chars, cut after a
    space (lua_str never puts a space inside an escape). Other lines stay as they are."""
    head, sep, lit = line.partition(" = ")
    if len(line) <= WRAP or not (lit.startswith('"') and lit.endswith('"')):
        return line
    words, pieces, cur = lit[1:-1].split(" "), [], ""
    for n, w in enumerate(words):
        w += " " if n < len(words) - 1 else ""
        if cur and len(cur) + len(w) > WRAP - 10:
            pieces.append(cur)
            cur = ""
        cur += w
    pieces.append(cur)
    return head + sep + ' ..\n    '.join(f'"{p}"' for p in pieces)
