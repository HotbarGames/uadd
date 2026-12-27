"""UADD.UALL.QuestGoal (UADD/cua_api.lua): a quest's goal text by its id, from ClassicUA only (UADD_Questie's Journey).

It runs in tools/test_classicua.py's small world with the made-up words of tools/harness/cua_api_stub.lua. A bad answer
(English, a {tag}, a colour code, no string, an error, a very long text) and an option off give nil: the English stays.
Run: python3 -m unittest tools.test_quest_goal
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from test_classicua import API, CUA, LUA, api_world, read  # noqa: E402

ASK = "function(id, en) local ua, w = UADD.UALL.QuestGoal(id, en) return ua, w or nil end"
SAYS = "ClassicUA_API.GetQuestObjective = function() %s end"
BAD = ("return 'Gadget'", "return 'Знайти {name}'", "return '|cffffffffҐаджет'", "return {}", "error('x')",
       "return ('Ґ'):rep(3000)")


def problems(api_src):
    out = []
    L = api_world(read(CUA), api_src)
    if L.eval(ASK)(401, "Gadget Hunt") != ("Пошук ґаджета", None):
        out.append("the goal text of quest 401 is not ClassicUA's")
    for i, en in ((999, "Gadget Hunt"), (None, "x"), ("odd", "x"), (401, None), (401, "")):
        if L.eval(ASK)(i, en) != (None, None):
            out.append(f"QuestGoal({i!r}, {en!r}) gave an answer")
    for body in BAD:
        L.execute(SAYS % body)
        if L.eval(ASK)(401, "Gadget Hunt") != (None, None):
            out.append(f"QuestGoal took a bad answer: {body}")
    L = api_world(read(CUA), api_src)
    L.globals().ClassicUA_Options.translate_quest = False
    L.execute(SAYS % "return 'Ґаджет'")                        # an API that would still answer
    if L.eval(ASK)(401, "Gadget Hunt") != (None, None):
        out.append("translate_quest off: the goal text is still given")
    return out


@unittest.skipIf(LUA is None, "lupa is not installed")
class QuestGoal(unittest.TestCase):
    def test_answers(self):
        self.assertEqual(problems(read(API)), [])

    def test_mutants(self):
        src = read(API)
        for old in ("or not A.Yes(o[OPT.quest])", 'or not text:find("[\\208\\209\\210]")', 'or text:find("[{#|]")',
                    "or #text > MAX_GOAL"):
            self.assertEqual(src.count(old), 1, old)
            self.assertTrue(problems(src.replace(old, "")), "mutant without %s passes" % old)


if __name__ == "__main__":
    unittest.main()
