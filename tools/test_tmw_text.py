"""tools/make_tmw_text.py (with tools/key_text.py): the checks, STAY keys, the data files, and no English of
TellMeWhen in the module. Made-up English only; tests that read the pinned TellMeWhen skip when it is missing."""
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
sys.path.insert(0, str(TOOLS))
import drift_tmw as D  # noqa: E402
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import make_tmw_text as M  # noqa: E402
import tmw_rules as R  # noqa: E402
import tmw_source as S  # noqa: E402

MOD = ROOT / "UADD_TellMeWhen"


def find_addon():
    try:
        a = S.addon_dir()
    except Exception:
        return None
    return a if (Path(a) / S.LOCALE).is_file() else None


ADDON = find_addon()


class Checks(unittest.TestCase):
    def test_trailing_space_stays(self):
        self.assertTrue(M.check("L.x", "Wobbly gizmo ", "Хиткий гвинтик"))
        self.assertEqual(M.check("L.x", "Wobbly gizmo ", "Хиткий гвинтик "), [])

    def test_leading_space_stays(self):
        self.assertTrue(M.check("L.x", " Wobbly gizmo", "Хиткий гвинтик"))
        self.assertEqual(M.check("L.x", " Wobbly gizmo", " Хиткий гвинтик"), [])

    def test_colour_codes_stay(self):
        self.assertTrue(M.check("L.x", "|cffffd200Wobbly|r gizmo", "Хиткий |cffffd200гвинтик|r"))
        self.assertTrue(M.check("L.x", "Wobbly |cffffd200gizmo|r", "Хиткий гвинтик"))
        self.assertEqual(M.check("L.x", "|cffffd200Wobbly|r gizmo", "|cffffd200Хиткий|r гвинтик"), [])

    def test_slots_must_match(self):
        self.assertTrue(M.check("L.x", "Wobbly %d gizmo", "Хиткий гвинтик"))
        self.assertTrue(M.check("L.x", "Wobbly %d gizmo", "Хиткий %s гвинтик"))
        self.assertEqual(M.check("L.x", "Wobbly %d gizmo", "Хиткий %d гвинтик"), [])

    def test_stay_keys_are_left_out(self):
        for key in list(R.STAY) + [p + "X" for p in R.STAY_PREFIX]:
            self.assertFalse(R.keep(key, "Wobbly gizmo")[0], key)
        self.assertTrue(R.keep("SOME_KEY", "Wobbly gizmo")[0])
        self.assertFalse(R.keep("SOME_KEY", "%s")[0])

    def test_batches(self):
        rows = [("L.%08x" % i, "Wobbly gizmo " * 3, 1, [], "KEY_%d" % i) for i in range(R.MAX_KEYS * 2 + 5)]
        sizes = {}
        for _, _, b, *_ in R.split(rows):
            sizes[b] = sizes.get(b, 0) + 1
        self.assertEqual(sorted(sizes), [1, 2, 3])
        self.assertTrue(all(n <= R.MAX_KEYS for n in sizes.values()), sizes)
        big = [("L.%08x" % i, "word " * 1000, 1, [], "K%d" % i) for i in range(7)]
        self.assertTrue(all(sum(1 for r in R.split(big) if r[2] == b) <= 2 for b in range(1, 9)))


