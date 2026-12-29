"""tools/make_ofa_text.py, tools/ofa_source.py and tools/ofa_rules.py (with tools/key_text.py): which texts are rows,
the checks, the derived rows, a build from made-up review lines, and what UADD_OneForAll's code never does. Made-up
English only (OneForAll is GPL-3.0-or-later, but the tests need no real text)."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import addons_path as AP  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import ofa_rules as R  # noqa: E402
import ofa_source as S  # noqa: E402
import make_ofa_text as M  # noqa: E402

MOD = ROOT / "UADD_OneForAll"
DE = '''local T = {
  -- Gizmo panel
  ["Wobbly gizmo"] = "x",
  ["Total gizmos"] = "x",
  ["Gizmo supplies vendors sell these:"] = "x",
  -- LNum sentences
  ["Bites for %s damage."] = "x",
  -- Marks
  ["R (raid quest)"] = "x",
}
'''
PETS = '''local P = { { desc = "Bites for 12 damage.", why = "Odd gizmo pet." },
  { why = "Wobbly gizmo cat; teaches Gizmo Bite 4 and Plonk 2." }, { why = "Gizmo 2 cat; teaches Plonk 3." } }
'''
CODE = '''local f = CreateFrame("Frame", "OneForAllGizmo")
f.title:SetText("Shown gizmo")
f.where:SetText("Gizmo Keeper — Gizmo Vale")
f.tail:SetText(". Try the gizmo")
f.key:SetText("wobbly_key")
'''
SKILL = '''local function tile(i, s) end
tile(1, L["Total gizmos"])
'''


def code(en):
    return "Code." + H.djb2(en)


def addon(folder):
    a = Path(folder) / "OneForAll"
    for rel, text in (("OneForAll.toc", "## Version: 9.9.9\n"), ("Locales/deDE.lua", DE),
                      ("Data/HunterPets.lua", PETS), ("Gizmo.lua", CODE), ("UI/SkillUpUI.lua", SKILL)):
        p = a / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding="utf-8")
    return a


class Source(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.rows, self.why = S.source(addon(self.dir.name))
        self.en = {r[1] for r in self.rows}

    def tearDown(self):
        self.dir.cleanup()

    def test_lnum_key(self):
        self.assertEqual(S.lnum_key("Bites for 12 damage."), "Bites for %s damage.")
        self.assertEqual(S.lnum_key("Lasts 1.5."), "Lasts %s.")
        self.assertEqual(S.lnum_key("50% more"), "%s%% more")

    def test_rows(self):
        for en in ("Wobbly gizmo", "Total gizmos", "Bites for %s damage.", "Odd gizmo pet.", "Shown gizmo"):
            self.assertIn(en, self.en)
        for en in ("R (raid quest)", "Gizmo Keeper — Gizmo Vale", ". Try the gizmo", "wobbly_key"):
            self.assertNotIn(en, self.en)
        self.assertIn("Bites for %s damage.", R.NUMBERED)
        self.assertEqual(R.sorts(code("Bites for %s damage."), "Bites for %s damage."), ["v"])

    def test_teach_key(self):
        # a sentence naming what a beast teaches (lesson 50): each ability and its rank a slot, as Rares.lua builds it
        two = "Wobbly gizmo cat; teaches %s %s and %s %s."
        self.assertEqual(S.teach_key("Wobbly gizmo cat; teaches Gizmo Bite 4 and Plonk 2."), (two, "nvnv"))
        self.assertIn(two, self.en)
        self.assertEqual(R.TEACH.get(two), "nvnv")
        self.assertEqual(R.sorts(code(two), two), ["n", "v", "n", "v"])
        for odd in ("Gizmo 2 cat; teaches Plonk 3.", "Gizmo cat; teaches Plonk 3", "Gizmo cat; teaches plonk 3.",
                    "Gizmo cat; teaches Plonk.", "Gizmo; teaches A 1 and B 2 and C 3 and D 4.", "Gizmo cat."):
            self.assertIsNone(S.teach_key(odd), odd)
        self.assertNotIn("Gizmo %s cat; teaches %s %s.", self.en)

    def test_keys_are_hashes_and_batched(self):
        for key, en, b, places, _ in self.rows:
            self.assertEqual(key, code(en))
            self.assertGreaterEqual(b, 1)
            self.assertTrue(places)
        self.assertEqual([b for b, _ in R.batches()], sorted({r[2] for r in self.rows}))

    def test_derived(self):
        self.assertEqual(S.DERIVED.get("TOTAL GIZMOS"), (code("Total gizmos"), "upper"))
        self.assertIn("Trade supplies vendors sell these (in every big city).", S.DERIVED)
        self.assertEqual(M.derive("Усього штук", "upper"), "УСЬОГО ШТУК")
        self.assertIsNone(M.derive("%d {штука|штуки|штук}", "upper"))
        self.assertEqual(M.derive("Продають це:", "colon"), "Продають це.")
        self.assertIsNone(M.derive("Продають це", "colon"))


class Rules(unittest.TestCase):
    def test_keep(self):
        self.assertFalse(R.keep("R (raid quest)")[0])
        self.assertFalse(R.keep("x")[0])
        self.assertFalse(R.keep("wobbly_key", "code")[0])
        self.assertFalse(R.keep("/ofa", "code")[0])
        self.assertTrue(R.keep("Wobbly gizmo", "code")[0])

    def test_check(self):
        k = code("Wobbly gizmo")
        self.assertEqual(R.check(k, "Wobbly gizmo", "Хитка штука"), [])
        self.assertTrue(R.check(k, "Wobbly gizmo", "Хитка — штука"))
        self.assertTrue(R.check(k, "Wobbly gizmo", "Хитка {штука|штуки|штук}"))
        self.assertTrue(R.check(code("GIZMO"), "GIZMO", "Штука"))
        self.assertTrue(R.check(k, "Wobbly gizmo", "Хитка\nштука"))
        n = "%d gizmos"
        self.assertEqual(R.check(code(n), n, "%d {штука|штуки|штук}"), [])


class Build(unittest.TestCase):
    def test_round_trip(self):
        with tempfile.TemporaryDirectory() as d:
            a = addon(d)
            review, out = Path(d) / "review", Path(d) / "data"
            review.mkdir()
            out.mkdir()
            rows, _ = M.source(a)
            M.review(rows, review)
            files = sorted(review.glob("review_*.txt"))
            self.assertTrue(files)
            for p in files:
                text = p.read_text(encoding="utf-8")
                text = re.sub(r"(?m)^UA:[ \t]*$", "UA: Хитка штука", text)
                p.write_text(text, encoding="utf-8")
            res = M.build(a, review, out)
            self.assertGreater(res["done"], 0)
            data = "".join(p.read_text(encoding="utf-8") for p in sorted(out.glob("text*.lua")))
            self.assertIn(code("Wobbly gizmo"), data)
            self.assertIn(code("TOTAL GIZMOS"), data)          # derived in capitals
            self.assertIn("ХИТКА ШТУКА", data)
            self.assertNotIn("Wobbly gizmo", data)              # no English in the data
            self.assertIn("ns.OFA", data)


def module_code():
    return {p.name: p.read_text(encoding="utf-8") for p in sorted(MOD.glob("*.lua"))}


class Guards(unittest.TestCase):
    """What UADD_OneForAll's code never does (OneForAll-design.md, the never-change list)."""
    BAD = {
        "addon messages": r"SendAddonMessage",
        "its saved data written": r"OneForAll(?:Char)?DB\s*(?:\.[\w.]+|\[[^\]]+\])\s*=[^=]",
        "its L or metatables": r"FLT\.L\b|setmetatable(?!\s*\(\s*\{)",      # on a new table of ours only
        "a hook on a game or name API": r"hooksecurefunc\s*\(\s*[\"']?(?:C_Item|C_Spell|C_Map|GetTradeSkillLine|"
                                        r"UnitName|LNum|Name)\b|hooksecurefunc\s*\(\s*(?:C_Item|C_Spell|C_Map|FLT|F)\s*,"
                                        r"\s*[\"'](?:LNum|Name)",
        "a game global written": r"_G\s*\[[^\]]+\]\s*=[^=]|BINDING_NAME\w*\s*=[^=]",
        "a chat wrap": r"AddMessage\s*=|setprinthandler",
        "a frame-kind hook": r"hooksecurefunc\s*\(\s*[\"'](?:CreateFrame|CreateFontString)",
    }

    def test_files_listed(self):
        self.assertEqual(set(module_code()), {"Words.lua", "Joined.lua", "Routed.lua", "Glued.lua", "Chars.lua", "Tames.lua", "Pets.lua",
                                                "Trained.lua", "Extras.lua", "Rares.lua", "Readers.lua", "Books.lua", "Gear.lua", "Bis.lua", "PlayerTip.lua", "Sets.lua", "Reals.lua", "Fit.lua", "CardWait.lua", "FlightRoom.lua", "Feed.lua", "ButtonRoom.lua", "Cards.lua", "CapsRoom.lua", "Caps.lua", "Born.lua", "Screen.lua", "Menus.lua", "Chat.lua",
                                                "Family.lua", "Later.lua", "SetWords.lua", "Language.lua", "Module.lua", "SelfTest.lua"})
        toc = (MOD / "UADD_OneForAll.toc").read_text(encoding="utf-8")
        for name in module_code():
            self.assertIn(name, toc)
        self.assertIn("## OptionalDeps: UALLF, ClassicUA, OneForAll", toc)

    def test_never(self):
        for name, text in module_code().items():
            body = "\n".join(line.split("--", 1)[0] for line in text.split("\n"))
            for why, rx in self.BAD.items():
                self.assertIsNone(re.search(rx, body), f"{name}: {why}")

    def test_guard_finds_planted(self):
        for planted in ('SendAddonMessage("x")', "OneForAllDB.language = 1", 'hooksecurefunc(C_Item, "GetItemInfo", f)',
                        '_G["X"] = 1', "f.AddMessage = g", 'hooksecurefunc("CreateFrame", f)', "setmetatable(t, m)"):
            self.assertTrue(any(re.search(rx, planted) for rx in self.BAD.values()), planted)
        self.assertFalse(re.search(self.BAD["its L or metatables"], 'setmetatable({}, { __mode = "k" })'))

    def test_game_names_through_routes(self):
        words = module_code()["Words.lua"]
        self.assertIn("UADD.UALL and UADD.UALL.Zone", words)
        self.assertNotRegex(words, r"UADD\.(?:Zone|Npc|Item|Text|Spell)\b")

    def test_language_gate(self):
        mod = module_code()["Module.lua"]
        self.assertRegex(mod, r'ofaEnglish = OfaLanguage\(\) == "enUS"')
        self.assertIn("ofaEnglish and db ~= nil", mod)


