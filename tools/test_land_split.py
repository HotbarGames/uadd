"""tools/land_split.py through tools/land.py: a landing takes its own lines of a shared file, leaves another session's
lines in the working tree (never touched), and refuses a split it is unsure of until the session confirms it.

The synthetic tests use tools/test_land.py's throwaway repo and bare origin. The replay test splits real shared files
of wave B (2026-12: FitCraft landed while three more modules' lines were in the same files) and wants the bytes
FitCraft's landing commit really had. Lesson 65.

python3 -m unittest tools.test_land_split
"""
import subprocess
import sys
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOLS))
import land_split  # noqa: E402
from test_land import FILES, LandRepo  # noqa: E402

README = "Translated: Alpha and Charlie.\nVersion 1.\n"
MIXED = {"install.bat": FILES["install.bat"].replace("UADD_C\"", "UADD_C UADD_Bee UADD_Delta\""),
         "tools/drift_sources.py": FILES["tools/drift_sources.py"].replace(
             "}", '    "UADD_Bee": 3,\n    "UADD_Delta": 4,\n}'),
         "README.md": "Translated: Alpha, Charlie, Bee Thing and Delta Tool.\nVersion 1.\n\n"
                      "## Bee Thing\nIt counts bees.\n\n## Delta Tool\nIt draws deltas.\n"}
WANT = {"install.bat": FILES["install.bat"].replace("UADD_C\"", "UADD_C UADD_Bee\""),
        "tools/drift_sources.py": FILES["tools/drift_sources.py"].replace("}", '    "UADD_Bee": 3,\n}'),
        "README.md": "Translated: Alpha, Charlie and Bee Thing.\nVersion 1.\n\n## Bee Thing\nIt counts bees.\n"}
SHARED = sorted(MIXED)


class Split(LandRepo):
    def setUp(self):
        super().setUp()
        self.put("README.md", README)
        self.git("add", "--", "README.md")
        self.git("commit", "-q", "-m", "readme")
        self.git("push", "-q", "origin", "main")
        self.hook('[ "$UADD_LAND_LOCK_HELD" = 1 ] || exit 1')
        self.start = self.head()
        for mod, title in (("UADD_Bee", "Bee Thing"), ("UADD_Delta", "Delta Tool")):   # two sessions' new modules
            self.put(f"{mod}/{mod}.toc", f"## Title: UADD - {title}\n")
            self.put(f"{mod}/x.lua", "-- x\n")
        for rel, text in MIXED.items():
            self.put(rel, text)

    def blob(self, rev, rel):
        r = subprocess.run(["git", "-C", str(self.root), "show", f"{rev}:{rel}"], capture_output=True, check=True)
        return r.stdout.decode("utf-8")

    def at_head(self, rel):
        """HEAD's file as the working file it stands for, where git's eol filter (core.autocrlf) dropped the CRs."""
        text = self.blob("HEAD", rel)
        return text.replace("\n", "\r\n") if "\r" in FILES.get(rel, "") and "\r" not in self.blob(self.start, rel) \
            else text

    def working(self):
        return {rel: (self.root / rel).read_bytes().decode("utf-8") for rel in SHARED}

    def test_lands_own_lines_and_leaves_the_others_in_the_working_tree(self):
        rc, out = self.land("UADD_Bee", *SHARED)
        self.assertEqual(rc, 0, out)
        self.assertEqual(self.head("origin/main"), self.head())
        for rel in SHARED:
            self.assertEqual(self.at_head(rel), WANT[rel], rel)
        shown = out.split("split: README.md:")[1].split("split:")[0].split("What lands:")[1]   # shown per split
        self.assertIn("+## Bee Thing", shown)
        self.assertNotIn("Delta", shown)
        self.assertEqual(self.working(), MIXED, "the working tree was touched")
        self.assertEqual(self.git("diff", "--cached", "--name-only"), "", "the real index does not follow HEAD")
        status = self.git("status", "--porcelain").split("\n")
        self.assertEqual(sorted(x for x in status if x), sorted([" M " + r for r in SHARED] + ["?? UADD_Delta/"]))
        self.assertEqual(len(self.ran), 1)
        self.assertEqual({r: self.ran[0]["files"][r] for r in SHARED},          # read_text: \r\n reads as \n
                         {r: t.replace("\r\n", "\n") for r, t in WANT.items()}, "the precheck saw another tree")
        # the next session lands against the new HEAD: nothing else is left, so its files go in whole
        rc, out = self.land("UADD_Delta", *SHARED)
        self.assertEqual(rc, 0, out)
        self.assertNotIn("split:", out)
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_a_staged_other_module_still_splits(self):          # a failed push's reset --soft, or git add
        self.git("add", "--", "UADD_Delta")
        rc, out = self.land("UADD_Bee", *SHARED)
        self.assertEqual(rc, 0, out)
        self.assertIn("split: README.md: lines of UADD_Delta stay", out)
        for rel in SHARED:
            self.assertEqual(self.at_head(rel), WANT[rel], rel)

    def test_a_tracked_module_with_changes_warns_and_lands_whole(self):   # another session's update run
        self.put("UADD_C/c.lua", "-- c2, an update's\n")
        self.put("README.md", README.replace("Version 1.", "Version 1. UADD_C has new words."))
        rc, out = self.land("README.md")
        self.assertEqual(rc, 0, out)
        self.assertIn("warning: README.md: changed lines name UADD_C", out)
        self.assertIn("+Version 1. UADD_C has new words.", out)
        self.assertEqual(self.at_head("README.md"), README.replace("Version 1.", "Version 1. UADD_C has new words."))

    def test_flagged_split_refuses_until_confirmed(self):
        self.put("README.md", MIXED["README.md"].replace("Version 1.", "Version 2."))   # names no module
        rc, out = self.land("UADD_Bee", *SHARED)
        self.assert_refused(rc, out, "README.md: FLAGGED", "Version 2.", "--ok PATH", "+It draws deltas.")
        self.assert_refused(*self.land("UADD_Bee", *SHARED, "--ok", "README.md", "--ok", "install.bat"),
                            "--ok install.bat: not a flagged file")
        rc, out = self.land("UADD_Bee", *SHARED, "--ok", "README.md")
        self.assertEqual(rc, 0, out)
        self.assertEqual(self.at_head("README.md"), WANT["README.md"].replace("Version 1.", "Version 2."))
        self.assertIn("Delta Tool", (self.root / "README.md").read_text(encoding="utf-8"))

    def test_as_gives_the_file_as_it_lands(self):
        mine = self.tmp / "readme.mine"
        mine.write_bytes(b"Translated: Alpha, Charlie and the Bee.\n")
        rc, out = self.land("UADD_Bee", *SHARED, "--as", f"README.md={mine}", "--drop-ok", "README.md")
        self.assertEqual(rc, 0, out)
        self.assertEqual(self.at_head("README.md"), "Translated: Alpha, Charlie and the Bee.\n")
        self.assertEqual(self.at_head("install.bat"), WANT["install.bat"])
        self.start = self.head()
        self.assert_refused(*self.land("UADD_Delta", "--as", f"UADD_A/a.lua={mine}"),
                            "--as UADD_A/a.lua: not a file this landing changes")

    def test_no_other_session_no_split(self):
        rc, out = self.land("UADD_Bee", "UADD_Delta", *SHARED)
        self.assertEqual(rc, 0, out)
        self.assertNotIn("split:", out)
        self.assertEqual({r: self.at_head(r) for r in SHARED}, MIXED)


