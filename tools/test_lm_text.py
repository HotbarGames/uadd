"""tools/make_lm_text.py, tools/lm_source.py and tools/lm_rules.py (with tools/key_text.py): which texts are rows, the
checks, a build from made-up review lines, and what UADD_LeatrixMaps's files hold. Made-up English only."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_lm as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_lm_text as M  # noqa: E402
import lm_rules as R  # noqa: E402
import lm_source as S  # noqa: E402

MOD = ROOT / "UADD_LeatrixMaps"
CODE = '''local f = CreateFrame("Frame", "Leatrix_MapsGizmo")
f.title:SetText("Wobbly gizmo")
f.count:SetText(("%d gizmos plonked"):format(3))
f.key:SetText("wobbly_key")
'''


def code(en):
    return "Code." + H.djb2(en)


def addon(folder):
    a = Path(folder) / S.FOLDER
    for rel, text in ((S.TOC, "## Version: 9.9.9\nCode.lua\nWhatsNew.lua\n"), ("Code.lua", CODE),
                      ("WhatsNew.lua", 'f:SetText("Newer wobbly gizmo")\n')):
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


class Rules(unittest.TestCase):
    def test_ranges(self):
        last = 0
        for a, b, why in R.EXCLUDE:
            self.assertTrue(last < a <= b and why, (a, b))
            last = b
        nums = {n for n, _ in R.BATCHES}
        self.assertEqual(R.AREAS[0][0], 1)
        for (a, b, n, what), nxt in zip(R.AREAS, R.AREAS[1:] + [None]):
            self.assertTrue(a <= b and n in nums and what, (a, b))
            if nxt:
                self.assertEqual(nxt[0], b + 1, "areas leave no gap")
        self.assertEqual(sorted(nums), list(range(1, len(R.BATCHES) + 1)))
        self.assertTrue(all(what for _, what in R.BATCHES))
        self.assertEqual(R.batch_of(R.ICONS, 1), 2, "the map pin words go with batch 2")

    def test_tables(self):
        for table in (R.STAY, R.SORTS, R.TOKENS, R.GAME, R.NOTES, R.CAPS):
            for key in table:
                self.assertRegex(key, r"^Code\.[0-9a-f]{8}$")
        self.assertTrue(all(R.STAY.values()), "each STAY key says why")
        self.assertFalse(set(R.STAY) & set(R.SORTS))
        self.assertFalse(set(R.STAY) & R.GAME, "a key is either ours-kept-English or a game name")
        self.assertFalse(set(R.CAPS) & (set(R.STAY) | R.GAME), "caps only on our rows")
        for letters in R.SORTS.values():
            self.assertRegex(letters, r"^[vfntu]+$")
        for px, what in R.CAPS.values():
            self.assertTrue(px > 0 and what)

    def test_keep(self):
        self.assertEqual(R.keep(code("Gizmo7"), "Gizmo7"), (False, "machine word"))
        self.assertEqual(R.keep(code("wobblyGizmo"), "wobblyGizmo"), (False, "machine word"))
        self.assertEqual(R.keep(code("SHIFT-"), "SHIFT-"), (False, "machine word"))
        self.assertEqual(R.keep(code("see www.gizmo.org"), "see www.gizmo.org"), (False, "web address"))
        self.assertEqual(R.keep(code("/ltm"), "/ltm"), (False, "command or key"))
        self.assertTrue(R.keep(code("/ltm wobble - Wobble it."), "/ltm wobble - Wobble it.", "Print")[0],
                        "a help line of the player's command is ours")
        self.assertEqual(R.keep(code("Wobbly gizmo"), "Wobbly gizmo", "LibStub"), (False, "machine use"))
        self.assertTrue(R.keep(code("Wobbly gizmo"), "Wobbly gizmo", "MakeCB")[0])
        self.assertEqual(R.keep(code("wobble"), "wobble", "L"), (False, "machine word"))
        self.assertTrue(R.keep(code("explored"), "explored", "L")[0], "a glued lower-case word in WORDS is shown")
        token = next(iter(R.TOKENS))
        self.assertEqual(R.keep(token, "Gizmo", "")[1], "machine word")
        self.assertTrue(R.keep(token, "Gizmo", "L")[0], "a token inside L[...] is shown")
        self.assertEqual(R.keep(next(iter(R.GAME)), "Gizmo Vale", "L"), (False, "game name"))
        self.assertEqual(R.keep(next(iter(R.STAY)), "Gizmo", "L"), (False, "stays English"))

    def test_caps(self):
        self.assertEqual(R.cap_of(code("Wobble the gizmo"), "MakeCB", "Wobble the gizmo"), (172, "checkbox caption"))
        self.assertIsNone(R.cap_of(code("Wobbles the gizmo."), "MakeCB", "Wobbles the gizmo."), "a tip wraps")
        self.assertIsNone(R.cap_of(code("Gizmo"), "Print", "Gizmo"))
        self.assertIsNone(R.cap_of(code("Plonk"), "CreateButton", "Plonk")[0], "a button: label + 20")
        key = next(iter(R.CAPS))
        self.assertEqual(R.cap_of(key, "L", "Gizmo"), R.CAPS[key])
        self.addCleanup(R.CAP.pop, code("Plonk"), None)
        self.addCleanup(R.CAP.pop, code("Gizmo"), None)
        R.CAP[code("Plonk")] = (None, "button")
        R.CAP[code("Gizmo")] = (130, "row")
        self.assertTrue(R.check(code("Plonk"), "Plonk", "Плонкнути гаджет"))
        self.assertEqual(R.check(code("Plonk"), "Plonk", "Плонк"), [])
        self.assertEqual(R.check(code("Gizmo"), "Gizmo", "Гаджет вобблі"), [])      # 13 letters <= 130 / 6.5
        self.assertTrue(R.check(code("Gizmo"), "Gizmo", "Гаджет вобблі плонкнутий дуже"))
        self.assertIn("width: at most 130 px (row)", R.note(code("Gizmo"), "f.lua", 1, ""))

    def test_check(self):
        en = "Wobble|n|nPlonk"
        self.assertTrue(R.check(code(en), en, "Вобл плонк"), "line breaks kept")
        self.assertEqual(R.check(code(en), en, "Вобл|n|nПлонк"), [])
        self.assertTrue(R.check(next(iter(R.GAME)), "Gizmo Vale", "Долина гаджетів"), "never a game name")


class Pin(unittest.TestCase):
    """Against the pinned Leatrix Maps (tools/pin_addons.py --only Leatrix_Maps): the rules still fit it."""

    @classmethod
    def setUpClass(cls):
        cls.pin = ROOT / "local" / "addons-pinned" / S.FOLDER
        if not (cls.pin / S.TOC).is_file():
            raise unittest.SkipTest("no pinned Leatrix Maps (tools/pin_addons.py --only Leatrix_Maps)")
        cls.rows, cls.why = S.source(cls.pin)
        cls.keys = {r[0] for r in cls.rows}

    def test_version(self):
        self.assertEqual(S.version(self.pin), R.PIN, "Leatrix Maps moved: check lm_rules EXCLUDE, AREAS, STAY, GAME "
                                                     "again, then set PIN")

    def test_every_l_word_judged(self):
        """Each L[...] lookup outside the left-out ranges is a row or left out by a named rule (lesson 42)."""
        named = {"stays English", "game name", "machine word", "machine use", "no words", "format piece",
                 "command or key", "empty", "line left out", "news"}
        for f in (S.MAIN, S.ICONS):
            for line, en in S.l_keys(self.pin / f):
                key, kept, reason = S.judge(f, en, line, "", "L")
                self.assertTrue(kept and key in self.keys or not kept and reason in named, (f, line, key, reason))

    def test_tables_match_the_pin(self):
        seen = set()
        for f in S.files(self.pin):
            seen |= {"Code." + H.djb2(en) for _, en in S.l_keys(self.pin / f)}
            seen |= {"Code." + H.djb2(en) for en, *_ in S.literals(self.pin / f)}
        self.assertFalse(R.GAME - seen, "a game name gone from the pin: drop it from GAME")
        self.assertFalse(set(R.STAY) - seen, "a STAY key gone from the pin")
        self.assertFalse(set(R.CAPS) - self.keys, "a capped key is not a row")
        self.assertFalse(self.keys & (set(R.STAY) | R.GAME))

    def test_known_rows(self):
        # the tip about towers (matched exactly as the addon has it; 1.60.39 fixed its typo), the lock reason and
        # its last word, the hover word, the reload piece, the map pin words
        for h in ("9c313ecd", "82e06e01", "0e32c72b", "d41bae88", "d5292878", "e64b614e", "fff0be98", "0d3ad9d1"):
            self.assertIn("Code." + h, self.keys)
        self.assertLessEqual(len({r[2] for r in self.rows}), len(R.BATCHES))
        for r in self.rows:
            self.assertLessEqual(sum(x[2] == r[2] for x in self.rows), R.MAX_BATCH)

    def test_review(self):
        """Rows with a Ukrainian pass the check; empty ones are only counted (stage 4 fills them)."""
        rev = K.read_all(M.LOCAL) if M.LOCAL.is_dir() else {}
        if not rev:
            self.skipTest("no local/lm/review_NN.txt yet (make_lm_text.py review)")
        bad, empty = [], 0
        for key, en, *_ in self.rows:
            ua = rev.get(key, ("", ""))[1]
            if not ua.strip():
                empty += 1
            elif R.check(key, en, ua):
                bad.append((key, R.check(key, en, ua)))
        self.assertFalse(bad)
        if empty:
            print(f"\n[lm] {empty} of {len(self.rows)} rows have no Ukrainian yet (expected until stage 4)")


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_LeatrixMaps.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, Leatrix_Maps$")
        listed = [x.strip() for x in toc.split("\n") if x.strip().endswith(".lua")]
        self.assertEqual(sorted(listed), sorted(p.relative_to(MOD).as_posix() for p in MOD.rglob("*.lua")))
        self.assertEqual([f for f in listed if f.startswith("data/")],
                         [f"data/text{n:02d}.lua" for n in range(1, M.FILES + 1)])

    def test_data_holds_hashes_only(self):
        for p in (MOD / "data").glob("*.lua"):
            for line in p.read_text(encoding="utf-8").split("\n"):
                if re.match(r"[TS]\[", line):
                    self.assertRegex(line, r'^[TS]\["Code\.[0-9a-f]{8}"\] = "')


if __name__ == "__main__":
    unittest.main()
