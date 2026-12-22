"""Tests for the coverage gate: tools/coverage_src.py, coverage_list.py, coverage_allow.py.

Made-up cases (enUS block, empty Ukrainian, item class routes, the gate's new/stale/todo/reason rules), then the
pinned addons: Baganator's NAME and SEARCH globals were GAPs at 3fa841a (owner finds, prototype --diff) and are on
the todo list; a mutant drops one of our TellMeWhen words and the gate must fail. No addon English is printed.
A missing pin is a named skip (lesson 63). python3 -m unittest tools.test_coverage_list
"""
import re
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import coverage_allow as A  # noqa: E402
import coverage_cache as CC  # noqa: E402
import coverage_list as CL  # noqa: E402
import coverage_src as SRC  # noqa: E402
import hashtext  # noqa: E402
import luatok  # noqa: E402

KEY_SHAPE = re.compile(r"^(?:[GLK]\.[A-Z][A-Z0-9_]*|(?:L#|K#|#)[0-9a-f]{8})$")


def mask_of(text):
    toks = list(luatok.tokens(text))
    m = SRC.en_mask(toks)
    return {toks[i + 2][1]: m[i] for i in range(len(toks) - 2) if toks[i][1] == "L" and toks[i + 1][1] == "["}


class EnglishBlock(unittest.TestCase):
    def test_only_the_enus_block(self):
        got = mask_of('local L = {}\nL["A"] = "a"\nif GetLocale() == "deDE" then\n  L["B"] = "b"\n'
                      'elseif GetLocale() == "enGB" then L["C"] = "c" end\n'
                      'L = Lib:NewLocale("X", "frFR")\nL["D"] = "d"\nL = Lib:NewLocale("X", "enUS", true)\nL["E"] = "e"')
        self.assertEqual(got, {"A": True, "B": False, "C": True, "D": False, "E": True})

    def test_a_list_of_codes_is_no_block(self):
        got = mask_of('local langs = { "deDE", "frFR" }\nL["A"] = "a"\nif x ~= "ruRU" then L["B"] = "b" end')
        self.assertEqual(got, {"A": True, "B": True})


class Judge(unittest.TestCase):
    def ours(self, lua, rules=""):
        return CL.Ours({"UADD_X/Data.lua": lua}, rules)

    def test_empty_ukrainian_is_a_gap(self):
        h = hashtext.djb2("Made up text")
        o = self.ours('L["SOME_KEY"] = ""\nlocal D = { ["%s"] = "" }' % hashtext.key("Made up text"))
        self.assertEqual(o.judge_text(None, "SOME_KEY"), ("GAP", "empty uk"))
        self.assertEqual(o.judge_text("Made up text"), ("GAP", "empty uk"))
        o = self.ours('L["SOME_KEY"] = "Щось"\nlocal D = { ["4:%s"] = "Текст" }' % h)
        self.assertEqual(o.judge_text(None, "SOME_KEY")[0], "OURS")
        self.assertEqual(o.judge_text("Made up text"), ("OURS", "hash"))

    def test_stay_wins(self):
        o = self.ours("", 'FOO_STAY = {"Made up text": "why"}')
        self.assertEqual(o.judge_text("Made up text"), ("STAY", ""))

    def test_item_class_counts_only_when_the_source_has_it(self):
        o = self.ours("local get = C_Item.GetItemClassInfo")
        with mock.patch.object(SRC, "source_has", lambda w: w == "Wobbly"), \
                mock.patch.object(SRC, "is_game_name", lambda w: False):
            self.assertEqual(CL.judge("UADD_X", o, "itemclass", "Wobbly", "Wobbly", "")[0], "NAME")
            self.assertEqual(CL.judge("UADD_X", o, "itemclass", "Gizmo", "Gizmo", ""), ("GAP", "route, no source"))
            plain = self.ours("")   # no GetItemClassInfo of ours: no route at all
            self.assertEqual(CL.judge("UADD_X", plain, "itemclass", "Wobbly", "Wobbly", "")[0], "GAP")

    def test_routed_global_needs_the_source(self):
        # Bagnon's past miss (N9): our code named a global and asked a source of it, and no source had the word.
        routed = self.ours('for _, g in ipairs({ "BAGSLOT" }) do Add(U.UALL.Text(rawget(_G, g))) end')
        with mock.patch.object(SRC, "global_has", lambda n: False):
            self.assertEqual(CL.judge("UADD_X", routed, "global", "BAGSLOT", None, ""), ("GAP", "route, no source"))
            own = self.ours('local W = { BAGSLOT = "Сумка" }')
            self.assertEqual(CL.judge("UADD_X", own, "global", "BAGSLOT", None, ""), ("OURS", "own word"))
        with mock.patch.object(SRC, "global_has", lambda n: n == "BAGSLOT"):
            self.assertEqual(CL.judge("UADD_X", routed, "global", "BAGSLOT", None, ""), ("OURS", "source has it"))

    def test_source_globals_read(self):
        if not (SRC.addons_root() / "ClassicUA").is_dir():
            self.skipTest("NOT CHECKED: ClassicUA not in %s" % SRC.addons_root())
        self.assertGreater(len(SRC.cua_globals()), 100)
        self.assertTrue(SRC.global_has("KEYRING"))
        self.assertFalse(SRC.global_has("NO_SUCH_GLOBAL_X"))

    def test_news_file(self):
        self.assertEqual(CL.judge("UADD_X", self.ours(""), "locale", "K", "x", "a/WhatsNew.lua:3 NEWSFILE")[0], "NEWS")


