"""tools/make_bbf_text.py, tools/bbf_source.py and tools/bbf_rules.py (with tools/key_text.py): which texts are rows, the
checks, a build from made-up review lines, and what UADD_BetterBlizzFrames's files hold. Made-up English only."""
import re
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_bbf as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import luatok  # noqa: E402
import make_bbf_text as M  # noqa: E402
import bbf_rules as R  # noqa: E402
import bbf_source as S  # noqa: E402

MOD = ROOT / "UADD_BetterBlizzFrames"
LOCALE = '''local L = BBF.L
L["Wobbly_Title"] = "Old wobbly title"
L["Wobbly_Title"] = "Wobbly title"
L["Wobbly_Twin"] = "Wobbly title"
L["Wobbly_Tip"] = "Wobbly tip.\\n\\n|cff00ff00Second|r line."
L["Wobbly_Count"] = "%d gizmos plonked"
L["Wobbly_Loose"] = "%s wobbled"
L["Wobbly_Button"] = "Wob"
L["Wobbly_Unused"] = "Unused wobble"
L["Wobbly_News"] = "Newer wobble"
L["Wobbly_Point_TOP"] = "Wobbly top"
L["Wobbly_Point_LOW_End"] = "Wobbly low end"
L["Wobbly_Row"] = "Wobbly row"
L["Wobbly_Glued"] = "Wobbly glued key"
L["wobble"] = "Wobbly option"
L["Wobbly_Small"] = "ok"
L["Label_Frostbolt"] = "Wobblebolt"
'''
GUI = '''local L = BBF.L
local function guiCastbars()
    local box = CreateCheckbox("wobble", L["Wobbly_Title"], frame)
    CreateTooltipTwo(box, L["Wobbly_Title"], L["Wobbly_Tip"] .. " x")
    local go = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    go:SetSize(62, 20)
    go:SetText(L["Wobbly_Button"])
    SetButtonFont(go)
    CreateSlider(frame, L.Wobbly_Small, 0, 1)
    -- comment:SetText(L["Wobbly_Unused"])
end

local function guiMisc()
    local rows = { "Wobbly_Row", "Wobbly_" .. "Glued" }
    text:SetText(L[rows[i]])
    text:SetText(L["Wobbly_Point_" .. point])
    text:SetText(BBF.L["Wobbly_Count"]:format(3))
    text:SetText(L["Label_Frostbolt"])
    text:SetText("Wobbly literal")
end
'''
OTHER = '''local L = BBF.L
local function UpdatePopupText()
\treturn L["Wobbly_News"]
end
f(L["Wobbly_Twin"], "Wobbly_Unused")
text:SetText("Wobbly kick " .. name)
'''
FILES = ((S.TOC, "## Version: 9.9.9\nlocales\\locales.xml\nshared\\functions.lua\nforever\\gui.lua\n"),
         (S.LOCALE, LOCALE), (R.GUI, GUI), ("shared/functions.lua", OTHER))


def code(en):
    return "Code." + H.djb2(en)


def addon(folder):
    a = Path(folder) / S.FOLDER
    for rel, text in FILES:
        (a / rel).parent.mkdir(parents=True, exist_ok=True)
        (a / rel).write_text(text, encoding="utf-8")
    return a


def pinned():
    a = S.addon_dir()
    if not (Path(a) / S.TOC).is_file():
        raise unittest.SkipTest("BetterBlizzFrames not found (pin or UADD_ADDONS_DIR)")
    return Path(a)


