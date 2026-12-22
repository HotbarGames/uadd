"""tools/make_eui_text.py, tools/eui_source.py, tools/eui_reach.py, tools/eui_gate.py and tools/eui_rules.py (with
tools/key_text.py): which texts are rows, the Forever cuts, the checks, a build from made-up review lines, and what
UADD_EllesmereUI's files hold. Made-up English only."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_eui as D  # noqa: E402
import eui_reach as RE  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_eui_text as M  # noqa: E402
import eui_rules as R  # noqa: E402
import eui_source as S  # noqa: E402

MOD = ROOT / "UADD_EllesmereUI"
FILES = {
    "EllesmereUI/EllesmereUI.toc": "## Version: 9.9.9\nCode.lua\nGate.lua\nEllesmereUI_Release10Popup.lua\nLibs\\Lib.lua\n"
                                   "Std.lua [AllowLoadGameType standard]\n",
    "EllesmereUI/Code.lua": 'local L = EllesmereUI.L\nf.a:SetText(EllesmereUI.L("Wobbly gizmo"))\n'
                            'f.b:SetText(EllesmereUI.Lf("%d gizmos plonked", 3))\nf.c:SetText("Catalog only")\n'
                            'f.d:SetText("wobbly_key")\nf.e:SetText(EllesmereUI.Lf("%1$s of %2$s", a, b))\n'
                            'x.L("Not ours")\nf.g:SetText(L("Piece" .. n))\nf.j:SetText(L("Glued " .. "wobbly "\n'
                            '    .. "gizmo"))\nf.k:SetText(L(n .. "Half " .. "glued"))\nif not EllesmereUI.IS_FOREVER then\n'
                            '    f.h:SetText(EllesmereUI.L("Retail only gizmo"))\nend\n',
    "EllesmereUI/Gate.lua": 'if EllesmereUI.IS_FOREVER then return end\nf:SetText(EllesmereUI.L("Gated gizmo"))\n',
    "EllesmereUI/EllesmereUI_Release10Popup.lua": 'f:SetText(EllesmereUI.L("Release gizmo"))\n',
    "EllesmereUI/Std.lua": 'f:SetText(EllesmereUI.L("Standard gizmo"))\n',
    "EllesmereUIOptions/EllesmereUIOptions.toc": "EUI_General_Options.lua\nEUI_WhatsNew_Options.lua\n",
    "EllesmereUIOptions/EUI_General_Options.lua": 'f:SetText(EllesmereUI.L("Options gizmo"))\n',
    "EllesmereUIOptions/EUI_WhatsNew_Options.lua": 'f:SetText(EllesmereUI.L("Newer wobbly gizmo"))\n',
    "EllesmereUIFriends/EllesmereUIFriends.toc": "Friends.lua\n",
    "EllesmereUIFriends/Friends.lua": 'f:SetText(EllesmereUI.L("Friend gizmo"))\n',
    "EllesmereUILocales/ruRU.lua": 'local L = EllesmereUI.RegisterLocale("ruRU")\nL["Catalog only"] = "рус"\n'
                                   'L["Wobbly gizmo"] = "рус два" ..\n    "x"\nL["Unused gizmo"] = "рус"\n',
}


def code(en):
    return "Code." + H.djb2(en)


def pin(folder):
    for rel, text in FILES.items():
        p = Path(folder) / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding="utf-8")
    return Path(folder) / S.FOLDER


class Text(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.addon = pin(self.dir.name)
        self.rows, self.why = S.source(self.addon)

    def test_rows(self):
        en = [r[1] for r in self.rows]
        self.assertEqual(sorted(en), sorted(["Wobbly gizmo", "%d gizmos plonked", "Catalog only", "%1$s of %2$s",
                                             "Options gizmo", "Glued wobbly gizmo"]),
                         "a literal-only .. chain is one row, joined (lesson 42 again); a chain with a name glued is not")
        self.assertEqual(S.version(self.addon), "9.9.9")
        for key, text, batch, places, note in self.rows:
            self.assertEqual(key, code(text))
            self.assertIn(batch, [n for n, _ in R.BATCHES])
            self.assertTrue(places)
        self.assertIn("ru: рус два", next(r[4] for r in self.rows if r[1] == "Wobbly gizmo"))
        self.assertEqual(sorted(r[1] for r in D.extract(self.addon)), sorted(r[0] for r in self.rows))
        self.assertEqual(self.why.get("forever-hidden block"), 1)
        self.assertEqual(self.rows[-1][3][0][0].split("/")[0], "EllesmereUIOptions", "the parent comes first")

    def test_chain_edges(self):
        def strs(src):
            return [v for k, v, _ in S.join_chains(list(S.luatok.tokens(src))) if k == S.luatok.STR]
        self.assertIn("ab", strs('L(("a" .. "b"))'), "a literal chain in parentheses is joined")
        for src in ('L("a" .. "b" .. f())', 'L(f() .. "a" .. "b")', 'L("a" .. x .. "b")'):
            self.assertNotIn("ab", strs(src), "a chain with a call or name glued stays pieces: " + src)

    def test_reach(self):
        shown = {(f, rel) for f, rel, _, _ in RE.shown_files(self.dir.name)}
        self.assertEqual(shown, {("EllesmereUI", "Code.lua"), ("EllesmereUIOptions", "EUI_General_Options.lua")})
        self.assertEqual(RE.group_of("EllesmereUI", "EUI_UnlockMode_X.lua"), "S3")
        self.assertEqual(RE.group_of("EllesmereUIOptions", "UnitFrames_Options/A.lua"), "O2c")
        self.assertEqual(RE.group_of("EllesmereUIBags", "A.lua"), "A04")
        self.assertEqual(RE.group_of("EllesmereUI", "EllesmereUI_Release10Popup.lua"), "XA")
        self.assertEqual(RE.group_of("EllesmereUI", "EllesmereUI_SLCPopup.lua"), "XA", "a login announcement: news")

    def test_check(self):
        en = "%d gizmos plonked"
        self.assertEqual(R.sorts(code(en), en), ["v"])
        self.assertEqual(R.check(code(en), en, "%d {гаджет|гаджети|гаджетів} плонкнуто"), [])
        self.assertTrue(R.check(code(en), en, "{гаджет|гаджети|гаджетів} плонкнуто %d"))
        self.assertTrue(R.check(code(en), en, "гаджети плонкнуто"))

    def test_positional(self):
        en = "%1$s of %2$s"
        self.assertEqual(R.sorts("Code.zzzzzzzz", en), [None, None], "an unmarked slot is refused: English stays")
        R.SORTS["Code.zzzzzzzz"] = "tf"
        self.addCleanup(R.SORTS.pop, "Code.zzzzzzzz")
        self.assertEqual(R.sorts("Code.zzzzzzzz", en), ["t", "f"])
        self.assertEqual(R.check("Code.zzzzzzzz", en, "%2$s із %1$s"), [])
        self.assertTrue(R.check("Code.zzzzzzzz", en, "%1$s із %3$s"))
        self.assertTrue(R.check("Code.zzzzzzzz", en, "%1$s із"))

    def test_rules_tables(self):
        for key, letters in R.SORTS.items():
            self.assertRegex(key, r"^Code\.[0-9a-f]{8}$")
            self.assertRegex(letters, r"^[vfntu]+$")

    def test_build(self):
        local = Path(self.dir.name) / "local"
        M.review(self.rows, local)
        text = next(iter(sorted(local.glob("review_*.txt")))).read_text(encoding="utf-8")
        self.assertIn(code("Wobbly gizmo"), text)
        K.write_data(M, [K.lua_entry("T", code("Wobbly gizmo"), "Хиткий гаджет")], "9.9.9", Path(self.dir.name) / "out")
        out = (Path(self.dir.name) / "out" / "text01.lua").read_text(encoding="utf-8")
        self.assertIn(f'T["{code("Wobbly gizmo")}"] = "Хиткий гаджет"', out)


    def test_review_only_some_drafts(self):
        """review --only: a UA cleared on purpose is not refilled from an older draft that still holds it."""
        local = Path(self.dir.name) / "local"
        M.review(self.rows, local)
        (local / "draft_24.txt").write_text("EN: Wobbly gizmo\nUA: Старий гаджет\n", encoding="utf-8")
        (local / "draft_28.txt").write_text("EN: Options gizmo\nUA: Гаджет налаштувань\n", encoding="utf-8")
        _, _, filled, unmatched = M.review(self.rows, local, only={28})
        text = "".join(p.read_text(encoding="utf-8") for p in sorted(local.glob("review_*.txt")))
        self.assertEqual((filled, unmatched), (1, []))
        self.assertIn("UA: Гаджет налаштувань", text)
        self.assertNotIn("Старий гаджет", text)
        M.review(self.rows, local)
        text = "".join(p.read_text(encoding="utf-8") for p in sorted(local.glob("review_*.txt")))
        self.assertIn("UA: Старий гаджет", text, "without --only every draft fills")

    def test_only_cli(self):
        import make_code_text as C
        self.assertEqual(C.parse_only("28-31"), {28, 29, 30, 31})
        self.assertEqual(C.parse_only("28,30"), {28, 30})
        for bad in ("31-28", "x", ""):
            with self.assertRaises(ValueError):
                C.parse_only(bad)
        self.assertEqual(M.main(["t", "review", "--only", "x"]), 2)
        self.assertEqual(M.main(["t", "build", "--only", "28"]), 2, "--only is for review only")


GUIDES = ('local G = EllesmereUI.VideoGuides\nG.Register("midnight_121", {\n    title = EllesmereUI.L("Newsy gizmo"),\n'
          '})\nG.Register("presets_website", {\n    title = EllesmereUI.L("Presets gizmo"),\n'
          '    okText = EllesmereUI.L("Got gizmo"),\n})\nG.Register("settings_overrides", {\n'
          '    title = EllesmereUI.L("Override gizmo"),\n})\n')


class Guides(unittest.TestCase):
    """Lesson 78: of the news file of video guides only the every-time presets popup is read."""
    def test_made_up(self):
        with tempfile.TemporaryDirectory() as d:
            files = dict(FILES)
            files["EllesmereUI/EllesmereUI.toc"] += "EllesmereUI_VideoGuides.lua\n"
            files["EllesmereUI/EllesmereUI_VideoGuides.lua"] = GUIDES
            for rel, text in files.items():
                p = Path(d) / rel
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text(text, encoding="utf-8")
            self.assertEqual(RE.block_lines(GUIDES, {"presets_website"}), {5, 6, 7, 8})
            self.assertEqual(RE.block_lines('Register("presets_website", {\n "x",\n', {"presets_website"}), set(),
                             "an unclosed block shows nothing")
            en = [r[1] for r in S.source(Path(d) / S.FOLDER)[0]]
            self.assertIn("Presets gizmo", en)
            self.assertIn("Got gizmo", en)
            self.assertNotIn("Newsy gizmo", en)
            self.assertNotIn("Override gizmo", en)

    def test_pin(self):
        """The real file (when the pin is there): every place read in it lies in the presets block, and some do."""
        addon = S.addon_dir()
        path = addon / "EllesmereUI_VideoGuides.lua"
        if not path.is_file():
            self.skipTest("EllesmereUI not in the pin")
        import luatok
        text = luatok.read(path)
        keep = RE.block_lines(text, {"presets_website"})
        others = RE.block_lines(text, {"midnight_121", "settings_overrides", "override_default_edit"})
        self.assertTrue(keep and others and not keep & others)
        places = [ln for r in S.source(addon)[0] for f, ln in r[3] if f.endswith("/EllesmereUI_VideoGuides.lua")]
        self.assertGreaterEqual(len(places), 4, "the presets popup's texts are read")
        self.assertTrue(all(ln in keep for ln in places), "only the presets block is read")


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_EllesmereUI.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, EllesmereUI")
        listed = [x.strip() for x in toc.split("\n") if x.strip().endswith(".lua")]
        self.assertEqual(sorted(listed), sorted(p.relative_to(MOD).as_posix() for p in MOD.rglob("*.lua")))
        data = [f for f in listed if f.startswith("data/text")]
        self.assertEqual(data, [f"data/text{n:02d}.lua" for n in range(1, len(data) + 1)])
        self.assertEqual(listed.index("data/names.lua"), listed.index(data[-1]) + 1, "names after the texts")
        self.assertLessEqual(len(data), M.FILES)   # M lists text01..M.FILES when it lands the module

    def test_data_holds_hashes_only(self):
        for p in (MOD / "data").glob("*.lua"):
            for line in p.read_text(encoding="utf-8").split("\n"):
                if re.match(r"[TS]\[", line):
                    self.assertRegex(line, r'^[TS]\["Code\.[0-9a-f]{8}"\] = "')


if __name__ == "__main__":
    unittest.main()
