"""tools/make_bw_text.py, tools/bw_source.py, tools/bw_locale.py and tools/bw_rules.py (with tools/key_text.py): which
texts are rows (TOC gates for Forever, locale reads, stay-English paths, keys read by a built name, news), the slot
sorts, the Russian hint lines, the text agents' cycle (draft, check, review fill, build), and what UADD_BigWigs's
files hold. Made-up English and made-up Russian only (BigWigs is all rights reserved)."""
import io
import re
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_bw as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_code_text as C  # noqa: E402
import make_bw_text as M  # noqa: E402
import bw_rules as R  # noqa: E402
import bw_source as S  # noqa: E402

MOD = ROOT / "UADD_BigWigs"
FILES = {
    "BigWigs/BigWigs.toc": "## Version: 9.9.9\nLocales\\enUS.lua\nLocales\\enUS_common.lua\n"
                           "Locales\\ruRU.lua [TextLocale ruRU]\nInit_[Game].lua\nLoader.lua\n"
                           "Gated.lua [AllowLoadGameType classic, standard]\nKept.lua [ExcludeLoadGameType vanilla]\n"
                           "Family.lua [AllowLoadGameType mainline]\nNotFamily.lua [ExcludeLoadGameType mainline]\n"
                           "WhatsNew.lua\n",
    "BigWigs/Locales/enUS.lua": '''local _, addonTbl = ...
local L = addonTbl.API:NewLocale("BigWigs", "enUS")
L.gizmoReady = "Wobbly gizmo"
L.gizmoCount = "%d gizmos plonked"
L.gizmoUnread = "Never read gizmo"
L.gizmoGated = "Gated gizmo"
L.gizmoFamily = "Family gizmo"
L.gizmoNotFamily = "Unfamily gizmo"
L.gizmoNews = "Newer wobbly gizmo"
L.outOfDateGizmo = "Your gizmo is old"
L.green = "Greenish gizmo"
L.pullStartedBy = "Plonk started by %s"
L.theOtherTankDesc = "Gizmo tank now: %s"
L.wardenName = "Warden gizmo"
L.gizmoMidnight = "Midnight gizmo"
L.gizmoAfter = "Gizmo glued after a piece"
L.gizmoField = "Gizmo of a field"
L.gizmoTable = {
    entry = "Tabled gizmo",
}
''',
    "BigWigs/Locales/enUS_common.lua": '''local _, addonTbl = ...
local L = addonTbl.API:NewLocale("BigWigs: Common", "enUS")
L.you = "%s on gizmo"
L.bombs = "Gizmo bombs"
L.wobbling = "Wobbling gizmo"
''',
    "BigWigs/Locales/ruRU.lua": '''local _, addonTbl = ...
local L = addonTbl.API:NewLocale("BigWigs", "ruRU")
if not L then return end
L.gizmoReady = "Шаткий гаджет"
''',
    "BigWigs/Init_Camelot.lua": "print(CL.bombs)\n",
    "BigWigs/Loader.lua": '''local L = BigWigsAPI:GetLocale("BigWigs")
print(L.gizmoReady)
frame.count:SetText(L.gizmoCount:format(3))
frame.title:SetText("Plonky panel")
frame.key:SetText("wobbly_key")
SendChatMessage("Yelled gizmo", "YELL")
frame.x:SetText("Glued gizmo of " .. name)
core:Print(L.pullStartedBy:format(name))
frame.tank:SetText(L.theOtherTankDesc:format(tank or L.none))
local tbl, old = L.gizmoTable, L.outOfDateGizmo
local args = { name = "\\n".. L.gizmoAfter, other = self.L.gizmoField }
''',
    "BigWigs/Gated.lua": "print(L.gizmoGated)\n",
    "BigWigs/Family.lua": "print(L.gizmoFamily)\n",
    "BigWigs/NotFamily.lua": "print(L.gizmoNotFamily)\n",
    "BigWigs/Kept.lua": "print(CL.you)\n",
    "BigWigs/WhatsNew.lua": "f:SetText(L.gizmoNews)\n",
    "BigWigs_Plugins/BigWigs_Plugins.toc": "Bars.lua\n",
    "BigWigs_Plugins/Bars.lua": "bar:SetLabel(L.gizmoCount)\n",
    "BigWigs_Forever/BigWigs_Forever.toc": "Boss.lua\n",
    "BigWigs_Forever/Boss.lua": '''local L = mod:GetLocale()
L.bossName = "Gizmo King"
mod:Message(L.bossName)
mod:Message(CL.bombs)
''',
    # LittleWigs: the parent's files are all gated "standard" (none loads on Forever); LittleWigs_Forever's boss file
    # has its own L (the boss name: a game name, even when the BigWigs locale has the same key) and reads CL.
    "LittleWigs/LittleWigs.toc": "Midnight\\!Locales\\[TextLocale].lua [AllowLoadGameType standard]\n"
                                 "Midnight\\Boss.lua [AllowLoadGameType standard]\n",
    "LittleWigs/Midnight/Boss.lua": "print(L.gizmoMidnight)\n",
    "LittleWigs_Forever/LittleWigs_Forever.toc":
        "!Locales\\[TextLocale].lua [ExcludeLoadGameType standard, classic][AllowLoadGameType camelot]\n"
        "Spire\\Warden.lua [ExcludeLoadGameType standard, classic][AllowLoadGameType camelot]\n"
        "!Options.lua [ExcludeLoadGameType standard, classic][AllowLoadGameType camelot]\n",
    "LittleWigs_Forever/Spire/Warden.lua": '''local mod, CL = BigWigs:NewBoss("Warden gizmo", 229)
local L = mod:SetDefaultLocale({
    wardenName = "Warden gizmo",
})
mod.displayName = L.wardenName
mod:Bar("warmup", 66, CL.wobbling)
''',
    "LittleWigs_Forever/!Options.lua": 'BigWigs:AddColors("Warden gizmo", {})\n',
}