class Tight(unittest.TestCase):
    """OURS only from our data (review MED 5): a mutant per rule that the loose rules took as ours."""

    def ours(self, lua):
        return CL.Ours({"UADD_X/Data.lua": lua}, "")

    def test_english_only_from_data_or_route(self):
        self.assertEqual(self.ours('print("Made up text")').judge_text("Made up text")[0], "GAP")
        for lua in ('local D = { ["Made up text"] = "Текст" }', 'local R = { { "Made up text", "Текст" } }',
                    'local t = U.UALL.Text("Made up text")', 'local t = L["Made up text"]'):
            self.assertEqual(self.ours(lua).judge_text("Made up text"), ("OURS", "english"), lua)

    def test_own_word_needs_a_table_with_ours(self):
        loose = self.ours('local s = "Щось" -- KEYRING\nif x == "KEYRING" then end')
        self.assertNotIn("KEYRING", loose.own)
        self.assertIn("KEYRING", self.ours('local H = { { e = "4:0d602d41", g = "KEYRING" } }').own)
        self.assertIn("KEYRING", self.ours('local W = { KEYRING = "Сумка" }').own)

    def test_suffix_only_from_a_data_key(self):
        self.assertEqual(self.ours('local x = "UI.SomeKey"').judge_text(None, "SomeKey")[0], "GAP")
        self.assertEqual(self.ours('T["UI.SomeKey"] = "Щось"').judge_text(None, "SomeKey")[0], "OURS")
        self.assertEqual(self.ours('T["L.417d3876"] = "Щось"').judge_text(None, "417d3876")[0], "OURS")

    def test_key_only_from_data_or_route(self):
        self.assertEqual(self.ours('if k == "SOME_KEY" then end').judge_text(None, "SOME_KEY")[0], "GAP")
        self.assertEqual(self.ours('local t = L["SOME_KEY"]').judge_text(None, "SOME_KEY")[0], "OURS")