class RareRowWidth(unittest.TestCase):
    """Hunter Pets > Rare Tames: each rare's row of ours ("<name>  <family>, рів. <n>, шв. <x>") on one line of its
    300-wide name box (owner's shot 2026-11-29: «рівень», «швидкість» wrapped). Measured with PIL in the client's
    Cyrillic Friz Quadrata at 12 (GameFontNormal), names from ClassicUA, our words from the module's data and code.
    The owner saw the box wrap near 286 of these units, so the bound keeps a margin. Skips when a file is missing."""
    BOUND = 280
    ADDONS = Path(AP.addons_dir())

    def test_rows_fit(self):
        try:
            from PIL import ImageFont
            font = ImageFont.truetype(str(self.ADDONS / "DialogueUI/Fonts/frizqt___cyr.ttf"), 12)
            pets = (self.ADDONS / "OneForAll/Data/HunterPets.lua").read_text(encoding="utf-8")
            npc = (self.ADDONS / "ClassicUA/entries/classic/npc.lua").read_text(encoding="utf-8")
            ui = (self.ADDONS / "UALLF/UI.lua").read_text(encoding="utf-8")       # the Text route's family words
        except (ImportError, OSError) as e:
            self.skipTest(f"not here: {e}")
        data = "".join(p.read_text(encoding="utf-8") for p in sorted((MOD / "data").glob("text*.lua")))
        ours = dict(re.findall(r'^T\["(Code\.[0-9a-f]+)"\] = "((?:[^"\\]|\\.)*)"$', data, re.M))
        text = {}
        for en, uk in re.findall(r'^\s*\["([A-Z][A-Za-z ]+)"\] = "([^"]+)",', ui, re.M):
            text.setdefault(code(en), uk)
        ours = {**ours, **text}                            # the Text route first (Tames.lua Fam), then ours
        ids = dict(re.findall(r'\["(level %s|speed %s)"\] = "([a-z_.]+)"', module_code()["Tames.lua"]))
        gloss = (ROOT / "UADD/glossary/addons.lua").read_text(encoding="utf-8")   # Tames.lua's short words
        short = {en: re.search(r'id = "' + re.escape(i) + r'", en = "[^"]*", uk = "([^"]+)"', gloss).group(1) + " %s"
                 for en, i in ids.items()}
        self.assertEqual(set(short), {"level %s", "speed %s"})
        elite = re.search(r'id = "npc.rank_tag_elite", en = "elite", uk = "([^"]+)"',
                          (ROOT / "UADD/glossary/game.lua").read_text(encoding="utf-8")).group(1)
        rares = pets[pets.index("FLT.PET_RARES"):]
        rares = rares[:rares.index("\n}")]
        rows = re.findall(r'\{name="([^"]+)", level="([^"]+)".*?npcID=(\d+).*?family="([^"]+)"(.*?)\}', rares)
        self.assertGreater(len(rows), 20)
        worst = []
        for name, lvl, nid, fam, rest in rows:
            m = re.search(r"\[" + nid + r'\] = \{ "([^"]+)"', npc)
            if not m or code(fam) not in ours:
                continue                                   # stays English
            sp = re.search(r"speed=([\d.]+)", rest)
            lv = short["level %s"] % lvl.replace("(elite)", f"({elite})")
            uk = f"{m.group(1)}  {ours[code(fam)]}, {lv}" + (f", {short['speed %s'] % ('%g' % float(sp.group(1)))}"
                                                            if sp else "")
            worst.append((font.getlength(uk), uk))
        self.assertGreater(len(worst), 20)
        self.assertLessEqual(max(worst)[0], self.BOUND, max(worst)[1])


if __name__ == "__main__":
    unittest.main()