def code(en):
    return "Code." + H.djb2(en)


def addon(folder):
    for rel, text in FILES.items():
        p = Path(folder) / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding="utf-8")
    return Path(folder) / S.FOLDER


def texts(folder):
    return "\n".join(p.read_text(encoding="utf-8") for p in sorted(Path(folder).glob("review_*.txt")))


class Text(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.addon = addon(self.dir.name)
        self.rows, self.why = S.source(self.addon)
        self.en = {r[1] for r in self.rows}

    def test_rows(self):
        for en in ("Wobbly gizmo", "%d gizmos plonked", "Plonky panel", "Plonk started by %s", "Tabled gizmo",
                   "Gizmo bombs", "%s on gizmo", "Greenish gizmo"):
            self.assertIn(en, self.en)
        self.assertIn("Family gizmo", self.en, "Forever loads a file gated for its family, mainline (seen in the game)")
        self.assertIn("Gizmo glued after a piece", self.en, "a read of L glued after a piece (\"\\n\".. L.key) is a read")
        self.assertNotIn("Gizmo of a field", self.en, "x.L.key is another table's field, not the locale")
        for en, why in (("Never read gizmo", "no loaded file reads it"),
                        ("Gated gizmo", "its file is gated off for Forever (AllowLoadGameType)"),
                        ("Unfamily gizmo", "its file is gated off for Forever's family (ExcludeLoadGameType mainline)"),
                        ("Newer wobbly gizmo", "news stays English (lesson 43)"),
                        ("Your gizmo is old", "an update line stays English (STAY_PATHS)"),
                        ("Gizmo tank now: %s", "its slot holds a name or the addon's English none: a half line"),
                        ("Gizmo King", "a Forever boss name is a game name"),
                        ("Yelled gizmo", "a yell: sent to other players"), ("wobbly_key", "a key"),
                        ("Glued gizmo of ", "a piece glued to a name in code")):
            self.assertNotIn(en, self.en, why)
        self.assertEqual(S.toc_files(Path(self.dir.name) / "BigWigs", "BigWigs.toc"),
                         ["Locales/enUS.lua", "Locales/enUS_common.lua", "Locales/ruRU.lua", "Init_Camelot.lua",
                          "Loader.lua", "Kept.lua", "Family.lua", "WhatsNew.lua"])
        self.assertEqual(S.version(self.addon), "9.9.9")
        count = next(r for r in self.rows if r[1] == "%d gizmos plonked")
        self.assertEqual(count[3][0][0], "BigWigs/Loader.lua", "a locale path's place is its first loaded read")
        for key, text, batch, places, _ in self.rows:
            self.assertEqual(key, code(text))
            self.assertIn(batch, [b[0] for b in R.BATCHES])
            self.assertTrue(places)
        self.assertEqual([r[1] for r in D.extract(self.addon)], [r[0] for r in self.rows])

    def test_littlewigs(self):
        root = Path(self.dir.name)
        self.assertEqual(S.toc_files(root / "LittleWigs", "LittleWigs.toc"), [], "LittleWigs loads no file on Forever")
        self.assertEqual(S.toc_files(root / "LittleWigs_Forever", "LittleWigs_Forever.toc"),
                         ["Spire/Warden.lua", "!Options.lua"], "its locale line is another locale's; boss file and options load")
        row = next((r for r in self.rows if r[1] == "Wobbling gizmo"), None)
        self.assertIsNotNone(row, "a CL word a LittleWigs_Forever boss file reads is a row")
        self.assertEqual((row[2], row[3][0][0]), (1, "LittleWigs_Forever/Spire/Warden.lua"))
        self.assertNotIn("Warden gizmo", self.en, "its own L is the boss name: a game name, never a row")
        self.assertNotIn("Midnight gizmo", self.en, "a LittleWigs file gated 'standard' never loads on Forever")

    def test_batches(self):
        self.assertTrue(all(n <= R.MAX_BATCH for n in
                            [sum(1 for r in self.rows if r[2] == b) for b, _ in R.BATCHES]))
        self.assertEqual(next(r[2] for r in self.rows if r[1] == "Gizmo bombs"), 1, "CL words: batch area A1")

    def test_check(self):
        en = "%d gizmos plonked"
        self.assertEqual(R.sorts(code(en), en), ["v"])
        self.assertEqual(R.check(code(en), en, "%d {гаджет|гаджети|гаджетів} плонкнуто"), [])
        self.assertTrue(R.check(code(en), en, "{гаджет|гаджети|гаджетів} плонкнуто %d"), "a plural before its number")
        self.assertTrue(R.check(code(en), en, "гаджети плонкнуто"), "a slot lost")
        self.assertTrue(R.check(code(en), en, "%d |4гаджет:гаджетів; плонкнуто"), "no |4 plural")
        self.assertEqual(R.sorts(code("Plonk started by %s"), "Plonk started by %s"), ["f"])
        self.assertEqual(R.sorts(code("%s on gizmo"), "%s on gizmo"), ["n"])

    def test_cycle(self):
        local = Path(self.dir.name) / "local"
        M.review(self.rows, local, hints=S.ru_hints(self.addon))
        text = texts(local)
        lines = text.split("\n")
        i = next(n for n, x in enumerate(lines) if f"[{code('Wobbly gizmo')}]" in x)
        self.assertEqual(lines[i - 1], "# ru: Шаткий гаджет", "the hint goes just before its header")
        self.assertEqual(text.count("# ru: "), 1, "only rows whose path the Russian has")
        M.add_hints(local, S.ru_hints(self.addon))
        self.assertEqual(texts(local), text, "a second pass adds no second hint")
        j = next(n for n, x in enumerate(lines) if f"[{code('%d gizmos plonked')}]" in x)
        draft = local / "draft_01.txt"
        draft.write_text("\n".join(lines[i - 1:i + 2]) + "\nUA: Хиткий гаджет\n\n"
                         + "\n".join(lines[j:j + 2]) + "\nUA: %d {гаджет|гаджети|гаджетів} плонкнуто\n",
                         encoding="utf-8")
        with redirect_stdout(io.StringIO()):
            self.assertEqual(C.check_file(M, self.rows, draft, True), (2, 0, 0), "the hint line keeps the key")
        _, _, filled, unmatched = M.review(self.rows, local, hints=S.ru_hints(self.addon))
        self.assertEqual((filled, unmatched), (2, []), "review fills empty UAs from the drafts")
        entries, res = K.build(M, self.rows, None, local)
        self.assertEqual((res["done"], res["bad"]), (2, []))
        out = Path(self.dir.name) / "out"
        K.write_data(M, entries, "9.9.9", out)
        self.assertEqual(sorted(p.name for p in out.glob("*.lua")),
                         [f"text{n:02d}.lua" for n in range(1, M.FILES + 1)])
        data = (out / "text01.lua").read_text(encoding="utf-8")
        self.assertIn(f'T["{code("Wobbly gizmo")}"] = "Хиткий гаджет"', data)
        self.assertIn(f'S["{code("%d gizmos plonked")}"] = "v"', data)
        self.assertNotIn("gizmo", data.lower(), "no English in the data")


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_BigWigs.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, BigWigs$")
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
