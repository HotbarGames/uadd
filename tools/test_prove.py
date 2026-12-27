"""The cheap `--prove` runs of the harness flows, run in the push (docs/LESSONS7.md, lesson 63).

A `--prove` run cuts a fix on purpose and wants the flow's step to fail. None of them ran in the push, so a step
could rot into "always passes" unseen. Each one included here is run as `python3 tools/harness/<flow>.py --prove`,
all side by side, so the file costs about the slowest one. A run is a FAIL (with a repro line) when it exits
non-zero, runs past TIMEOUT, or prints no line that shows its cuts ran (EVIDENCE). A "skipped" line is a FAIL when
the pinned addons are there, and a skip "NOT CHECKED" when they are not. Never trust the exit code alone:
flow_whatstraining_objs once printed "skipped: ... nothing to prove" and exited 0.

LEFT_OUT: the proves not run here, each with its time (seconds, one run, 2026-12-01) and why. Run them by hand:
`python3 tools/harness/<flow>.py --prove`.
"""
import os
import re
import subprocess
import sys
import unittest
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import addons_path  # noqa: E402

TIMEOUT = 90   # a prove that needs more than this is slow: move it to LEFT_OUT

# One line of a real run's output that shows the cuts ran (read from the real outputs, 2026-12-01).
PROOF = r"^proof ok\b"
CUTS = r"^\s*(\d+)/\1 cuts break their step"
PASSED = r"^\s*(\d+)/\1 passed"
EVIDENCE = {
    "flow_bagnon": [PROOF, CUTS, PASSED],
    "flow_dialogueui": [PROOF, CUTS, PASSED],
    "flow_bs": [PROOF, CUTS, PASSED],
    "flow_button": [PROOF, CUTS, PASSED],
    "flow_font_sweep": [CUTS],
    "flow_font_chat": [CUTS],
    "flow_att": [PROOF, CUTS, PASSED],
    "flow_safe": [PROOF],
    "flow_core_tipwait": [PROOF],
    "flow_auc_people": [PROOF],
    "flow_all": [PROOF],
    "flow_lost": [PROOF],
    "flow_keyjudge": [PROOF, CUTS, PASSED],
    "flow_tomtom_arrow": [PROOF],
    "flow_wql": [CUTS],
    "flow_whatstraining": [CUTS],
    "flow_whatstraining_objs": [CUTS],
    "flow_gm": [PROOF],
    "flow_mc_reported": [PASSED],
    "flow_mc_hold": [PASSED],
    "flow_mc_glue": [PASSED],
    "flow_spfdots": [CUTS],
    "flow_testwin": [CUTS],
    "flow_testpanel": [CUTS],
    "flow_mc_recipe": [PASSED],
    "flow_openmap_hold": [PROOF],
    "flow_openmap_pills": [PROOF],
    "flow_openmap_nodes": [PROOF],
    "flow_pawn_scales": [CUTS],
    "flow_lm": [CUTS],
    "flow_wp_obj": [PROOF],
    "flow_wp_obj2": [PROOF],
}

LEFT_OUT = {
    "flow_dj_pvp": "over 600 s",
    "flow_controls": "120 s",
    "flow_dj_chain": "51.5 s",
    "flow_dj_chooser": "41.5 s",
    "flow_dj_intro": "39 s",
    "flow_dj_district": "27 s alone (2026-12-08), 9 DJ games: over the budget under load like flow_dj_maptip",
    "flow_dj_maptip": "19 s alone (2026-12-06), 19 DJ games: over 25 s under load like flow_dj_readback",
    "flow_fxpb": "24 s under load: near the budget",
    "flow_wtw": "over 25 s under load, not timed alone",
    "flow_ofa": "over 25 s under load, not timed alone",
    "flow_gq": "over 25 s under load, not timed alone",
    "flow_gq_specs": "over 25 s under load, not timed alone",
    "flow_gq_score": "22 s alone, 14 cuts (2026-12-23): over 25 s under load",
    "flow_questie_journey": "about 50 s alone, 9 mutants (2026-12-23), each a start of the real Questie",
    "flow_questie_gamewords": "minutes, 30 mutants (2026-12-27), each a start of the real Questie",
    "flow_mc_lang": "over 25 s under load, not timed alone",
    "flow_pl_lang": "20 s alone (2026-12-16), 19 cuts: over 25 s under load",
    "flow_mastercraft": "over 25 s under load, not timed alone",
    "flow_dj_pvp_dots": "over 30 s under load",
    "flow_dj_pvp_member": "44 s under load; its proof line is '11/11 ok'",
    "flow_dj_readback": "over 25 s under load",
    "flow_dj_stale": "over 25 s under load (stuck over 3 min once)",
    "flow_openmap_dots": "over 25 s under load",
    "flow_rarescanner": "over 25 s under load",
    "tiphand": "0.2 s but prints nothing, so nothing shows its cuts ran",
    "flow_tomtom_menu": "flaky: once 'PROOF BAD tt: menu C' under load 100, then 'proof ok' twice (2026-12-01); time it on an idle PC",
    "flow_lp": "another session's file",
    "flow_selftest": "46 s alone, 41 cuts (2026-12-11); over 90 s under load in the push",
    "flow_cua_api": "20 s alone, 8 cuts (2026-12-17); over 90 s under load in the push. Its no-wait, sig, id and "
                    "TOC-order mutants also run in tools/test_classicua.py",
}


