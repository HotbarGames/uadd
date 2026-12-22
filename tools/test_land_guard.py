"""tools/land_guard.py: a stale --as file that drops a line HEAD has is refused, unless --drop-ok PATH.

The real case: commit 1b6fec7 landed a stale UADD/CHANGELOG.md and deleted two lines 4518795 had just added.
Here "another landing" moves HEAD after the --as file was built from the old HEAD.

python3 -m unittest tools.test_land_guard
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_land import LandRepo  # noqa: E402

BASE = "- one\n- two\n"


class LandGuard(LandRepo):

    def setUp(self):
        super().setUp()
        self.put("UADD/CHANGELOG.md", BASE)
        self.git("add", "--", "UADD/CHANGELOG.md")
        self.git("commit", "-q", "-m", "changelog")
        self.git("push", "-q", "origin", "main")
        self.start = self.head()
        self.stale = self.tmp / "changelog.stale"                 # built from HEAD above: "HEAD + my line"
        self.stale.write_bytes((BASE + "- mine\n").encode())
        self.put("UADD/CHANGELOG.md", BASE + "- theirs\n")        # another landing moved HEAD meanwhile
        self.git("add", "--", "UADD/CHANGELOG.md")
        self.git("commit", "-q", "-m", "other landing")
        self.git("push", "-q", "origin", "main")
        self.start = self.head()
        self.put("UADD/CHANGELOG.md", BASE + "- theirs\n- wip\n")   # the session's working file differs from HEAD

    def test_stale_file_that_drops_a_head_line_is_refused(self):
        rc, out = self.land("UADD/CHANGELOG.md", "--as", f"UADD/CHANGELOG.md={self.stale}")
        self.assert_refused(rc, out, "UADD/CHANGELOG.md: the --as file drops 1 line(s)", "- theirs",
                            "--drop-ok UADD/CHANGELOG.md")

    def test_pure_addition_passes(self):
        fresh = self.tmp / "changelog.fresh"
        fresh.write_bytes(b"- one\n- two\n- theirs\n- mine\n")
        rc, out = self.land("UADD/CHANGELOG.md", "--as", f"UADD/CHANGELOG.md={fresh}")
        self.assertEqual(rc, 0, out)
        self.assertEqual(self.git("show", "HEAD:UADD/CHANGELOG.md"), "- one\n- two\n- theirs\n- mine\n")

    def test_a_changed_line_counts_as_a_drop(self):
        edit = self.tmp / "changelog.edit"
        edit.write_bytes(b"- one\n- TWO\n- theirs\n")
        rc, out = self.land("UADD/CHANGELOG.md", "--as", f"UADD/CHANGELOG.md={edit}")
        self.assert_refused(rc, out, "drops 1 line(s)", "- two")

    def test_drop_ok_lets_the_drop_through(self):
        rc, out = self.land("UADD/CHANGELOG.md", "--as", f"UADD/CHANGELOG.md={self.stale}",
                            "--drop-ok", "UADD/CHANGELOG.md")
        self.assertEqual(rc, 0, out)
        self.assertEqual(self.git("show", "HEAD:UADD/CHANGELOG.md"), BASE + "- mine\n")

    def test_drop_ok_that_drops_nothing_is_refused(self):
        fresh = self.tmp / "changelog.fresh"
        fresh.write_bytes(b"- one\n- two\n- theirs\n- mine\n")
        rc, out = self.land("UADD/CHANGELOG.md", "--as", f"UADD/CHANGELOG.md={fresh}",
                            "--drop-ok", "UADD/CHANGELOG.md")
        self.assert_refused(rc, out, "--drop-ok UADD/CHANGELOG.md: its --as file drops no HEAD line")


if __name__ == "__main__":
    unittest.main()
