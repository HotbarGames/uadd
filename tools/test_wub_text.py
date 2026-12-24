"""UADD_Wuber's text pipeline: the reader (tools/wub_source.py), the tables (tools/wub_rules.py), each check of a
Ukrainian text (tools/make_wub_text.py) and the drift report (tools/drift_wub.py), on a small made-up addon.

Every rule of the check has a good text that passes and a broken one that must be refused for that very reason.

python3 -m unittest tools.test_wub_text
"""
import contextlib
import io
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import drift_wub as D  # noqa: E402
import key_text as K  # noqa: E402
import make_wub_text as M  # noqa: E402
import wub_rules as R  # noqa: E402
import wub_source as S  # noqa: E402

TOC = "## Version: 1.0\nLocales\\ruRU.lua\nUI\\Window.lua\nUI\\WhatsNew.lua\nUI\\Settings\\Rows.lua\nDrive\\Core.lua\nNet\\Base.lua\n"
KEYS = '''L["Wobble the gizmo"] = "x"
-- UI/Driver/Old.lua
-- L["A gizmo of old"] = "x"
L["%d gizmo"] = "x"
L["%d gizmos"] = "x"
L["plural few: %d gizmos"] = "x"
L["gizmo state: Open"] = "x"
L["%s wobbles to %s for %s"] = "x"
L["too long"] = "x"
L["wobble id"] = "x"
L["words of a gizmo"] = "x"
L["Gizmo row"] = "x"
L["Gizmo news"] = "x"
L["Azeroth"] = "x"
L["PvP"] = "x"
'''
FILES = {
    "Locales/ruRU.lua": KEYS,
    "UI/Window.lua": '''local _, W = ...
local L = W.L
-- W.L["in a comment"]
f.text:SetText(W.L["Wobble the gizmo"]) -- drawn once
T.Pill(f, L["Gizmo button"], "dark")
say(W.Plural(n, "%d gizmo", "%d gizmos"))
local s = W.LC("gizmo state", "Open")
say(W.Lf("%s wobbles to %s for %s", W.ShowName(who), W.PlaceLabel(d.dest), money(c)))
say(W.L[on and "Gizmo on" or "Gizmo off"], W.L["PvP"], W.L["Azeroth"])
if W.L["Gizmo on"] == [[W.L["in a string"]]] then end
''',
    "UI/WhatsNew.lua": 'add(W.L["Gizmo news"])\n',
    "UI/Settings/Rows.lua": 'local K = {\n\t[W.L["Gizmo row"]] = W.L["words of a gizmo"],\n}\nsection(p, y, W.L["Gizmo: row"])\n',
    "Drive/Core.lua": 'return false, "too long"\n',
    "Net/Base.lua": 'local id = "wobble id"\n',
}


def addon(folder, change=None):
    files = {**FILES, "Wuber.toc": TOC, **(change or {})}
    for name, text in files.items():
        p = Path(folder, name)
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding="utf-8")
    return Path(folder)


