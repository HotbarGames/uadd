"""Tests for the texts tools/coverage_list.py keeps from run to run (coverage_cache.texts_stamp): on the real pinned addons,
the key holds every repo file a read of them uses, and a dropped word is still found when the texts are the kept ones.
A missing pin is a named skip (lesson 63). python3 -m unittest tools.test_coverage_texts
"""
import json
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import coverage_cache as CC  # noqa: E402
import coverage_list as CL  # noqa: E402
import coverage_src as SRC  # noqa: E402
import hashtext  # noqa: E402

READS = """
import json, sys
sys.path.insert(0, sys.argv[1])
seen = []
sys.addaudithook(lambda e, a: seen.append(str(a[0])) if e == "open" else None)
import coverage_src as S
n = len(S.addon_items(S.addons_root() / sys.argv[2]))
seen += [m.__file__ for m in list(sys.modules.values()) if getattr(m, "__file__", None)]
print(json.dumps([n, seen]))
"""


class TextsKey(unittest.TestCase):
    """coverage_cache.texts_stamp: an addon folder's texts are read again only when what reads them changes."""

    def read(self, folder):
        """(texts, the repo files a real read of the folder opens or imports), in a fresh process."""
        r = subprocess.run([sys.executable, "-B", "-c", READS, str(HERE), folder], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr[-800:])
        n, seen = json.loads(r.stdout)
        root = SRC.addons_root().resolve()
        paths = {Path(p).resolve() for p in seen if p.endswith((".py", ".lua", ".json", ".xml", ".toc", ".txt"))}
        return n, {p for p in paths if CC.REPO in p.parents and root not in p.parents}

    def held(self, folder):
        got = []
        with mock.patch.object(CC, "_content", lambda h, ps: got.extend(ps)):
            CC.texts_digest(folder)
        return {Path(p).resolve() for p in got}

    def test_the_key_holds_every_file_a_real_read_uses(self):
        for folder in ("BugSack", "BetterBlizzFrames"):
            if not (SRC.addons_root() / folder).is_dir():
                self.skipTest(folder + " is not installed")
            n, used = self.read(folder)
            self.assertGreater(n, 5)
            self.assertGreater(len(used), 3)
            # imported with coverage_src, but not for this folder: another folder's own reader; and what comes in only
            # through a test_*.py some module borrows a check from (no key holds those: tool_deps)
            idle = set().union(*(self.held(f) for f in SRC.EDITIONS if f != folder))
            tests = [p for p in used if p.name.startswith("test_")]
            borrowed = [n for p in tests for g in CC.IMPORTS.findall(p.read_text(encoding="utf-8")) for x in g
                        for n in re.findall(r"\w+", x)]
            idle |= {p.resolve() for p in tests + (CC.tool_deps(borrowed, rules=False) if borrowed else [])}
            self.assertEqual(sorted(p.name for p in used - self.held(folder) - idle), [], "read, but not in the key")

    def test_whose_change_reads_again(self):
        bug, bbf = self.held("BugSack"), self.held("BetterBlizzFrames")
        own = HERE / "coverage_bbf.py"
        self.assertNotIn(own, bug)
        self.assertIn(own, bbf)
        self.assertIn(HERE / "scan_addon.py", bug)
        words = {p.name for p in bug | bbf if re.match(r"make_|.*_rules\.py|coverage_allow|glossary", p.name)}
        self.assertEqual(words, {"bbf_rules.py"})        # BetterBlizzFrames' own reader uses it

    def test_a_changed_scanner_or_addon_is_read_again_and_an_old_answer_is_not_used(self):
        with tempfile.TemporaryDirectory() as d:
            (Path(d) / "Made").mkdir()
            f = Path(d) / "Made" / "a.lua"
            calls = []
            with mock.patch.object(SRC, "addons_root", lambda: Path(d)), \
                    mock.patch.object(SRC, "addon_items", lambda root: calls.append(1) or [("t", None, f.read_text(), "a")]):
                def ask(old):
                    new = {}
                    return CL.addon_texts("Made", old, new)[0][2], new
                f.write_text("one", encoding="utf-8")
                text, kept = ask({})
                self.assertEqual((text, ask(kept)[0], len(calls)), ("one", "one", 1))
                f.write_text("other", encoding="utf-8")
                self.assertEqual((ask(kept)[0], len(calls)), ("other", 2))
                f.write_text("one", encoding="utf-8")
                with mock.patch.object(CC, "texts_digest", lambda folder: "another scanner"):
                    self.assertEqual((ask(kept)[0], len(calls)), ("one", 3))

    def test_a_dropped_word_is_found_in_the_kept_texts(self):
        mod = "UADD_BugSack"
        addons, kept = SRC.module_addons()[mod], {}
        if not (SRC.addons_root() / addons[0]).is_dir():
            self.skipTest("NOT CHECKED: %s not in %s" % (addons[0], SRC.addons_root()))
        rows = CL.judge_all(mod, addons, [], new=kept)
        r = next(r for r in rows if r[4] == "OURS" and r[5] == "hash" and not SRC.is_game_name(r[2]))
        files = {k: v.replace(hashtext.djb2(r[2]), "zzzzzzzz") for k, v in CL.our_files(mod).items()}
        with mock.patch.object(SRC, "addon_items", side_effect=AssertionError("the kept texts were not used")):
            self.assertEqual(CL.judge_all(mod, addons, [], old=kept, new={}), rows)
            with mock.patch.object(CL, "our_files", lambda m, rev=None: files):
                got = CL.judge_all(mod, addons, [], old=kept, new={})
        self.assertEqual([x[4] for x in got if x[2] == r[2] and x[0] == r[0] and x[1] == r[1]], ["GAP"])


if __name__ == "__main__":
    unittest.main()
