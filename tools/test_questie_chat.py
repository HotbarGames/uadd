"""The l10n keys Questie prints to the chat (UADD_Questie/ChatKeys.lua, docs/LESSONS18.md lesson 114).

A key Questie prints that is not in the list would be boxes in a chat whose font has no Ukrainian letters. So the list
must be what tools/extract_questie_chat.py reads from the installed Questie now, and each kind of printing it follows is
tried on small made-up code.

python3 -m unittest tools.test_questie_chat
"""
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import extract_questie_chat as eqc  # noqa: E402

LIST = HERE.parent / "UADD_Questie" / "ChatKeys.lua"
# A printed l10n() whose key is a variable: its keys must be in the list by hand of the reader's rules, or be no text of ours.
BUILT = {("Database/Corrections/Holidays/QuestieEvent.lua", "DMF_LOCATION_NAMES"):
         "the fair's place: a slot of a printed key; ChatWords.lua turns it by Questie's own table",
         ("Database/Corrections/Holidays/QuestieEvent.lua", "eventName"):
         "a world event's name, a slot of a printed key: turned the same way"}


# Keys it prints and sends (or whose variable's name the reader cannot tell apart). ChatWords.lua turns these only where
# the whole text goes to Questie:Print. A new one here: look that Questie prints it so, not by print() nor joined with `..`.
SENT = {"Quest %s: %s", "Accepted", "Abandoned", "Completed", "%s for %s!", "Picked up %s which starts %s!",
        "You have accepted %s without completing its breadcrumb quest %s"}


def read(**code):
    with tempfile.TemporaryDirectory() as tmp:
        for name, lua in code.items():
            (Path(tmp) / (name + ".lua")).write_text(lua, encoding="utf-8")
        found, both, built = eqc.extract(tmp)
    return set(found), both, built


def keys(**code):
    found, _, built = read(**code)
    return found, built


class Pinned(unittest.TestCase):
    @unittest.skipUnless(Path(eqc.eqk.DEFAULT_QUESTIE).is_dir(), "Questie is not installed")
    def test_list_is_what_questie_prints(self):
        found, both, built = eqc.extract(eqc.eqk.DEFAULT_QUESTIE)
        self.assertEqual(both, SENT, "Questie sends other printed keys: see SENT")
        self.assertEqual(LIST.read_text(encoding="utf-8"), eqc.lua(found, both),
                         "Questie prints other keys: python3 tools/extract_questie_chat.py gives the new ChatKeys.lua")
        self.assertGreater(len(found), 50)
        self.assertEqual(set(built), set(BUILT), "a printed l10n() with a key built at run time: name it here with a reason")


class Reader(unittest.TestCase):
    def test_straight(self):
        got, _ = keys(a='Questie:Print(Questie:Colorize(l10n("One %s", l10n("Slot")), "x"), l10n(\'Two\'))\n'
                        'print("|cff " .. l10n("Three"))\nDEFAULT_CHAT_FRAME:AddMessage(l10n("Four"))')
        self.assertEqual(got, {"One %s", "Slot", "Two", "Three", "Four"})

    def test_not_printed(self):
        got, _ = keys(a='-- print(l10n("Comment"))\nlocal s = l10n("Label")\nUIErrorsFrame:AddMessage(l10n("Error"))\n'
                        'x.print = l10n("Field")\nQuestie:Debug(l10n("Debug"))')
        self.assertEqual(got, set())

    def test_through_a_variable(self):
        got, _ = keys(a='local m\nif x then m = l10n("If") else m = y and l10n("Else")\n .. l10n("Tail") end\n'
                        'local other = l10n("Other")\nQuestie:Print(m)')
        self.assertEqual(got, {"If", "Else", "Tail"})

    def test_through_a_function(self):
        got, _ = keys(a='function Mod:Say(a, text)\n if a then b() end\n Questie:Print(text)\nend\n'
                        'local function near(t) for i = 1, 2 do print(t) end end\nnear(l10n("Near"))',
                      b='function Two.Pass(t) Mod:Say(1, t) end\nlocal m = l10n("Far")\nTwo.Pass(m)\nnear(l10n("Not here"))')
        self.assertEqual(got, {"Near", "Far"})

    def test_sent_is_not_printed(self):
        send = 'function C.Send(text, channel) SendChatMessage(text, channel) end\n'
        got = read(a=send + 'local m = l10n("Emote") .. "!"\nC.Send(m, "EMOTE")\nprint(l10n("Printed"))')
        self.assertEqual(got, ({"Printed"}, set(), []))
        got = read(a=send + 'function A:Out(message, near)\n Questie:Print(near)\n local group = mark() .. message\n'
                            ' C.Send(group, "PARTY")\nend',
                   b='local m = l10n("Quest %s", l10n("Done"))\nlocal near = l10n("Quest %s", l10n("Done"))\nA:Out(m, near)')
        self.assertEqual(got, ({"Quest %s", "Done"}, {"Quest %s", "Done"}, []))

    def test_built_key(self):
        self.assertEqual(keys(a='print(l10n(names[id]))'), (set(), [("a.lua", "names")]))


if __name__ == "__main__":
    unittest.main()