class Text(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.addon = addon(self.dir.name)
        for name, value in (("PICKED", {code("Wobbly literal"): (R.GUI, "a wobble")}),
                            ("GLUED", {code("Wobbly kick "): ("shared/functions.lua", "{}%s", "n", "a kick")})):
            p = mock.patch.object(R, name, value)
            p.start()
            self.addCleanup(p.stop)
        self.rows, self.why = S.source(self.addon)
        self.by_en = {r[1]: r for r in self.rows}

    def test_rows(self):
        self.assertEqual(set(self.by_en), {
            "Wobbly title", "Wobbly tip.\n\n|cff00ff00Second|r line.", "%d gizmos plonked", "Wob", "Wobbly top",
            "Wobbly low end", "Wobbly row", "ok", "Wobbly literal", "Wobbly kick %s"},
            "a key read by name, by pattern or by a list; no comment, no news, no unused, no stay, no glued key")
        self.assertEqual(S.version(self.addon), "9.9.9")
        for key, text, batch, places, _ in self.rows:
            self.assertEqual(key, code(text))
            self.assertIn(batch, [n for n, _ in R.BATCHES])
            self.assertTrue(places)
        self.assertEqual([r[1] for r in D.extract(self.addon)], [r[0] for r in self.rows])

    def test_option_word(self):
        """A bare word is no key here ("wobble" is the checkbox's setting), unless its file reads L by a variable."""
        self.assertNotIn("Wobbly option", self.by_en, "the setting's own name is an argument, not a shown list")

    def test_places_and_note(self):
        row = self.by_en["Wobbly title"]
        self.assertEqual(row[3][0], (R.GUI, 3), "home: the settings page, not the module file loaded before it")
        self.assertIn("L Wobbly_Title, Wobbly_Twin; Castbars page: checkbox (gui.lua:3)", row[4])
        self.assertIn("Castbars page: tooltip title", row[4])
        self.assertIn("tooltip body, glued to other text", self.by_en["Wobbly tip.\n\n|cff00ff00Second|r line."][4])
        self.assertIn("drawn as `label: value`", self.by_en["ok"][4])

    def test_boxes(self):
        self.assertEqual(R.BOX[code("Wob")], int((62 - R.BUTTON_PAD) / R.PX_ARIAL), "a button of 62 px in its small font")
        self.assertEqual(R.BOX[code("Wobbly title")], R.CHECKBOX["Castbars page"])
        self.assertTrue(R.check(code("Wob"), "Wob", "Дуже довге хитання"))
        self.assertEqual(R.check(code("Wob"), "Wob", "Хить"), [])

    def test_sorts(self):
        self.assertEqual(R.sorts(code("%d gizmos plonked"), "%d gizmos plonked"), ["v"])
        self.assertEqual(R.sorts(code("Wobbly kick %s"), "Wobbly kick %s"), ["n"])
        self.assertEqual(R.sorts(code("%s wobbled"), "%s wobbled"), [None])
        self.assertTrue(R.check(code("%s wobbled"), "%s wobbled", "%s хитнуто"), "a slot nobody sorted is refused")
        self.assertEqual(R.check(code("Wobbly kick %s"), "Wobbly kick %s", "Хитнуто %s"), [], "a name slot is a row")

    def test_check(self):
        en = "%d gizmos plonked"
        self.assertEqual(R.check(code(en), en, "%d {гаджет|гаджети|гаджетів} плонкнуто"), [])
        self.assertTrue(R.check(code(en), en, "{гаджет|гаджети|гаджетів} плонкнуто %d"))
        self.assertTrue(R.check(code(en), en, "гаджети плонкнуто"))
        tip = "Wobbly tip.\n\n|cff00ff00Second|r line."
        self.assertEqual(R.check(code(tip), tip, "Хитка підказка.\n\n|cff00ff00Другий|r рядок."), [])
        self.assertTrue(R.check(code(tip), tip, "Хитка підказка. |cff00ff00Другий|r рядок."), "a lost line break")

    def test_loose(self):
        with mock.patch.object(R, "PICKED", {}):
            self.assertEqual([r[1] for r in S.loose(self.addon)], ["Wobbly literal"])
        self.assertEqual(S.loose(self.addon), [])

    def test_split(self):
        rows = [[code(f"wobble {i}"), f"wobble {i}", 1 if i < 310 else 2 if i < 350 else 3, [(R.GUI, i)], ""] for i in range(400)]
        sizes = {}
        for r in R.split(rows):
            sizes[r[2]] = sizes.get(r[2], 0) + 1
        self.assertEqual(list(sizes.values()), [104, 104, 102, 90], "a big group in equal parts, small neighbours together")
        self.assertEqual([n for n, _ in R.BATCHES], [1, 2, 3, 4])
        self.assertIn(" + ", R.BATCHES[-1][1])

    def test_build(self):
        local = Path(self.dir.name) / "local"
        sizes, *_ = M.review(self.rows, local)
        self.assertEqual(sum(sizes.values()), len(self.rows))
        text = "\n".join(p.read_text(encoding="utf-8") for p in sorted(local.glob("review_*.txt")))
        for r in self.rows:
            self.assertIn(f"[{r[0]}]", text)
        K.write_data(M, [K.lua_entry("T", code("Wobbly title"), "Хиткий гаджет")], "9.9.9", Path(self.dir.name) / "out")
        out = (Path(self.dir.name) / "out" / "text01.lua").read_text(encoding="utf-8")
        self.assertIn(f'T["{code("Wobbly title")}"] = "Хиткий гаджет"', out)


class Real(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.addon = pinned()
        rows, cls.why = S.source(cls.addon)
        cls.rows = {r[0]: r for r in rows}
        cls.sorts = {k: R.sorts(k, r[1]) for k, r in cls.rows.items()}
        cls.box, cls.batches = dict(R.BOX), list(R.BATCHES)
        cls.en = S.locale(cls.addon)

    def test_every_slot_sorted(self):
        self.assertGreater(len(self.rows), 1000)
        self.assertEqual([r[4][:60] for k, r in self.rows.items() if None in self.sorts[k]], [],
                         "add their letters to bbf_rules.SORTS_KEY (read each call site)")

    def test_rules_name_real_keys(self):
        """An L key the rules name is still in the locale table, with as many slots as letters (lesson 60)."""
        for k in (*R.SORTS_KEY, *R.STAY_KEYS, *R.GLUES, *R.ALIGN):
            self.assertIn(k, self.en)
        for k, (letters, what) in R.SORTS_KEY.items():
            self.assertEqual(len(letters), len(K.slots(self.en[k])), k)
            self.assertTrue(what)
            self.assertIn(code(self.en[k]), self.rows, k)

    def test_news_blocks(self):
        """Each "what changed" block is found, and a key only it reads is no row (lesson 43)."""
        self.assertEqual(S.places(self.addon, self.en)[1], [])
        used = S.places(self.addon, self.en)[0]
        with mock.patch.object(R, "NEWS", []):
            more = S.places(self.addon, self.en)[0]
        only = set(more) - set(used)
        self.assertGreaterEqual(len(only), 5)
        texts = {self.en[k] for k in used}
        self.assertEqual([k for k in only if code(self.en[k]) in self.rows and self.en[k] not in texts], [])

    def test_picked_and_judged(self):
        """Each picked or glued literal is a row; no drawn literal is without a verdict; no STAY_LIT is a row."""
        for k in R.PICKED:
            self.assertIn(k, self.rows, f"PICKED {k} is gone from its file")
        self.assertEqual(len([r for r in S.literals(self.addon) if r[0] in self.rows and "%s" in r[1]
                              and r[4] in [g[3] for g in R.GLUED.values()]]) // 2, len(R.GLUED), "each stands in two places")
        self.assertEqual([(r[2], r[3], r[0]) for r in S.loose(self.addon)], [], "PICKED, GLUED or STAY_LIT them")
        self.assertEqual([k for k in R.STAY_LIT if k in self.rows], [])

    def test_english_left_has_a_reason(self):
        """Every key a loaded file reads is a row, or the rules say why not (lesson 97)."""
        used = S.places(self.addon, self.en)[0]
        self.assertEqual([k for k in used if code(self.en[k]) not in self.rows and k not in R.STAY_KEYS and R.keep(self.en[k])[0]], [])

    def test_no_hash_clash(self):
        """No row's hash is another English text of the addon too (lesson 92). Prints the hash only."""
        seen = {k: {r[1]} for k, r in self.rows.items()}
        texts = set(self.en.values())
        for f in S.files(self.addon):
            texts |= {v for kind, v, _ in luatok.tokens(luatok.read(self.addon / f)) if kind == luatok.STR}
        for t in texts:
            if code(t) in seen:
                seen[code(t)].add(t)
        self.assertEqual([k for k, v in seen.items() if len(v) > 1], [])

    def test_batches(self):
        sizes = {}
        for r in self.rows.values():
            sizes[r[2]] = sizes.get(r[2], 0) + 1
        self.assertEqual(sorted(sizes), [n for n, _ in self.batches])
        self.assertLessEqual(max(sizes.values()), R.MAX_BATCH)

    def test_real_boxes(self):
        self.assertGreater(len(self.box), 100)
        k = next(iter(self.box))
        self.assertIn(f"box {self.box[k]}", self.rows[k][4])


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_BetterBlizzFrames.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, BetterBlizzFrames$")
        listed = [x.strip() for x in toc.split("\n") if x.strip().endswith(".lua")]
        self.assertEqual(sorted(listed), sorted(p.relative_to(MOD).as_posix() for p in MOD.rglob("*.lua")))
        self.assertGreater(M.FILES, 0)
        self.assertEqual([f for f in listed if f.startswith("data/")],
                         [f"data/text{n:02d}.lua" for n in range(1, M.FILES + 1)])

    def test_data_holds_hashes_only(self):
        for p in (MOD / "data").glob("*.lua"):
            for line in p.read_text(encoding="utf-8").split("\n"):
                if re.match(r"[TS]\[", line):
                    self.assertRegex(line, r'^[TS]\["Code\.[0-9a-f]{8}"\] = "')


if __name__ == "__main__":
    unittest.main()
