"""Checks UADD_DungeonJournal/ui/strings.lua and ui/strings_systems.lua against ForeverDungeonJournal's
own enUS table, and the enUS tables its feature files (Systems/*.lua and the like) add themselves.

- every key we translate is a key of one of those enUS tables, and every key of the main enUS table
  is translated (the feature files' keys may stay English: each falls back on its own);
- every G"id" link names a glossary entry;
- each Ukrainian value has the same %s/%d list, |c |r |T |t |H |h |n escapes, newlines and
  leading or trailing spaces as the English one;
- each value uses only letters the game fonts draw, has no Russian-only letters, and is
  Ukrainian (has a Cyrillic letter) unless it is a name that stays as it is.

FDJ is not in this repo (All Rights Reserved): its locale file is read from the game folder, or from
the path in FDJ_LOCALIZATION. Without it, the tests that need it are skipped.

python3 -m unittest discover -s tools
python3 tools/test_dj_strings.py
"""
import os
import re
import sys
import unittest
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent
sys.path.insert(0, str(HERE))
import addons_path as AP  # noqa: E402
import dj_late  # noqa: E402
import glossary  # noqa: E402
import luatok  # noqa: E402

STRINGS = sorted((REPO / "UADD_DungeonJournal" / "ui").glob("strings*.lua"))
TOC = REPO / "UADD_DungeonJournal" / "UADD_DungeonJournal.toc"
FDJ_DEFAULT = str(Path(AP.addons_dir()) / "ForeverDungeonJournal" / "Localization" / "Localization.lua")
FDJ_LOCALE = Path(os.environ.get("FDJ_LOCALIZATION", FDJ_DEFAULT))

KEY = re.compile(r"^[A-Z][A-Z0-9_]*$")
BY_PLACE = re.compile(r"((?:[\w.\[\]]+\s*,\s*)*[\w.\[\]]+)\s*=\s*(\w+\[\d+\](?:\s*,\s*\w+\[\d+\])*)")
# A format spec as string.format reads it, minus the space flag: "20% of" is not a spec.
SPEC = re.compile(r"%(?:%|(?:\d+\$)?[-+#0]*\d*(?:\.\d+)?[a-zA-Z])")
ESCAPES = ("|c", "|r", "|T", "|t", "|H", "|h", "|n")
PUNCTUATION = "«»—–…’"
ALLOWED = re.compile("[\n\x20-\x7e" + "А-ЩЬЮЯа-щьюяІіЇїЄєҐґ" + PUNCTUATION + "]*")
RUSSIAN_ONLY = re.compile("[ЫыЭэЪъЁё]")
CYRILLIC = re.compile("[А-Яа-яІіЇїЄєҐґ]")
KEEP_AS_IS = {"OPT_DISCORD", "LF_STAT_MP5", "LF_STAT_HP5",
              "ROUTE_DO_LOWER"}   # a switch ("1": the joined steps start with a small letter), never shown
# Main enUS keys we never put in ui/strings, each with why:
# - PvP.lua's GAME_NPC: only an NPC's name, asked of UADD.UALL as an NPC (Content.lua's K.Strings);
# - ENGLISH: a game name no source has (lesson 9), so the line stays English.
PVP_LUA = REPO / "UADD_DungeonJournal" / "PvP.lua"
ENGLISH = {"MAP_GATE_KROLDOK_KEY": "the key's item name is in neither ClassicUA nor UALL Forever",
           "MAP_OBJ_DAL_BLOSSOM": "journal 3.0.10: names an NPC whole, no route gives it in this map note",
           "MAP_OBJ_ROL_EDWARD": "journal 3.0.14: names an NPC no source has, in a map note",
           "MAP_BARROW_BROOCH": "journal 3.0.14: names an item no source has, in a map tip"}


def game_npc_keys():
    m = re.search(r"local GAME_NPC = \{([^}]*)\}", PVP_LUA.read_text(encoding="utf-8"))
    return set(re.findall(r"([A-Z][A-Z0-9_]*)\s*=\s*true", m.group(1))) if m else set()


