"""tools/make_spf_text.py, tools/spf_source.py and tools/spf_rules.py (with tools/key_text.py): which texts are rows, the
checks, a build from made-up review lines, and what UADD_ShortestPathForever's files hold. Made-up English only."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_spf as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_spf_text as M  # noqa: E402
import spf_rules as R  # noqa: E402
import spf_source as S  # noqa: E402

MOD = ROOT / "UADD_ShortestPathForever"
CODE = '''local _, ns = ...
local L = ns.L
local f = CreateFrame("Frame", "ShortestPathForeverGizmo")
f.title:SetText(L["Wobbly gizmo"])
f.count:SetText(L["%d gizmos plonked"]:format(3))
f.key:SetText(L["wobbly_key"])
f.raw:SetText("Raw wobbly line")
f.other:SetText(other.L["Other wobbly gizmo"])
'''


def code(en):
    return "Code." + H.djb2(en)


def addon(folder):
    a = Path(folder) / S.FOLDER
    for rel, text in ((S.TOC, "## Version: 9.9.9\nCode.lua\nWhatsNew.lua\n"), ("Code.lua", CODE),
                      ("WhatsNew.lua", 'f:SetText(L["Newer wobbly gizmo"])\n')):
        (a / rel).parent.mkdir(parents=True, exist_ok=True)
        (a / rel).write_text(text, encoding="utf-8")
    return a


class Text(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.addon = addon(self.dir.name)
        self.rows, self.why = S.source(self.addon)

    def test_rows(self):
        en = {r[1] for r in self.rows}
        self.assertIn("Wobbly gizmo", en)
        self.assertIn("%d gizmos plonked", en)
        self.assertNotIn("Newer wobbly gizmo", en, "its news stays English (lesson 43)")
        self.assertNotIn("Raw wobbly line", en, "only its L keys are its texts")
        self.assertNotIn("Other wobbly gizmo", en, "someone else's .L")
        self.assertEqual(S.version(self.addon), "9.9.9")
        for key, text, batch, places, _ in self.rows:
            self.assertEqual(key, code(text))
            self.assertIn(batch, [n for n, _ in R.BATCHES])
            self.assertTrue(places)
        self.assertEqual([r[1] for r in D.extract(self.addon)], [r[0] for r in self.rows])

    def test_check(self):
        en = "%d gizmos plonked"
        self.assertEqual(R.sorts(code(en), en), ["v"])
        self.assertEqual(R.check(code(en), en, "%d {гаджет|гаджети|гаджетів} плонкнуто"), [])
        self.assertTrue(R.check(code(en), en, "{гаджет|гаджети|гаджетів} плонкнуто %d"))
        self.assertTrue(R.check(code(en), en, "гаджети плонкнуто"))

    def test_build(self):
        local = Path(self.dir.name) / "local"
        M.review(self.rows, local)
        text = next(iter(sorted(local.glob("review_*.txt")))).read_text(encoding="utf-8")
        self.assertIn(code("Wobbly gizmo"), text)
        K.write_data(M, [K.lua_entry("T", code("Wobbly gizmo"), "Хиткий гаджет")], "9.9.9", Path(self.dir.name) / "out")
        out = (Path(self.dir.name) / "out" / "text01.lua").read_text(encoding="utf-8")
        self.assertIn(f'T["{code("Wobbly gizmo")}"] = "Хиткий гаджет"', out)


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_ShortestPathForever.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, ShortestPathForever$")
        listed = [x.strip() for x in toc.split("\n") if x.strip().endswith(".lua")]
        self.assertEqual(sorted(listed), sorted(p.relative_to(MOD).as_posix() for p in MOD.rglob("*.lua")))
        self.assertEqual([f for f in listed if f.startswith("data/")],
                         [f"data/text{n:02d}.lua" for n in range(1, M.FILES + 1)])

    def test_dock_words(self):
        """Lesson 42 again: a dock's stop and lift words in Data/Transports.lua are rows (dock_words), and Docks.lua reads
        exactly the keys spf_rules.DOCK_WORDS keeps (its STOPS, LIFTS, SITES): a new lift word kept in one only fails."""
        src = (MOD / "Docks.lua").read_text(encoding="utf-8")
        lua = set()
        for name in ("STOPS", "LIFTS", "SITES"):
            m = re.search(r"(?m)^local " + name + r" = \{(.*?)\}", src, re.S)
            self.assertIsNotNone(m, name)
            lua |= set(re.findall(r'\["(Code\.[0-9a-f]{8})"\]', m.group(1)))
        self.assertEqual(lua, R.DOCK_WORDS)
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.addon = addon(tmp.name)
        data = self.addon / S.DOCKS
        data.parent.mkdir(parents=True, exist_ok=True)
        data.write_text('ns.Docks[1] = { site = "Wobble Vale, south lift", name = "Top" }\n'
                        'ns.Docks[2] = { site = "Gizmo lift", name = "Gizmo Post" }\n', encoding="utf-8")
        got = {en for en, _, _ in S.dock_words(data)}
        self.assertEqual(got, {"south lift", "Top", "%s lift", "Gizmo Post"})
        rows = {r[1] for r in S.source(self.addon)[0]}
        self.assertTrue({"south lift", "Top", "%s lift"} <= rows)
        self.assertNotIn("Gizmo Post", rows)          # a place: the zone route's, never a row (lesson 9)

    def test_place_words(self):
        """Lesson 110 again: the addon's own words for a place (PlaceLabel's, a goal's LABEL) stand in a game name's slot
        ("Walk to %s"), which asks the sources only: each is in Docks.lua's OWN and has our text."""
        try:
            root = Path(str(S.addon_dir()))
        except (SystemExit, OSError) as e:
            raise unittest.SkipTest(f"not here: {e}")
        steps = (root / "Journey" / "JourneySteps.lua").read_text(encoding="utf-8")
        body = re.search(r"(?ms)^function ns\.PlaceLabel\(.*?^end", steps)
        self.assertIsNotNone(body, "PlaceLabel moved: find where a step's place is named now")
        words = set(re.findall(r'L\["([^"%]+)"\]', body.group(0)))
        for p in sorted((root / "Journey").glob("*.lua")):
            text = p.read_text(encoding="utf-8")
            for name in set(re.findall(r"\blabel\b[^=\n]*= *([A-Z]{3,})\b", text)):
                m = re.search(r"(?m)^local ([A-Z, ]*\b" + name + r"\b[A-Z, ]*) = (.*)$", text)
                self.assertIsNotNone(m, f"{p.name}: {name}")
                at = [x.strip() for x in m.group(1).split(",")].index(name)
                words.add(re.findall(r'L\["([^"]+)"\]', m.group(2))[at])
        self.assertGreaterEqual(len(words), 2, "the start and the corpse at least")
        src = (MOD / "Docks.lua").read_text(encoding="utf-8")
        own = set(re.findall(r"Code\.[0-9a-f]{8}", re.search(r"(?m)^local OWN = \{.*\}", src).group(0)))
        self.assertEqual({code(w) for w in words}, own)
        data = "".join(p.read_text(encoding="utf-8") for p in (MOD / "data").glob("*.lua"))
        for key in own:
            self.assertIn(f'T["{key}"]', data)

    def test_data_holds_hashes_only(self):
        for p in (MOD / "data").glob("*.lua"):
            for line in p.read_text(encoding="utf-8").split("\n"):
                if re.match(r"[TS]\[", line):
                    self.assertRegex(line, r'^[TS]\["Code\.[0-9a-f]{8}"\] = "')


if __name__ == "__main__":
    unittest.main()