def pinned():
    try:
        return bool(addons_path.pin_dir()) or bool(os.environ.get("UADD_ADDONS_DIR"))
    except Exception:
        return bool(os.environ.get("UADD_ADDONS_DIR"))


def judge(flow, rc, out, timed_out, have_pin):
    """Returns ("ok" | "skip" | "fail", message). `out` is the run's stdout and stderr."""
    repro = f"repro: python3 tools/harness/{flow}.py --prove"
    tail = "\n".join(out.strip().splitlines()[-6:])
    if timed_out:
        return "fail", f"{flow}: ran past {TIMEOUT} s (a slow prove goes to LEFT_OUT)\n{repro}\n{tail}"
    if rc != 0:
        return "fail", f"{flow}: exit {rc}\n{repro}\n{tail}"
    lines = out.splitlines()
    if any(re.search(r"\bskipped\b", ln, re.I) for ln in lines):
        if have_pin:
            return "fail", f"{flow}: skipped although the pinned addons are there\n{repro}\n{tail}"
        return "skip", f"NOT CHECKED: {flow} skipped, no pinned addons (tools/addons_path.py)"
    if any(re.search(r"\bPROOF BAD\b|\bFAIL\b", ln) for ln in lines):
        return "fail", f"{flow}: a failure line in the output\n{repro}\n{tail}"
    for pat in EVIDENCE[flow]:
        if any(re.search(pat, ln, re.I) for ln in lines):
            return "ok", ""
    return "fail", f"{flow}: no line shows its cuts ran (wanted one of {EVIDENCE[flow]})\n{repro}\n{tail}"


def run_one(flow):
    try:
        p = subprocess.run([sys.executable, os.path.join("tools", "harness", flow + ".py"), "--prove"], cwd=REPO,
                           capture_output=True, text=True, errors="replace", timeout=TIMEOUT)
        return flow, p.returncode, p.stdout + p.stderr, False
    except subprocess.TimeoutExpired as e:
        return flow, None, str(e.stdout or ""), True


class TestProve(unittest.TestCase):
    results = {}

    @classmethod
    def setUpClass(cls):
        with ThreadPoolExecutor(max_workers=len(EVIDENCE)) as ex:
            for flow, rc, out, to in ex.map(run_one, sorted(EVIDENCE)):
                cls.results[flow] = (rc, out, to)

    def test_each_prove(self):
        have_pin = pinned()
        fails, skips = [], []
        for flow in sorted(EVIDENCE):
            rc, out, to = self.results[flow]
            kind, msg = judge(flow, rc, out, to, have_pin)
            (fails if kind == "fail" else skips if kind == "skip" else []).append(msg)
        if fails:
            self.fail("\n\n".join(fails))
        if skips:
            self.skipTest("; ".join(skips))

    def test_lists_are_real(self):
        for flow in list(EVIDENCE) + list(LEFT_OUT):
            self.assertTrue(os.path.exists(os.path.join(HERE, "harness", flow + ".py")), flow)
        self.assertFalse(set(EVIDENCE) & set(LEFT_OUT))
        for flow in EVIDENCE:
            with open(os.path.join(HERE, "harness", flow + ".py"), encoding="utf-8") as f:
                self.assertIn("--prove", f.read(), flow)


class TestJudge(unittest.TestCase):
    """The judge catches each bad case (fake outputs)."""
    GOOD = "ok  x\nproof ok  safe 8: fine\n"

    def j(self, out, rc=0, to=False, pin=True, flow="flow_safe"):
        return judge(flow, rc, out, to, pin)[0]

    def test_good(self):
        self.assertEqual(self.j(self.GOOD), "ok")
        self.assertEqual(self.j("ok cut\n6/6 cuts break their step\n", flow="flow_wql"), "ok")

    def test_bad_cases(self):
        self.assertEqual(self.j(self.GOOD, rc=1), "fail")
        self.assertEqual(self.j("", to=True), "fail")
        self.assertEqual(self.j("hello\n"), "fail")
        self.assertEqual(self.j("proof ok\nPROOF BAD tt: menu C:\n"), "fail")
        self.assertEqual(self.j("5/6 cuts break their step\n", flow="flow_wql"), "fail")
        self.assertEqual(self.j("skipped: nothing to prove\n"), "fail")

    def test_skip_without_pin(self):
        self.assertEqual(self.j("skipped: nothing to prove\n", pin=False), "skip")


if __name__ == "__main__":
    unittest.main()
