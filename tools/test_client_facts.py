"""The harness's font model must match what the real client recorded (docs/LESSONS4.md, lesson 44).

UADD/Probe.lua records font facts once per session in the game (UADD_DB.health.probe); the owner only logs
in. Here each recorded fact must equal what the harness assumes (FACTS in tools/harness/client_facts.py).
With no probe recorded yet, that test skips with a message. Self-tests prove a probe that disagrees fails
and one that agrees passes. A harness test loads UADD, fires login, and wants the probe saved, no error; another
has a stand-in addon re-font GameTooltipText at login and wants the client's facts still (lesson 74). A probe from
an older UADD (no objectWhen mark) whose only mismatches are those object facts skips, named.

python3 -m unittest tools.test_client_facts
"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
HARNESS = os.path.join(HERE, "harness")
sys.path.insert(0, HERE)
sys.path.insert(0, HARNESS)
import client_facts  # noqa: E402

AGREE = {name: assumed for name, (assumed, _note) in client_facts.FACTS.items()}
AGREE.update({"widthObject": 36, "widthFriz": 36, "widthCyr": 36, "build": 11508, "at": 1, "objectWhen": "load"})

# The facts read on GameTooltipText itself. UADD/Probe.lua reads them at file load, before any addon's login code,
# and marks such a probe objectWhen = "load" (docs/LESSONS9.md lesson 74: a UI addon re-fonted the object at login).
OBJECT_FACTS = ("objectPath", "objectReportsLatin", "fsPath", "fsReportsLatin")


def verdict(probe):
    """(skip note or None, [mismatch]). A probe without the load mark whose only mismatches are object facts may
    show another addon's font, not the client's: a named skip. Any other mismatch, or any on a marked probe: fails."""
    bad = client_facts.mismatches(probe)
    if bad and probe.get("objectWhen") != "load" and all(m.split(":")[0] in OBJECT_FACTS for m in bad):
        return ("lesson 74: this probe read GameTooltipText after other addons' login code (an older UADD), so its "
                "object facts may show another addon's font, not the client's: %s. Log in once with this UADD "
                "installed, then out" % ", ".join(m.split(":")[0] for m in bad)), bad
    return None, bad


class RealClient(unittest.TestCase):
    def test_recorded_facts_match_the_harness(self):
        probe = client_facts.latest_probe()
        if probe is None:
            self.skipTest("no font probe in the game's SavedVariables yet: log in once with UADD on, then out")
        skip, bad = verdict(probe)
        if skip:
            self.skipTest(skip)
        self.assertEqual(bad, [], "\n" + "\n".join(bad))


class SelfTest(unittest.TestCase):
    def test_agreeing_probe_passes(self):
        self.assertEqual(client_facts.mismatches(AGREE), [])

    def test_disagreeing_probe_fails(self):
        probe = dict(AGREE, keepsFileOverObject=not AGREE["keepsFileOverObject"])
        bad = client_facts.mismatches(probe)
        self.assertEqual(len(bad), 1)
        want = AGREE["keepsFileOverObject"]
        self.assertIn("the client says %r, the harness assumes %r: fix the harness model" % (not want, want), bad[0])

    def test_info_only_and_missing_facts_are_not_compared(self):
        probe = dict(AGREE, widthCyr=99)
        del probe["objectPath"]
        self.assertEqual(client_facts.mismatches(probe), [])

    def test_unmarked_probe_with_only_object_mismatches_skips_named(self):
        cyr = "fonts\\frizqt___cyr.ttf"
        probe = dict(AGREE, objectPath=cyr, fsPath=cyr, objectReportsLatin=False, fsReportsLatin=False)
        del probe["objectWhen"]
        skip, bad = verdict(probe)
        self.assertEqual(len(bad), 4)
        self.assertIn("lesson 74", skip or "")

    def test_marked_probe_or_other_mismatch_still_fails(self):
        cyr = "fonts\\frizqt___cyr.ttf"
        marked = dict(AGREE, objectPath=cyr)                       # read at load: a real client change
        self.assertEqual(verdict(marked)[0], None)
        self.assertEqual(len(verdict(marked)[1]), 1)
        mixed = dict(AGREE, objectPath=cyr, nilKeepsFile=False)
        del mixed["objectWhen"]
        self.assertEqual(verdict(mixed)[0], None)
        self.assertEqual(len(verdict(mixed)[1]), 2)

    def test_classicua_setup_has_its_own_object_facts(self):
        cua = client_facts.CUA_FONT
        on = dict(AGREE, objectPath=cua, fsPath=cua, cuaFonts=True)
        self.assertEqual(client_facts.mismatches(on), [])
        self.assertEqual(len(client_facts.mismatches(dict(on, cuaFonts=False))), 2)        # marked plain: Blizzard's
        self.assertEqual(len(client_facts.mismatches(dict(AGREE, cuaFonts=True))), 2)      # marked ClassicUA: its file
        self.assertEqual(len(client_facts.mismatches(dict(on, fsPath=AGREE["fsPath"]))), 1)
        old = dict(on)
        del old["cuaFonts"]                                    # an older UADD: setup read from objectPath
        self.assertEqual(client_facts.mismatches(old), [])
        self.assertEqual(len(client_facts.mismatches(dict(old, fsPath=AGREE["fsPath"]))), 1)

    def test_newest_probe_wins(self):
        import tempfile
        old = 'UADD_DB = { ["health"] = { ["probe"] = { ["at"] = 5, ["nilKeepsFile"] = false } } }\n'
        new = 'UADD_DB = { ["health"] = { ["probe"] = { ["at"] = 9, ["nilKeepsFile"] = true } } }\n'
        with tempfile.TemporaryDirectory() as d:
            paths = []
            for i, text in enumerate((new, old, "not lua {")):
                p = os.path.join(d, "UADD%d.lua" % i)
                with open(p, "w", encoding="utf-8") as f:
                    f.write(text)
                paths.append(p)
            self.assertEqual(client_facts.latest_probe(paths)["at"], 9)


# A UI addon that re-fonts the game's tooltip font object in its PLAYER_LOGIN handler (lesson 74), as one did on
# the owner's client: the family's own file becomes the Cyrillic one.
REFONT_AT_LOGIN = r'''
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function() GameTooltipText:SetFont("Fonts\\FRIZQT___CYR.TTF", 12, "") end)
'''


class Harness(unittest.TestCase):
    def probe(self, before=None):
        try:
            import loader
            import session
        except ImportError as e:
            self.skipTest("harness not available: %s" % e)
        c = loader.Client([loader.Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
        if before:
            c.lua.execute(before)
        c.start()
        c.lua.execute("HARNESS.pump(200, function() return false end, 0.05)")    # 10 s after login
        probe = c.lua.eval("UADD_DB and UADD_DB.health and UADD_DB.health.probe")
        self.assertIsNotNone(probe, "UADD_DB.health.probe was not saved")
        self.assertEqual(list(c.errors()), [])
        return {k: probe[k] for k in probe}

    def test_object_facts_are_the_clients_not_a_login_refont(self):
        facts = self.probe(REFONT_AT_LOGIN)
        self.assertEqual(facts.get("objectWhen"), "load", facts)
        self.assertEqual(facts.get("objectPathAtLogin"), "fonts\\frizqt___cyr.ttf", facts)   # the re-font happened
        self.assertEqual(client_facts.mismatches(facts), [], facts)

    def test_probe_runs_after_login_without_errors(self):
        facts = self.probe()
        self.assertIn("at", facts)
        self.assertGreaterEqual(len([k for k in facts if k in client_facts.FACTS]), 8, facts)
        self.assertEqual(facts.get("objectWhen"), "load", facts)
        self.assertNotIn("objectPathAtLogin", facts)                 # nobody re-fonted: no late note
        self.assertIs(facts.get("cuaFonts"), False, facts)
        # the harness agrees with itself: its own probe matches FACTS
        self.assertEqual(client_facts.mismatches(facts), [], facts)

    def test_classicua_font_override_reaches_gametooltiptext(self):
        """ClassicUA's override_system_fonts re-fonts Tooltip_Med at its ADDON_LOADED; GameTooltipText inherits it
        (the client's probe, 2026-12-12). The pinned ClassicUA, loaded before UADD as in the client."""
        try:
            import loader
            import session
        except ImportError as e:
            self.skipTest("harness not available: %s" % e)
        d = session.addons_dir()
        if not d or not os.path.isdir(os.path.join(d, "ClassicUA")):
            self.skipTest("ClassicUA is not in the addons folder (python3 tools/pin_addons.py)")
        c = loader.Client([loader.Addon("ClassicUA", os.path.join(d, "ClassicUA"), "Camelot"),
                           loader.Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
        c.start()
        c.lua.execute("HARNESS.pump(200, function() return false end, 0.05)")
        probe = c.lua.eval("UADD_DB and UADD_DB.health and UADD_DB.health.probe")
        self.assertIsNotNone(probe, "UADD_DB.health.probe was not saved")
        ours = [e for e in c.errors() if "AddOns/UADD" in " ".join(str(x) for x in e)]
        self.assertEqual(ours, [])                                  # ClassicUA's own harness load errors aside
        facts = {k: probe[k] for k in probe}
        self.assertIs(facts.get("cuaFonts"), True, facts)
        self.assertEqual(facts.get("objectPath"), client_facts.CUA_FONT, facts)
        self.assertEqual(facts.get("fsPath"), client_facts.CUA_FONT, facts)
        self.assertEqual(client_facts.mismatches(facts), [], facts)


if __name__ == "__main__":
    unittest.main()