class Base(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.temp = Path(temp.name)
        self.rows, self.why = S.source(addon(self.temp / "Wuber"))
        self.key = {r[1]: r[0] for r in self.rows}

    def info(self, en):
        return R.INFO[self.key[en]]


class Reader(Base):
    def test_rows(self):
        self.assertEqual(set(self.key), {
            "Wobble the gizmo", "A gizmo of old", "%d gizmo", "%d gizmos", "plural few: %d gizmos", "gizmo state: Open",
            "%s wobbles to %s for %s", "too long", "Gizmo row", "Gizmo button", "Gizmo on", "Gizmo off", "Gizmo: row"})

    def test_left_out(self):
        self.assertEqual(R.LEFT, {
            "Gizmo news": "news", "Azeroth": "game name", "PvP": "reads the same",
            "words of a gizmo": "search words, only matched",
            "wobble id": "never drawn (id, match word, debug, sent in English)"})
        self.assertEqual(sum(self.why.values()), 5)

    def test_what_a_row_knows(self):
        self.assertEqual(self.info("%s wobbles to %s for %s")["letters"], ["f", "n", "v"])
        self.assertEqual(self.info("%d gizmo")["letters"], ["v"])
        self.assertEqual(self.info("Gizmo button")["box"], 18)
        self.assertFalse(self.info("Gizmo button")["listed"])
        self.assertEqual(self.info("A gizmo of old")["seen"], "")
        self.assertEqual(self.info("too long")["seen"], "name")
        self.assertIn("UI/Window.lua:4", self.info("Wobble the gizmo")["note"])
        self.assertIn('meaning: "gizmo state"', self.info("gizmo state: Open")["note"])
        self.assertIn("not seen in code", self.info("A gizmo of old")["note"])

    def test_trio_stands_together(self):
        order = [r[1] for r in self.rows]
        i = order.index("%d gizmo")
        self.assertEqual(order[i:i + 3], ["%d gizmo", "plural few: %d gizmos", "%d gizmos"])

    def test_batches_cut_and_keep_every_row(self):
        old, R.SIZE = R.SIZE, 2
        try:
            rows, _ = S.source(self.temp / "Wuber")
            self.assertEqual(len(rows), len(self.rows))
            self.assertEqual({r[2] for r in rows}, {n for n, _ in R.BATCHES})
            by = {r[1]: r[2] for r in rows}
            self.assertEqual(len({by[x] for x in ("%d gizmo", "%d gizmos", "plural few: %d gizmos")}), 1)
        finally:
            R.SIZE = old

    def test_decode(self):
        self.assertEqual(S.decode('"a\\194\\183b\\n\\"c\\""'), 'a·b\n"c"')
        self.assertEqual(S.decode("[=[\nx]=]"), "x")


# rule: (English, good, broken, a piece of the problem, what the row knows)
ONE = {"uses": [{"role": "one"}]}
RULES = {
    "slots": ("%s has %d", "%s має %d", "%s має", "slots differ", {}),
    "slot kind": ("%s has %d", "%s має %d", "%d має %s", "slots differ", {}),
    "all numbered": ("%s has %d", "У %2$d є %1$s", "У %2$d є %s", "number every slot", {}),
    "numbers once": ("%s has %d", "У %2$d є %1$s", "У %1$d є %1$s", "each of 1..2 once", {}),
    "numbered kind": ("%s has %d", "У %2$d є %1$s", "У %1$d є %2$s", "by number", {}),
    "percent": ("%d%% done", "Є %d%%", "Є %d%", "percent signs", {}),
    "colours": ("|cffffffffAll|r done", "|cffffffffУсе|r є", "|cffffffffУсе є", "colour codes", {}),
    "picture": ("|TInterface\\X:0|t Done", "|TInterface\\X:0|t Є", "Є", "colour codes", {}),
    "places": ("Hello {name}", "Привіт, {name}", "Привіт", "{places} differ", {}),
    "line breaks": ("One\ntwo", "Раз\nдва", "Раз два", "line breaks", {}),
    "commands": ("Type /wuber tips.", "Уведіть /wuber tips.", "Уведіть /wuber поради.", "commands differ", {}),
    "English left": ("Open Wuber now", "Відкрити Wuber", "Відкрити now", "English left: now", {}),
    "no Ukrainian": ("Open Wuber now", "Відкрити Wuber", "Wuber", "no Ukrainian letters", {}),
    "same": ("Open Wuber now", "Відкрити Wuber", "Open Wuber now", "the same as the English", {}),
    "Russian letter": ("Open", "Відкрити", "Открыть", "Russian letter", {}),
    "Latin twin": ("Open", "Відкрити", "Вiдкрити", "Latin letter inside", {}),
    "Latin alone": ("Open with it", "Відкрити з ним", "Відкрити c ним", "or alone: c", {}),
    "new mark": ("Open · now", "Відкрити · зараз", "Відкрити — зараз", "marks the English does not have: —", {}),
    "font": ("Open ★ now", "Відкрити зараз", "Відкрити ★ зараз", "our font has no ★", {}),
    "banned": ("In a dungeon", "У підземеллі", "В інстансі", "banned word", {}),
    "one": ("%d ride", "%d поїздка", "Одна поїздка %d", "no «один/одна»", ONE),
    "heading": ("Gizmo: row", "Штука: Рядок", "Штука: рядок", "a capital letter", {"heading": True}),
    "box": ("Open", "Відкрити", "Відкрити просто зараз", "its box holds 14", {"box": 14}),
}


class Check(unittest.TestCase):
    def test_every_rule_has_a_mutant(self):
        for name, (en, good, broken, said, info) in RULES.items():
            with self.subTest(name):
                R.INFO.clear()
                R.INFO["k"] = info
                self.assertEqual(M.check("k", en, good), [])
                self.assertIn(said, "; ".join(M.check("k", en, broken)))

    def test_edge_spaces_come_back(self):
        self.assertEqual(M.fix(" a \nb ", "а\nб"), " а \nб ")
        self.assertEqual(M.fix("plural few:  rides", "поїздки"), " поїздки")

    def test_words_the_player_types_stay(self):
        R.INFO.clear()
        self.assertEqual(M.check("k", 'Whisper "summon me" or /wuber fx off, light or on',
                                 'Шепніть "summon me" або /wuber fx off, light чи on'), [])


class Together(Base):
    def refused(self, **uas):
        full = {"one": "%d gizmo", "few": "plural few: %d gizmos", "many": "%d gizmos"}
        got = M.together({r[0]: r[1] for r in self.rows}, {self.key[full[k]]: v for k, v in uas.items()})
        return "; ".join(p for _, ps in got for p in ps)

    def test_plural_is_whole_or_out(self):
        self.assertEqual(self.refused(one="%d а", few="%d б", many="%d в"), "")
        for gone in ("one", "few", "many"):
            uas = {k: "%d а" for k in ("one", "few", "many") if k != gone}
            self.assertIn("needs all three forms", self.refused(**uas), gone)

    def test_summon_again_and_settings_names(self):
        R.INFO.clear()
        R.INFO.update({k: {"trios": [], "label": k in "cd"} for k in "abcd"})
        rows = {"a": M.AGAIN, "b": M.AGAIN_TRY, "c": "Size", "d": "Theme"}
        fine = {"a": "ще раз", "b": "ще раз (спроба %d)", "c": "Розмір", "d": "Тема"}
        self.assertEqual(M.together(rows, fine), [])
        self.assertIn("must start with", str(M.together(rows, {**fine, "b": "знову (спроба %d)"})))
        self.assertIn("one name", str(M.together(rows, {**fine, "d": "Розмір"})))


class Build(Base):
    def test_review_build_and_read_back(self):
        folder, long = self.temp / "wub", "дуже " * 120 + "довго"
        uas = {"Wobble the gizmo": long, "%d gizmo": "%d штука", "plural few: %d gizmos": "%d штуки",
               "gizmo state: Open": "Відкрито", "%s wobbles to %s for %s": "За %3$s до %2$s: %1$s", "Gizmo on": "Gizmo on"}
        folder.mkdir()
        (folder / "draft_01.txt").write_text("".join(f"EN: {e}\nUA: {u}\n" for e, u in uas.items()), encoding="utf-8")
        self.assertEqual(M.review(self.rows, folder)[2], 6)
        entries, res = M.build(self.rows, folder)
        self.assertEqual((res["done"], len(res["bad"])), (3, 3))          # the plural lacks one form; one is English
        text = "\n".join(M.DATA_HEAD + entries)
        self.assertLess(max(map(len, text.split("\n"))), 400)
        self.assertEqual(D.data_table(text), {k: uas[k] for k in ("Wobble the gizmo", "gizmo state: Open",
                                                                  "%s wobbles to %s for %s")})

    def test_check_file(self):
        p, said = self.temp / "d.txt", []
        p.write_text("EN: %d gizmo\nUA: %d штука\nEN: Gizmo on\nUA: Штука\nEN: Not there\nUA: Немає\n", encoding="utf-8")
        self.assertEqual(M.check_file(self.rows, p, out=said.append), (2, 1, 1))
        self.assertIn("needs all three forms", " ".join(said))

    def test_toc_lists_every_data_file(self):
        toc = (M.ROOT / "UADD_Wuber" / "UADD_Wuber.toc").read_text(encoding="utf-8")
        listed = [x for x in toc.split("\n") if x.startswith("data/")]
        self.assertEqual(listed, [f"data/text{n:02d}.lua" for n in range(1, M.FILES + 1)])


class Drift(Base):
    def test_compare(self):
        old = ["Wobble the gizmo quickly", "Gone one", "Kept"]
        new = ["Kept", "Wobble the gizmo quickly!", "Something else"]
        self.assertEqual(D.compare(old, new), (["Something else"], ["Gone one"],
                                               [("Wobble the gizmo quickly", "Wobble the gizmo quickly!")]))

    def test_two_copies(self):
        newer = FILES["UI/Window.lua"].replace("Wobble the gizmo", "Wobble the gizmos").replace("Gizmo off", "Halted")
        addon(self.temp / "new", {"UI/Window.lua": newer, "Net/Base.lua": 'local id, b = "halted id", "wobble id"\n',
                                  "Locales/ruRU.lua": KEYS.replace("Wobble the gizmo", "Wobble the gizmos")
                                  + 'L["halted id"] = "x"\n'})
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            D.main(["", str(self.temp / "new"), str(self.temp / "Wuber")])
        for said in ("changed: 'Wobble the gizmo'\n     to: 'Wobble the gizmos'", "new: 'Halted'", "gone: 'Gizmo off'",
                     "new, left out (never drawn", "1 new, 1 gone, 1 changed"):
            self.assertIn(said, out.getvalue())

    def test_extract(self):
        self.assertEqual({r[2] for r in D.extract(self.temp / "Wuber")}, set(self.key))
        self.assertEqual({r[:2] for r in D.extract(self.temp / "Wuber")}, {("L", None)})


class Real(unittest.TestCase):
    def test_wuber_itself(self):
        found = S.addon_dir()
        if not (Path(found) / S.TOC).is_file():
            self.skipTest("Wuber is not installed")
        rows, why = S.source(found)
        self.assertGreater(len(rows), 3500)
        self.assertGreater(why["news"], 50)
        self.assertGreater(why["search words, only matched"], 50)
        self.assertEqual(len({r[0] for r in rows}), len(rows))
        self.assertEqual([r[1] for r in rows if not K.unesc(K.esc(r[1])) == r[1]], [])


if __name__ == "__main__":
    unittest.main()