class Build(unittest.TestCase):
    ROWS = [("L.8d54e40a", "Wobbly gizmo ", 1, [], "A"), ("L.00000001", "Wobbly gizmo", 1, [], "B"),
            ("L.00000002", "Plain gizmo", 1, [], "C"), ("L.00000003", "Bent gizmo ", 1, [], "D")]
    UAS = {"L.8d54e40a": "Хиткий гвинтик ", "L.00000001": "Хиткий гвинтик", "L.00000003": "Зігнутий"}

    def test_build_keeps_good_and_is_stable(self):
        with tempfile.TemporaryDirectory() as d:
            out = []
            for i, (key, en, *_) in enumerate(self.ROWS, 1):
                out += K.block(M.SPEC, i, key, en, self.UAS.get(key, ""))
            (Path(d) / "review_01.txt").write_text("\n".join(out), encoding="utf-8")
            K.review(M.SPEC, [(k, en, b, [("by key", 0)], n) for k, en, b, _, n in self.ROWS], d)
            entries, res = K.build(M.SPEC, self.ROWS, None, d)
            text = "\n".join(entries)
            self.assertIn('T["L.00000001"] = "Хиткий гвинтик"', text)
            self.assertIn('T["L.00000003"] = "Зігнутий "', text)    # a lost edge space comes back (lesson 80)
            self.assertEqual(res["left"], 1)
            K.write_data(M.SPEC, entries, "0", Path(d) / "a", files=2)
            entries2, _ = K.build(M.SPEC, self.ROWS, None, d)
            K.write_data(M.SPEC, entries2, "0", Path(d) / "b", files=2)
            for n in ("text01.lua", "text02.lua"):
                self.assertEqual((Path(d) / "a" / n).read_bytes(), (Path(d) / "b" / n).read_bytes())

    def test_drift_extract_shape(self):
        if not ADDON:
            self.skipTest("TellMeWhen is not pinned")
        rows = D.extract(ADDON)
        self.assertTrue(rows)
        for kind, key, en, where in rows[:50]:
            self.assertEqual(kind, "L")
            self.assertRegex(key, r"^L\.[0-9a-f]{8}$")
            self.assertTrue(en and where)


class Files(unittest.TestCase):
    def test_data_files_hold_hashes_only(self):
        for p in (MOD / "data").glob("text*.lua"):
            for line in p.read_text(encoding="utf-8").split("\n"):
                if re.match(r"[TS]\[", line):
                    self.assertRegex(line, r'^[TS]\["L\.[0-9a-f]{8}"\] = ')

    def test_all_data_files_exist(self):
        for n in range(1, M.FILES + 1):
            self.assertTrue((MOD / "data" / f"text{n:02d}.lua").is_file(), n)

    def test_toc_lists_every_data_file(self):
        toc = next(iter(MOD.glob("*.toc")), None)
        if toc is None:
            self.skipTest("no TOC yet (module agent)")
        text = toc.read_text(encoding="utf-8")
        if "TODO" + "(new_module)" in text:
            self.skipTest("the module agent has not filled the TOC yet")
        for n in range(1, M.FILES + 1):
            self.assertIn(f"data/text{n:02d}.lua", text)


@unittest.skipUnless(ADDON, "TellMeWhen is not pinned")
class Installed(unittest.TestCase):
    rows, why = S.source(ADDON) if ADDON else ([], {})

    def locale_keys(self):
        return {k for k, *_ in S.read_locale(Path(ADDON) / S.LOCALE)}

    def test_rule_keys_are_real(self):
        keys = self.locale_keys()
        static = (Path(ADDON) / S.STATIC).read_text(encoding="utf-8", errors="replace")
        for k in list(R.STAY) + list(R.STATIC) + list(R.STATIC_CONCAT) + list(R.STATIC_OTHER):
            # a few keys exist only in StaticFormats.lua (it sets them at load)
            self.assertTrue(k in keys or f'"{k}"' in static, k)

    def test_stay_keys_are_no_rows(self):
        notes = {n.split(";")[0] for *_, n in self.rows}
        for k in notes:
            self.assertEqual(R.stay_reason(k), "", k)

    def test_static_letters_match_staticformats(self):
        real = S.static_formats(ADDON)
        for k, letters in R.STATIC.items():
            if k in real and real[k][1] == "format":
                self.assertEqual(letters, real[k][0], k)

    def test_batches_fit(self):
        sizes, words = {}, {}
        for _, en, b, *_ in self.rows:
            sizes[b] = sizes.get(b, 0) + 1
            words[b] = words.get(b, 0) + len(en.split())
        self.assertTrue(all(n <= R.MAX_KEYS for n in sizes.values()), sizes)
        self.assertTrue(all(n <= R.MAX_WORDS + 400 for n in words.values()), words)

    def test_module_has_no_english_of_tellmewhen(self):
        ens = {en for _, en, *_ in self.rows if len(en) > 12}
        for p in sorted(MOD.rglob("*.lua")):
            for m in re.finditer(r'"((?:[^"\\]|\\.)*)"', p.read_text(encoding="utf-8")):
                self.assertNotIn(m.group(1), ens, f"{p.name}: TellMeWhen's English")


if __name__ == "__main__":
    unittest.main()