def read_table(toks):
    """{KEY: (kind, value, line)} for `KEY = "text"` and `KEY = G"id"` lines; kind is "str" or "g".
    Also returns the keys seen more than once."""
    out, twice = {}, []
    for i in range(len(toks) - 2):
        kind, name, line = toks[i]
        if kind != luatok.NAME or not KEY.match(name) or toks[i + 1][:2] != (luatok.SYM, "="):
            continue
        if i and toks[i - 1][:2] in ((luatok.SYM, "."), (luatok.SYM, ":")):
            continue
        v = toks[i + 2]
        if v[0] == luatok.STR:
            entry = ("str", v[1], line)
        elif v[:2] == (luatok.NAME, "G") and i + 3 < len(toks) and toks[i + 3][0] == luatok.STR:
            entry = ("g", toks[i + 3][1], line)
        else:
            continue  # `local S = {` and the like
        if name in out:
            twice.append(name)
        out[name] = entry
    return out, twice


def ours():
    toks = []
    for path in STRINGS:
        toks += list(luatok.tokens(luatok.read(path)))
    return read_table(toks)


def english():
    """FDJ's enUS table: {KEY: text}."""
    text = luatok.read(FDJ_LOCALE)
    start = text.index("FDJ.Locales.enUS = {")
    end = text.index("FDJ.Locales.deDE", start)
    table, _ = read_table(list(luatok.tokens(text[start:end])))
    return {k: v for k, (kind, v, _) in table.items() if kind == "str"}


def side_english():
    """The `enUS = { KEY = "text" }` tables FDJ's other files add: {KEY: text}."""
    out = {}
    for path in sorted(FDJ_LOCALE.parent.parent.rglob("*.lua")):
        if path == FDJ_LOCALE:
            continue
        text = luatok.read(path)
        toks = list(luatok.tokens(text))
        for i in range(len(toks) - 2):
            # 2.1.9 (Data/Breadcrumbs.lua): one table per key, `KEY = { enUS = "text", deDE = ... }`, inside the
            # table FDJ copies into FDJ.Locales. A file's own `local LABEL = { enUS = ... }` (a word it picks by
            # language itself, never through L) is no locale key: those names repeat across files.
            if i >= 4 and toks[i][:2] == (luatok.NAME, "enUS") and toks[i + 1][:2] == (luatok.SYM, "=") \
                    and toks[i + 2][0] == luatok.STR and toks[i - 3][0] == luatok.NAME \
                    and toks[i - 4][0] == luatok.SYM and toks[i - 4][1] in ("{", ",") \
                    and toks[i - 2][:2] == (luatok.SYM, "=") and toks[i - 1][:2] == (luatok.SYM, "{") \
                    and KEY.match(toks[i - 3][1]):
                out[toks[i - 3][1]] = toks[i + 2][1]
                continue
            if toks[i][:2] != (luatok.NAME, "enUS") or toks[i + 1][:2] != (luatok.SYM, "=") \
                    or toks[i + 2][:2] != (luatok.SYM, "{"):
                continue
            depth, j = 1, i + 3
            while j < len(toks) and depth:
                if toks[j][0] == luatok.SYM and toks[j][1] in ("{", "}"):
                    depth += 1 if toks[j][1] == "{" else -1
                j += 1
            table, _ = read_table(toks[i + 3:j])
            out.update({k: v for k, (kind, v, _) in table.items() if kind == "str"})
            after = next((t[2] for t in toks[j:] if t[:2] == (luatok.NAME, "enUS")), None)
            out.update(by_place(toks[i + 3:j - 1], "\n".join(text.split("\n")[toks[j - 1][2] - 1:after])))
    return out


def by_place(table, after):
    """{KEY: text} of a table with no keys, `enUS = { "a", "b" }`, whose keys the text after it gives by place:
    `t.KEY = pair[1]`, or two at once, `t.KEY, t.KEY_TIP = pair[1], pair[2]`."""
    if any(t[0] != luatok.STR and t[:2] != (luatok.SYM, ",") for t in table):
        return {}
    texts = [t[1] for t in table if t[0] == luatok.STR]
    out = {}
    for left, right in BY_PLACE.findall(after):
        for name, value in zip(left.split(","), right.split(",")):
            k, n = name.strip().rpartition(".")[2], int(re.search(r"\[(\d+)\]", value).group(1))
            if KEY.match(k) and 0 < n <= len(texts):
                out[k] = texts[n - 1]
    return out