REPO = TOOLS.parent
FCR = "9f2fc567be8cd9c09f824f15ee0cc03baf9b45ff"           # FitCraft, landed first of wave B
LAST = "3c73acfdf704a449dc8081f2008883962dfbacb5"          # wave B's last landing: all four modules' lines
WAVE_B = [("UADD_FlightPathFitness", "Flight Path Fitness", "fpf", "FPFSupport"),
          ("UADD_WoWFitness", "WoW Fitness", "wfit", "WoWFitness"),
          ("UADD_WoWForeverFitness", "WoW Forever Fitness", "wff", "WoWForeverFitness")]
EXACT = {"install.bat": False, "tools/drift_sources.py": False, "tools/word_allow.py": False, "CLAUDE.md": False,
         "docs/curseforge-description.md": False, "UADD/UADD.toc": True}        # file: flagged?


class Replay(unittest.TestCase):
    def show(self, rev, rel):
        r = subprocess.run(["git", "-C", str(REPO), "show", f"{rev}:{rel}"], capture_output=True, check=False)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout.decode("utf-8")

    def test_wave_b_fitcraft_split_is_exact(self):
        for rev in (FCR, LAST):
            if subprocess.run(["git", "-C", str(REPO), "cat-file", "-e", rev + "^{commit}"],
                              capture_output=True, check=False).returncode:
                self.skipTest(f"NOT CHECKED: commit {rev[:8]} is not in this clone (shallow?)")
        own = [land_split.Names("UADD_FitCraft", {"UADD_FitCraft", "FitCraft", "fcr"})]
        others = [land_split.Names(f, {f, f[5:], *ids}) for f, *ids in WAVE_B]
        for rel, flag in EXACT.items():
            unsure = []
            got = land_split.split(self.show(FCR + "^", rel), self.show(LAST, rel), own, others, unsure, rel)
            self.assertEqual(got, self.show(FCR, rel), rel)
            self.assertEqual(bool(unsure), flag, (rel, unsure))
            self.assertNotEqual(got, self.show(LAST, rel), rel + ": nothing was split")


if __name__ == "__main__":
    unittest.main()
