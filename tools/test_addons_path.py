"""Checks read pinned copies of the other addons, not the live game (docs/LESSONS7.md lesson 58).

* No tools/ file but addons_path.py names the game's AddOns folder: each reads the addons through it.
* addons_dir() prefers $UADD_ADDONS_DIR, then the pin, then the live game; the pin is found from a git worktree
  and from the pre-push hook's temp copy (its objects alternates point at the main checkout).
* An addon newer in the game than the pin is a line of information (pin_addons.status/note), never a failure.
"""
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import addons_path as AP  # noqa: E402
import pin_addons as P  # noqa: E402

GAME_PATH = "_forever_" + r"[/\\]+Interface[/\\]+AddOns"


def toc(folder, version):
    folder.mkdir(parents=True, exist_ok=True)
    (folder / (folder.name + ".toc")).write_text(f"## Interface: 11508\n## Version: {version}\n", encoding="utf-8")
    (folder / "Core.lua").write_text("local x = 1\n", encoding="utf-8")


class OnlyTheHelper(unittest.TestCase):
    def test_no_other_tool_names_the_game_folder(self):
        import re
        pat = re.compile(GAME_PATH, re.I)
        bad = [str(p.relative_to(HERE)) for p in sorted(HERE.rglob("*.py"))
               if ".cache" not in p.parts and p.name != "addons_path.py"
               and pat.search(p.read_text(encoding="utf-8", errors="replace"))]
        self.assertEqual(bad, [], "read the addons through tools/addons_path.py (addons_dir or live_dir)")

    def test_the_helper_names_it(self):
        import re
        self.assertTrue(any(re.search(GAME_PATH, d) for d in AP.LIVE_DIRS))


class Order(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.addCleanup(__import__("shutil").rmtree, self.tmp, True)
        self.repo, self.live = self.tmp / "repo", self.tmp / "live"
        (self.repo / ".git").mkdir(parents=True)
        self.live.mkdir()
        for p in (mock.patch.object(AP, "REPO", self.repo), mock.patch.object(AP, "LIVE_DIRS", [str(self.live)]),
                  mock.patch.object(AP, "_noted", [1]), mock.patch.dict(os.environ, {}, clear=False)):
            p.start()
            self.addCleanup(p.stop)
        os.environ.pop("UADD_ADDONS_DIR", None)

    def test_env_then_pin_then_live(self):
        self.assertEqual(AP.addons_dir(), str(self.live))
        (self.repo / AP.PIN).mkdir(parents=True)
        self.assertEqual(Path(AP.addons_dir()), self.repo / AP.PIN)
        os.environ["UADD_ADDONS_DIR"] = str(self.tmp / "env")
        self.assertEqual(AP.addons_dir(), str(self.tmp / "env"))
        self.assertEqual(AP.live_dir(), str(self.live))

    def test_pin_found_from_the_hooks_temp_copy(self):
        main = self.tmp / "main"
        (main / ".git" / "objects").mkdir(parents=True)
        (main / AP.PIN).mkdir(parents=True)
        info = self.repo / ".git" / "objects" / "info"
        info.mkdir(parents=True)
        (info / "alternates").write_text(str(main / ".git" / "objects") + "\n", encoding="utf-8")
        self.assertEqual(AP.pin_dir().resolve(), (main / AP.PIN).resolve())
        self.assertEqual(AP.own_pin_dir().resolve(), (main / AP.PIN).resolve())

    def test_pin_found_from_a_worktree(self):
        main = self.tmp / "main"
        wt = main / ".git" / "worktrees" / "w"
        wt.mkdir(parents=True)
        (wt / "commondir").write_text("../..\n", encoding="utf-8")
        (main / AP.PIN).mkdir(parents=True)
        (self.repo / ".git").rmdir()
        (self.repo / ".git").write_text(f"gitdir: {wt}\n", encoding="utf-8")
        self.assertEqual(AP.pin_dir().resolve(), (main / AP.PIN).resolve())

    def test_game_newer_than_pin_is_a_note(self):
        toc(self.live / "Foo", "1.0")
        P.main(["--only", "Foo"])
        self.assertEqual(P.status(), [])
        self.assertEqual(P.note(), [])
        toc(self.live / "Foo", "1.1")
        self.assertEqual(P.status(), ["Foo: 1.0 -> 1.1"])
        self.assertEqual(len(P.note()), 1)
        self.assertIn("game vs pin: 1 addon(s) updated", "\n".join(P.game_note()))
        self.assertEqual(P.game_note("/some/dir"), [])        # --addons: no game part
        pinned = self.repo / AP.PIN / "Foo" / "Foo.toc"
        self.assertIn("1.0", pinned.read_text(encoding="utf-8"))   # the pin is untouched until pinned again

    def test_suite_folders_are_pinned(self):
        """Lesson 81: a full pin takes every game folder that matches a SUITES pattern (EllesmereUI's sub-addons)."""
        toc(self.live / "EllesmereUIWobble", "9.9")
        toc(self.live / "SomethingElse", "1.0")
        with mock.patch.object(P, "pin_one", wraps=P.pin_one) as one:
            P.main([])
        asked = {c.args[0] for c in one.call_args_list}
        self.assertIn("EllesmereUIWobble", asked)
        self.assertNotIn("SomethingElse", asked)
        self.assertTrue((self.repo / AP.PIN / "EllesmereUIWobble" / "EllesmereUIWobble.toc").is_file())

    def test_a_folder_pinned_by_hand_is_taken_again(self):
        """A full pin refreshes a folder that only --only ever pinned (AtlasLoot's parts stayed old, 2026-12-23)."""
        toc(self.live / "PartOfASuite", "1.0")
        P.main(["--only", "PartOfASuite"])
        toc(self.live / "PartOfASuite", "1.1")
        P.main([])
        self.assertEqual(P.status(names=["PartOfASuite"]), [])


class SuitesPinned(unittest.TestCase):
    """Lesson 81: a tool that globs addon folders by a name pattern ("EllesmereUI*") has that pattern in
    pin_addons.SUITES, so a full pin copies every folder it reads (the pin missed 22 EllesmereUI folders once)."""

    def test_every_folder_glob_is_a_suite(self):
        import re
        pat = re.compile(r"""\.glob\(\s*["']([A-Z][A-Za-z0-9_]*\*)["']""")
        found = {}
        for p in sorted(HERE.glob("*.py")):
            if p.name.startswith("test_"):
                continue
            for g in pat.findall(p.read_text(encoding="utf-8", errors="replace")):
                if not g.startswith("UADD"):           # our own module folders in the repo, not addons
                    found.setdefault(g, p.name)
        missing = {g: f for g, f in found.items() if g not in P.SUITES}
        self.assertEqual(missing, {}, "add the pattern to SUITES in tools/pin_addons.py")
        self.assertIn("EllesmereUI*", found)


if __name__ == "__main__":
    unittest.main()