class EmptySource(unittest.TestCase):
    """An empty source is no pass (review MED 1, 2; lesson 63)."""

    def test_folders(self):
        p, _, _ = A.folder_problems({"UADD_X": {"code": 0, "X": 0}}, {})
        self.assertTrue(any("no text read at all" in x for x in p), p)
        self.assertEqual(A.folder_problems({"UADD_X": {"code": 5, "X": 0}}, {})[0], [])     # main: extractor's rows
        p, _, _ = A.folder_problems({"UADD_X": {"code": 5, "X": 3, "X_Options": 0}}, {})
        self.assertTrue(any("0 texts read from X_Options" in x for x in p), p)
        p, n, _ = A.folder_problems({"UADD_X": {"code": 5, "X": 3, "X_Options": 0}}, {"X_Options": "why"})
        self.assertEqual((p, n), ([], ["coverage: NOT CHECKED UADD_X/X_Options: why"]))
        p, _, _ = A.folder_problems({"UADD_X": {"code": 5, "X": 3, "X_Options": 4}}, {"X_Options": "why"})
        self.assertTrue(any("remove it from EMPTY" in x for x in p), p)

    def test_missing_folder_is_named_and_stops_stale(self):
        rows = [row("code", None, "Wobbly gizmo")]
        with tempfile.TemporaryDirectory() as d:
            A.write_todo("UADD_X", {"#" + hashtext.djb2("Wobbly gizmo"), "#" + hashtext.djb2("Gone")}, Path(d))
            p, n = A.judge({"UADD_X": rows}, {}, {}, Path(d), {"UADD_X": {"code": 1, "X": 0, "X_Options": None}})
        self.assertEqual(p, [])
        self.assertTrue(any("NOT CHECKED UADD_X/X_Options" in x for x in n), n)

    def test_missing_name_source_is_a_named_skip(self):
        with tempfile.TemporaryDirectory() as d:
            (Path(d) / "Addon").mkdir()
            (Path(d) / "ClassicUA").mkdir()
            with mock.patch.object(SRC, "addons_root", lambda: Path(d)):
                mod, res, why = CL._one(("UADD_X", ["Addon"], None, None, "digest"))
        self.assertIsNone(res)
        self.assertIn("name source UALLF not in", why)


def row(kind, key, en, st="GAP"):
    return [kind, key, en, "Addon/File.lua:1", st, ""]


