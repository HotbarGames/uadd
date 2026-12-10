"""Every UADD_* module has roots for the in-game watch and selftest (UADD/NameNet.lua), by some rule, so a new
module cannot miss them. A module has roots when any one holds:
  - one of its U.MissedModule specs has `roots = ...` (named frames, or a function giving frames);
  - it calls U.Walk with a spec (its walk's roots or prefix: the net takes the walk's spec);
  - the net's own name rule: the spec's `addon` (alphanumerics only, at least 4 letters) is the prefix of a
    UIParent child's name (NameNet.lua `ByName`), and no walk or roots took its place.
A module with none of these (or with no U.MissedModule call at all) fails.
python3 -m unittest tools.test_module_roots
"""
import os
import re
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)


def lua_of(mod):
    out = []
    for name in sorted(os.listdir(os.path.join(REPO, mod))):
        if name.endswith(".lua"):
            with open(os.path.join(REPO, mod, name), encoding="utf-8", errors="replace") as f:
                out.append(f.read())
    return "\n".join(out)


def code(text):
    """Lua text without comments (a roots word in a comment is no roots)."""
    text = re.sub(r"--\[\[.*?\]\]", "", text, flags=re.S)
    return re.sub(r"--[^\n]*", "", text)


def missed_calls(lua):
    """The text of each U.MissedModule(...) call, to its closing bracket."""
    out = []
    for m in re.finditer(r"MissedModule\s*[,(]", lua):
        depth, j = 1, m.end()
        while j < len(lua) and depth > 0 and j - m.end() < 4000:
            c = lua[j]
            depth += c in "({"
            depth -= c in ")}"
            j += 1
        out.append(lua[m.end():j])
    return out


def lit_value(arg, lua):
    """A string literal, or the string a name was given (also in `local A, B = "a", "b"` and `ns.A, ns.B = ...`)."""
    lit = re.match(r'"([^"]*)"$', arg)
    if lit:
        return lit.group(1)
    want = arg.split(".")[-1]
    for m in re.finditer(r'^[ \t]*(?:local\s+)?([\w.]+(?:\s*,\s*[\w.]+)*)\s*=\s*("[^\n]*)$', lua, re.M):
        names = [n.strip().split(".")[-1] for n in m.group(1).split(",")]
        vals = re.findall(r'"([^"]*)"', m.group(2))
        if want in names and names.index(want) < len(vals):
            return vals[names.index(want)]
    return ""


def how(mod):
    """The rule that gives this module its roots, or None."""
    lua = code(lua_of(mod))
    calls = missed_calls(lua)
    if not calls:
        return None
    if any(re.search(r"\broots\s*=", c) for c in calls):
        return "roots"
    if re.search(r"U\.Walk\s*\(", lua):
        return "walk"
    for c in calls:
        m = re.search(r"\baddon\s*=\s*([^,}\s]+)", c)
        if not m:
            continue
        arg = m.group(1)
        name = lit_value(arg, lua)
        if len(re.sub(r"[^A-Za-z0-9]", "", name)) >= 4:
            return "prefix"
    return None


# Modules with no U.MissedModule spec yet, so the watch has no roots for them: known gaps, each with its reason. A module
# that gets roots must leave this list (the test below fails when it stays).
GAPS = {"UADD_DungeonJournal": "no U.MissedModule spec yet", "UADD_Questie": "no U.MissedModule spec yet"}


class ModuleRoots(unittest.TestCase):
    def test_every_module_has_roots(self):
        mods = sorted(d for d in os.listdir(REPO) if d.startswith("UADD_") and os.path.isdir(os.path.join(REPO, d)))
        self.assertTrue(mods)
        bad = [m for m in mods if how(m) is None and m not in GAPS]
        self.assertEqual(bad, [], "modules with no roots for the watch (give U.MissedModule a `roots =`): %s" % bad)

    def test_gaps_are_real(self):
        for m, why in GAPS.items():
            self.assertTrue(why)
            self.assertIsNone(how(m), "%s has roots now: take it out of GAPS" % m)

    def test_the_five_have_explicit_roots(self):
        for m in ("UADD_AutoPotion", "UADD_DialogueUI", "UADD_EllesmereUI", "UADD_GearQuestForever", "UADD_LootTriage"):
            self.assertEqual(how(m), "roots", m)

    def test_rule_sees_planted_shapes(self):
        # the scanner itself: a call without roots, with roots, and a roots word only in a comment
        self.assertEqual(len(missed_calls('U.SafeCall(U.MissedModule, "k", { addon = "X" })')), 1)
        self.assertTrue(re.search(r"\broots\s*=", missed_calls('U.MissedModule("k", { roots = f })')[0]))
        self.assertEqual(missed_calls(code('-- U.MissedModule("k", {roots = f})\n')), [])


if __name__ == "__main__":
    unittest.main()
