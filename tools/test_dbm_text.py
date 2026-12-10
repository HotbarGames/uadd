"""tools/make_dbm_text.py, tools/dbm_source.py and tools/dbm_rules.py (with tools/key_text.py): which texts are rows, the
shown form of two-level templates, the slot sorts, the Russian hint lines, a build from made-up review lines, and what
UADD_DBM's files hold. Made-up English and made-up Russian only (Deadly Boss Mods is all rights reserved)."""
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
import drift_dbm as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_code_text as C  # noqa: E402
import make_dbm_text as M  # noqa: E402
import dbm_rules as R  # noqa: E402
import dbm_source as S  # noqa: E402

MOD = ROOT / "UADD_DBM"
FILES = {
    "DBM-Core/DBM-Core.toc": "## Version: 9.9.9\nlocalization.en.lua\nlocalization.ru.lua [AllowLoadGameType gizmo]\n"
                             "DBM-Core.lua\nmodules/UpdateReminder.lua\n",
    "DBM-Core/localization.en.lua": '''local L = DBM_CORE_L
L.GIZMO_READY = "Wobbly gizmo"
L.GIZMO_COUNT = "%d gizmos plonked"
L.GIZMO_UNREAD = "Never read gizmo"
L.AUTO_ANNOUNCE_TEXTS = {
    target = "%s on >%%s<",
}
L.AUTO_TIMER_OPTIONS = {
    cd = "Plonk bar for $spell:%s",
}
L.AUTO_YELL_ANNOUNCE_TEXT = {
    yell = "%s on gizmo",
}
if GetLocale() == "gizmo" then
    L.GIZMO_READY = "Gated gizmo"
end
''',
    "DBM-Core/localization.ru.lua": 'local L = DBM_CORE_L\nL.GIZMO_READY = "Шаткий гаджет"\n',
    "DBM-Core/DBM-Core.lua": '''local L = DBM_CORE_L
DBM:AddMsg(L.GIZMO_READY)
frame.count:SetText(L.GIZMO_COUNT:format(3))
local warn, opt = L.AUTO_ANNOUNCE_TEXTS, L.AUTO_TIMER_OPTIONS
SendChatMessage(L.AUTO_YELL_ANNOUNCE_TEXT.yell:format(name))
frame.title:SetText("Plonky panel")
frame.key:SetText("wobbly_key")
DBM:AddMsg("Glued gizmo of " .. name)
''',
    "DBM-Core/modules/UpdateReminder.lua": 'f:SetText("Newer wobbly gizmo")\n',
    "DBM-GUI/DBM-GUI.toc": "localization.en.lua\nDBM-GUI.lua\n",
    "DBM-GUI/localization.en.lua": 'local L = DBM_GUI_L\nL.TabGizmo = "Gizmo tab"\n',
    "DBM-GUI/DBM-GUI.lua": 'local L = DBM_GUI_L\npanel:CreateCheckButton(L.TabGizmo)\n',
}


def code(en):
    return "Code." + H.djb2(en)


def addon(folder):
    for rel, text in FILES.items():
        p = Path(folder) / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text, encoding="utf-8")
    return Path(folder) / S.FOLDER


class Text(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.addon = addon(self.dir.name)
        self.rows, self.why = S.source(self.addon)
        self.en = {r[1] for r in self.rows}

    def test_rows(self):
        for en in ("Wobbly gizmo", "%d gizmos plonked", "Plonky panel", "Gizmo tab"):
            self.assertIn(en, self.en)
        for en, why in (("Never read gizmo", "no file reads it"), ("Gated gizmo", "set only inside a gate"),
                        ("Newer wobbly gizmo", "its update reminder stays English (lesson 43)"),
                        ("%s on gizmo", "a yell: sent to other players"), ("wobbly_key", "a key"),
                        ("Glued gizmo of ", "a piece glued to a name in code")):
            self.assertNotIn(en, self.en, why)
        self.assertEqual(S.version(self.addon), "9.9.9")
        for key, text, batch, places, _ in self.rows:
            self.assertEqual(key, code(text))
            self.assertIn(batch, [b[0] for b in R.BATCHES])
            self.assertTrue(places)
        self.assertEqual([r[1] for r in D.extract(self.addon)], [r[0] for r in self.rows])

    def test_shown_form(self):
        self.assertIn("%s on %s", self.en, "two-level: %%s read as %s, the >< marks dropped")
        self.assertIn("Plonk bar for %s", self.en, "$spell:%s is drawn as a spell link in that slot")
        self.assertEqual(R.sorts(code("%s on %s"), "%s on %s"), ["n", "f"])
        self.assertEqual(R.sorts(code("Plonk bar for %s"), "Plonk bar for %s"), ["n"])
        self.assertEqual(R.shown("L.AUTO_TIMER_OPTIONS.cd", "Plonk bar for $spell:12345"), "Plonk bar for %s")

    def test_check(self):
        en = "%d gizmos plonked"
        self.assertEqual(R.sorts(code(en), en), ["v"])
        self.assertEqual(R.check(code(en), en, "%d гаджетів плонкнуто"), [])
        self.assertTrue(R.check(code(en), en, "гаджети плонкнуто"), "a slot lost")

    def test_review_hints_and_build(self):
        local = Path(self.dir.name) / "local"
        M.review(self.rows, local, hints=S.ru_hints(self.addon))
        text = "\n".join(p.read_text(encoding="utf-8") for p in sorted(local.glob("review_*.txt")))
        lines = text.split("\n")
        i = next(n for n, x in enumerate(lines) if f"[{code('Wobbly gizmo')}]" in x)
        self.assertEqual(lines[i - 1], "# ru: Шаткий гаджет", "the hint goes just before its header")
        self.assertEqual(text.count("# ru: "), 1, "only rows whose path the Russian has")
        M.add_hints(local, S.ru_hints(self.addon))
        self.assertEqual("\n".join(p.read_text(encoding="utf-8") for p in sorted(local.glob("review_*.txt"))), text,
                         "a second pass adds no second hint")
        draft = local / "draft_01.txt"
        draft.write_text("\n".join(lines[i - 1:i + 2]) + "\nUA: Хиткий гаджет\n", encoding="utf-8")
        with redirect_stdout(io.StringIO()):
            self.assertEqual(C.check_file(M, self.rows, draft, True), (1, 0, 0), "the hint line keeps the key")
        K.write_data(M, [K.lua_entry("T", code("Wobbly gizmo"), "Хиткий гаджет")], "9.9.9", Path(self.dir.name) / "out")
        out = (Path(self.dir.name) / "out" / "text01.lua").read_text(encoding="utf-8")
        self.assertIn(f'T["{code("Wobbly gizmo")}"] = "Хиткий гаджет"', out)


class Files(unittest.TestCase):
    def test_toc(self):
        toc = (MOD / "UADD_DBM.toc").read_text(encoding="utf-8")
        self.assertRegex(toc, r"(?m)^## OptionalDeps: UALLF, ClassicUA, DBM-Core$")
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