class Gate(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def test_new_stale_todo_and_reasons(self):
        rows = [row("global", "SEARCH", None), row("locale", "Made up key", "x"), row("code", None, "Wobbly gizmo"),
                row("code", None, "Translated", "OURS")]
        keys = sorted(A.gaps(rows))
        self.assertTrue(all(KEY_SHAPE.match(k) for k in keys), keys)
        A.write_todo("UADD_X", set(keys), self.base)
        self.assertEqual(A.judge({"UADD_X": rows}, {}, {}, self.base), ([], ["coverage: todo 3 in 1 modules: X=3"]))
        rows.append(row("code", None, "A new one"))
        p, _ = A.judge({"UADD_X": rows}, {}, {}, self.base)
        self.assertEqual(len(p), 1)
        self.assertIn("new GAP code #" + hashtext.djb2("A new one"), p[0])
        p, _ = A.judge({"UADD_X": rows[1:]}, {}, {"UADD_X": {"#" + hashtext.djb2("A new one"): "dev: debug only"}},
                       self.base)
        self.assertEqual(len(p), 1)
        self.assertIn("stale G.SEARCH", p[0])
        p, _ = A.judge({}, {}, {"UADD_X": {"G.FOO": "because"}}, self.base)
        self.assertIn("reason", p[0])

    def test_skip_is_named(self):
        _, n = A.judge({}, {"UADD_X": "addon X not in /nowhere"}, {}, self.base)
        self.assertEqual(n, ["coverage: NOT CHECKED UADD_X: addon X not in /nowhere"])


class CacheKey(unittest.TestCase):
    def test_deps_follow_imports_only(self):
        names = {p.name for p in CC.tool_deps()}
        self.assertTrue({"coverage_src.py", "drift_sources.py", "drift_bgt.py", "scan_xml.py", "bgt_rules.py",
                         "fxpb_scan.py"} <= names, names)          # fxpb_scan: loaded by its path (lsw_scan.py)
        self.assertNotIn("land.py", names)                           # a tool the answer never reads

    def test_key_is_content(self):
        with tempfile.TemporaryDirectory() as d:           # outside any git repo: every file of the folder
            mod = Path(d).name
            with mock.patch.object(CC, "REPO", Path(d).parent):
                (Path(d) / "a.lua").write_text("x", encoding="utf-8")
                one = CC.stamp(mod, [], "digest")
                (Path(d) / "a.lua").write_text("x", encoding="utf-8")     # same content, new time
                self.assertEqual(CC.stamp(mod, [], "digest"), one)
                (Path(d) / "a.lua").write_text("y", encoding="utf-8")
                self.assertNotEqual(CC.stamp(mod, [], "digest"), one)

    def test_ignored_files_are_not_in_the_key(self):
        # tools/dj_prose/en_*.lua is git-ignored (made from the pin): an export lacks it, so it must not count
        got = {p.relative_to(CC.REPO).as_posix() for p in CC.files("UADD_DungeonJournal", "tools/dj_prose")}
        self.assertFalse([p for p in got if re.match(r"tools/dj_prose/en_.*\.lua$", p)])
        self.assertIn("UADD_DungeonJournal/UADD_DungeonJournal.toc", got)


class Pinned(unittest.TestCase):
    def need(self, mod):
        folder = SRC.module_addons()[mod][0]
        if not (SRC.addons_root() / folder).is_dir():
            self.skipTest("NOT CHECKED: %s not in %s" % (folder, SRC.addons_root()))

    def test_todo_files_hold_no_english(self):
        for p in sorted(A.TODO_DIR.glob("*.txt")):
            bad = [k for k in p.read_text(encoding="utf-8").split() if not KEY_SHAPE.match(k)]
            self.assertEqual(bad, [], p.name)

    def test_baganator_finds_at_3fa841a(self):
        self.need("UADD_Baganator")
        mm = SRC.module_addons()
        code, why = CL.items("UADD_Baganator", mm["UADD_Baganator"], {})
        self.assertIsNone(why)
        rows = CL.judge_all("UADD_Baganator", mm["UADD_Baganator"], code, "3fa841a")
        st = {r[1]: r[4] for r in rows if r[0] == "global"}
        self.assertEqual((st.get("NAME"), st.get("SEARCH")), ("GAP", "GAP"))
        # each find is either still on the to-do list or translated now (a fix takes it off the list)
        now = {r[1]: r[4] for r in CL.judge_all("UADD_Baganator", mm["UADD_Baganator"], code) if r[0] == "global"}
        todo = A.todo("UADD_Baganator")
        for k in ("NAME", "SEARCH"):
            self.assertTrue("G." + k in todo or now.get(k) not in (None, "GAP"), (k, now.get(k)))

    def test_mutant_drops_our_word(self):
        mod = "UADD_TellMeWhen"
        self.need(mod)
        folders = {}
        got, skipped = CL.collect([mod], folders=folders)
        self.assertEqual(skipped, {})
        self.assertEqual(A.judge(got, {}, folders=folders)[0], [])
        r = next(r for r in got[mod] if r[4] == "OURS" and r[5] == "hash" and not SRC.is_game_name(r[2]))
        h = hashtext.djb2(r[2])
        files = {k: v.replace(h, "zzzzzzzz") for k, v in CL.our_files(mod).items()}
        ours = CL.Ours(files, CL.rules_text(mod))
        rows = [x[:4] + list(CL.judge(mod, ours, *x[:4])) for x in got[mod]]
        p, _ = A.judge({mod: rows}, {})
        self.assertTrue(any("new GAP" in x and "#" + h in x for x in p), p)


if __name__ == "__main__":
    unittest.main()