def resolved():
    """{KEY: (Ukrainian text or None, line, glossary id or None)}"""
    g = glossary.Glossary(REPO)
    table, _ = ours()
    return {k: ((g.text(v), line, v) if kind == "g" else (v, line, None)) for k, (kind, v, line) in table.items()}


def specs(s):
    found = SPEC.findall(s)
    return sorted(found) if any("$" in f for f in found) else found


def shape(s):
    """What must match between English and Ukrainian."""
    return (specs(s), tuple(s.count(e) for e in ESCAPES), s.count("\n"),
            s[:len(s) - len(s.lstrip())], s[len(s.rstrip()):])


class OurStrings(unittest.TestCase):
    def test_every_strings_file_loads(self):
        """A strings file the TOC does not list never loads in the game (its words stay English)."""
        listed = {ln.strip().replace("\\", "/") for ln in TOC.read_text(encoding="utf-8").splitlines()}
        missing = [p.name for p in STRINGS if f"ui/{p.name}" not in listed]
        self.assertEqual(missing, [], "add to UADD_DungeonJournal.toc")

    def test_no_key_twice(self):
        _, twice = ours()
        self.assertEqual(twice, [])

    def test_links_resolve(self):
        bad = [f"{k} (line {line}): G{gid!r}" for k, (uk, line, gid) in resolved().items() if gid and uk is None]
        self.assertEqual(bad, [], "no glossary entry")

    def test_letters(self):
        bad = []
        for k, (uk, line, _) in resolved().items():
            if uk is None:
                continue
            if not ALLOWED.fullmatch(uk) or RUSSIAN_ONLY.search(uk):
                bad.append(f"{k} (line {line}): {uk!r}")
            elif k not in KEEP_AS_IS and not CYRILLIC.search(uk):
                bad.append(f"{k} (line {line}): not Ukrainian: {uk!r}")
        self.assertEqual(bad, [])


@unittest.skipUnless(FDJ_LOCALE.is_file(), f"FDJ locale file not found: {FDJ_LOCALE} (set FDJ_LOCALIZATION)")
class AgainstFdj(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.en = english()
        cls.side = side_english()
        cls.all = {**cls.side, **cls.en}
        cls.uk = resolved()

    def test_enus_read(self):
        self.assertGreater(len(self.en), 250)
        self.assertIn("FAVOURITES", self.side)

    def test_every_key_is_fdj_key(self):
        texts = [luatok.read(p) for p in sorted(FDJ_LOCALE.parent.parent.rglob("*.lua"))]
        self.assertEqual(dj_late.unknown(set(self.uk) - set(self.all), texts), [], "keys FDJ does not have")

    def test_every_fdj_key_translated(self):
        skip = game_npc_keys() | set(ENGLISH)
        self.assertEqual(sorted(set(self.en) - set(self.uk) - skip), [], "enUS keys with no Ukrainian")

    def test_skipped_keys_real(self):
        """Each key let off above is a main enUS key, not one of ours too (a stale or wrong entry fails)."""
        skip = game_npc_keys() | set(ENGLISH)
        self.assertTrue(game_npc_keys(), "PvP.lua's GAME_NPC not found")
        self.assertEqual(sorted(skip - set(self.en)), [], "not FDJ main keys")
        self.assertEqual(sorted(skip & set(self.uk)), [], "in ui/strings too")

    def test_same_shape(self):
        bad = []
        for k, (uk, line, _) in self.uk.items():
            if k in self.all and uk is not None and shape(self.all[k]) != shape(uk):
                bad.append(f"{k} (line {line}): {shape(self.all[k])} vs {shape(uk)}")
        self.assertEqual(bad, [], "%s/%d, | escapes, newlines or edge spaces differ")

    def test_spec_regex(self):
        self.assertEqual(SPEC.findall("about 20% of the trash"), [])
        self.assertEqual(SPEC.findall("Journey %d/%d (%d%%) %1$s %.1f"), ["%d", "%d", "%d", "%%", "%1$s", "%.1f"])


if __name__ == "__main__":
    unittest.main()
