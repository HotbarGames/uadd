"""The keys of its own word table each addon prints to the chat (UADD_*/ChatKeys.lua, docs/LESSONS18.md lesson 114).

A printed key that is not in the list would be boxes in a chat whose font has no Ukrainian letters. So each list must be
what tools/make_chat_keys.py reads from the installed (pinned) addon now; what the reader does not follow is named here
with a reason, so a new one fails too. The reader itself is tried on small made-up code, and the lists are compared with
keys found without it (tools/chat_keys_by_hand.py).

python3 -m unittest tools.test_chat_keys
"""
import re
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import addons_path  # noqa: E402
import chat_keys_by_hand as hand  # noqa: E402
import extract_chat_keys as xck  # noqa: E402
import hashtext  # noqa: E402
import make_chat_keys as mck  # noqa: E402
import tt_rules  # noqa: E402

REPO = HERE.parent
LAYER = "UADD/ChatTable.lua"

# Fields of the addon's tables that hold a word somewhere and stand in a printing call, but no word of ours in the chat.
# A new one: look whether a word of ours can be printed through it; if so it goes into FIELDS (extract_chat_keys.py).
LEFT = {
    "ForeverQuestPins": ({"title"}, "a quest's title in debug lines"),
    "OpenMap": ({"enabled", "foundOnly", "guild", "map", "minimap", "minimapDeep", "minimapMix", "name", "note", "padView",
                 "text", "unexplored", "visible", "zoom"}, "setting values and map names in debug lines of its own English"),
    "TomTom": ({"title"}, "a waypoint's title: TomTom's own English or what the player typed (UADD_TomTom/ChatTitles.lua)"),
    "WhatTheWhisper": ({"onClick", "text"}, "a handler, called; a whisper's own text"),
    "LiteMount": ({"name"}, "a mount's name"),
    "Pawn": ({"Name"}, "an item's name"),
    "RareScanner": ({"format", "max", "messages", "name", "npcID", "text", "x", "y"}, "an NPC's name or number; a text of "
                    "its popup, read where it is made; numbers in debug lines; the data it sends to other players"),
    "TellMeWhen": ({"Name"}, "what the player typed"),
    "DungeonJournal": ({"bossesTab", "label", "mapTab", "questsTab", "text", "title"}, "window parts, none printed"),
    "EllesmereUI": (None, "loadout names, slots and stats; one name is used for many things there"),
}
# Printed keys whose name is made at run time: module -> the files. Their keys: EXTRA and LISTS in make_chat_keys.py.
BUILT = {
    "DungeonJournal": {"MapMarkers.lua", "RPGMode.lua"},
    "EllesmereUI": {"EUI_AuraBuffReminders_Loadouts.lua",        # LISTS
                    "EUI_Bags_Options.lua", "EllesmereUI_Widgets_CheckboxDropdowns.lua",       # an option's label, not printed
                    "EllesmereUI_GlobalSearch.lua"},             # a page's or section's name, in lines for a broken page
    "RareScanner": {"RSContainerDB.lua", "RSEventDB.lua",        # a chest's or event's name by its number: a game name
                    "RareScanner.lua"},                          # the designer's test alert: its two names are in EXTRA
    "WhatTheWhisper": {"GroupChat.lua"},                         # a group thread's name, kept English
}
# Keys an addon SENDS to other players and prints: they stay ours in the table (lesson 113), the module turns the printed
# line only. A new one: look how it is printed.
SENT = {}


# Words in a field named title that are no waypoint's: two names of the settings page, a source ("from"), quest pins.
NO_TITLE = ("TomTom/Block", "Waypoints profile", "Options profile", "Unknown waypoint", "Turn in: %s")


def there(name):
    root, dirs = Path(addons_path.addons_dir()), xck.ADDONS[name]
    return (root / (name if isinstance(dirs, str) else dirs[0])).is_dir()


class Pinned(unittest.TestCase):
    """One read of all the addons (about 30 s)."""

    def test_lists_are_what_the_addons_print(self):
        for name in sorted(xck.ADDONS):
            if not there(name):
                print(f"skipped, not installed: {name}")
                continue
            with self.subTest(name):
                self.assertEqual(mck.path(name).read_text(encoding="utf-8"), mck.lua(name),
                                 f"{name} prints other keys: python3 tools/make_chat_keys.py --write")
                printed, built, sent, left = xck.module(name)
                self.assertTrue(printed)
                known, why = LEFT.get(name, (set(), ""))
                if known is not None:
                    self.assertEqual(left, known, "a printed field that is not followed: name it in LEFT or FIELDS")
                self.assertEqual({re.split(r"[/:]", p)[-2] for p in built}, BUILT.get(name, set()),
                                 f"{sorted(built)}: a printed key built at run time: name it in BUILT, its keys in EXTRA")
                both = {k if name not in mck.HASHED else hashtext.djb2(k) for k, how in mck.keys(name).items() if how == "sent"}
                self.assertEqual(both, SENT.get(name, set()), "a key it prints and sends: see SENT")

    @unittest.skipUnless(there("TomTom"), "TomTom is not installed")
    def test_titles_of_tomtom(self):
        """A word TomTom makes a waypoint's title of is saved, compared and sent: never ours in its table (TITLES)."""
        files = list(xck.files(addons_path.addons_dir(), xck.ADDONS["TomTom"]))
        put = {k for f in files for name, a, b in f.puts() if name == "title" for k, _ in f.reads(a, b)}
        _, _, sent, _ = xck.extract(Path(addons_path.addons_dir()), xck.ADDONS["TomTom"], ("title",))
        now = {f"{len(k)}:{hashtext.djb2(k)}" for k in put | set(sent)}
        self.assertEqual(tt_rules.TITLES - now, set(), "TomTom has no such title now")
        keep = tt_rules.TITLES | {f"{len(k)}:{hashtext.djb2(k)}" for k in NO_TITLE}
        self.assertEqual(now - keep, set(), "a new title: TITLES in tools/tt_rules.py and UADD_TomTom/ChatTitles.lua")
        code = (REPO / "UADD_TomTom" / "ChatTitles.lua").read_text(encoding="utf-8")
        have = {f"{len(k)}:{hashtext.djb2(k)}" for s in re.findall(r'"([^"\n]*)"', code) for k in (s, s + "%s")}
        self.assertEqual(tt_rules.TITLES - have, set(), "ChatTitles.lua does not turn this title")

    @unittest.skipUnless(there("DungeonJournal"), "Dungeon Journal is not installed")
    def test_dungeon_journal_posts_nothing(self):
        """Its line for the group has our word in it (NOT_PRINTED in make_chat_keys.py): nothing calls it yet."""
        root = Path(addons_path.addons_dir()) / "ForeverDungeonJournal"
        used = [p.name for p in root.rglob("*.lua") for line in p.read_text(encoding="utf-8", errors="replace").splitlines()
                if "PostQuestsToChat" in line and not line.strip().startswith("function")]
        self.assertEqual(used, [], "it is called now: keep what it sends English (lesson 113)")


class Wired(unittest.TestCase):
    def test_every_list_is_used(self):
        """Each module with a list has it in its TOC before its other code, and code that asks it."""
        for name in sorted(xck.ADDONS):
            with self.subTest(name):
                folder = REPO / f"UADD_{name}"
                toc = (folder / f"UADD_{name}.toc").read_text(encoding="utf-8").splitlines()
                at = toc.index("ChatKeys.lua")
                users = [f.name for f in folder.glob("*.lua") if f.name != "ChatKeys.lua"
                         and re.search(r"U\.ChatTable\(ns|ns\.chatKeys", f.read_text(encoding="utf-8"))]
                self.assertTrue(users)
                self.assertTrue(all(toc.index(f) > at for f in users), users)

    def test_layer_loads_after_chatdraws(self):
        toc = (REPO / "UADD" / "UADD.toc").read_text(encoding="utf-8").splitlines()
        self.assertGreater(toc.index(Path(LAYER).name), toc.index("Print.lua"))


class ByHand(unittest.TestCase):
    """The lists against what was found without the reader (tools/chat_keys_by_hand.py)."""

    def listed(self, name):
        code = mck.path(name).read_text(encoding="utf-8")
        return {k.replace('\\"', '"').replace("\\\\", "\\") for k in re.findall(r'\["((?:[^"\\]|\\.)*)"\] = ', code)}

    def test_every_module_has_a_pin(self):
        self.assertEqual(set(hand.PINS), set(xck.ADDONS))
        for name, keys in hand.PINS.items():
            with self.subTest(name):
                self.assertEqual(set(keys) - self.listed(name), set(), "seen printed in the addon's code, not in the list")

    def test_keys_on_the_line_of_a_print(self):
        for name, (folders, _, _, least) in hand.CALLS.items():
            if not there(name):
                print(f"skipped, not installed: {name}")
                continue
            with self.subTest(name):
                got = hand.straight(name)
                self.assertGreaterEqual(len(got), least, "the search finds too few: do the addon's calls have other names?")
                gone = {k: at for k, at in got.items() if k.replace('\\"', '"') not in self.listed(name)}
                self.assertEqual(gone, {}, "printed straight, not in the list")


def read(take=(), queues=(), **code):
    """code: a file's path without .lua -> its Lua."""
    with tempfile.TemporaryDirectory() as tmp:
        for name, lua in code.items():
            path = Path(tmp) / "Gizmo" / (name + ".lua")
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(lua, encoding="utf-8")
        keys, built, sent, left = xck.extract(Path(tmp), ("Gizmo",), take, queues=queues)
    return set(keys), len(built), set(sent), left


class Reader(unittest.TestCase):
    def test_straight(self):
        got = read(a='print(L["One"], L.Two)\nself:Print(format(L["Three %s"], L["Four"]))\nChatFrame1:AddMessage(L.Five)\n'
                     'UIErrorsFrame:AddMessage(L.Error)\nlocal s = L.Label\n-- print(L.Comment)')
        self.assertEqual(got[0], {"One", "Two", "Three %s", "Four", "Five"})

    def test_through_names_and_functions(self):
        got = read(a='local function Say(t) print(t) end\nlocal m\nif x then m = L.If else m = L.Else end\nSay(m)\n'
                     'local function Why() return L.Why end\nprint(Why())')
        self.assertEqual(got[0], {"If", "Else", "Why"})

    def test_field(self):
        code = 'x.err = L.Err\nprint(x.err)'
        self.assertEqual(read(a=code)[3], {"err"})
        got = read(take=("err",), a=code)
        self.assertEqual((got[0], got[3]), ({"Err"}, set()))

    def test_sent_is_not_printed(self):
        got = read(a='SendChatMessage(L.Said, "PARTY")\nprint(L.Printed)\nlocal both = L.Both\nprint(both)\n'
                     'SendChatMessage(both, "SAY")')
        self.assertEqual((got[0], got[2]), ({"Printed", "Both"}, {"Said", "Both"}))

    def test_built(self):
        self.assertEqual(read(a='print(L[names[id]])')[1], 1)

    LOGGER = ('local function Head(self, head, message)\nlocal text\nif x then\ntext = format("%s %s", time(), message)\nelse\n'
              'text = format("%s", message)\nend\nif self.WINDOW then self.WINDOW:AddMessage(text) else print(text) end\nend\n'
              'function Log:PrintMessage(message)\nHead(self, "Gizmo", message)\nend')

    def test_own_code_in_a_libs_folder(self):
        """RareScanner's logger: a file straight in Libs/ is the addon's own; a library has a folder of its own."""
        use = 'Log:PrintMessage(L["Off"])\nLog:PrintMessage(format(L["Zone %s"], z))'
        self.assertEqual(read(a=use, **{"Core/Libs/Log": self.LOGGER})[0], {"Off", "Zone %s"})
        self.assertEqual(read(a=use, **{"Core/Libs/Log-1.0/Log": self.LOGGER})[0], set())

    def test_parameter_through_a_local(self):
        self.assertEqual(read(a='local function Say(s)\nlocal a = s\nlocal b = "x" .. a\nprint(b)\nend\nSay(L.One)')[0], {"One"})
        self.assertEqual(read(a='local function Say(s)\nfor line in gmatch(s, "x") do\nprint(line)\nend\nend\nSay(L.Two)')[0], {"Two"})
        self.assertEqual(read(a='function X.Say(...)\nlocal s = format(...)\nprint(s)\nend\nX.Say(L.Three, 1)')[0], {"Three"})
        self.assertEqual(read(a='local function Say(s)\nlocal n = 1\nprint(n)\nend\nSay(L.Never)')[0], set())

    def test_text_format_on_a_local(self):
        self.assertEqual(read(a='local s = L.Sum\nprint(s:format(1))\nlocal t = L.Not\nprint(t:Name())')[0], {"Sum"})

    def test_only_the_printed_argument(self):
        self.assertEqual(read(a='local function Say(who, text) print(text) end\nSay(L.Never, L.Yes)')[0], {"Yes"})
        self.assertEqual(read(a='function X:Say(text, how) print(text) end\nX:Say(L.Yes, L.Never)')[0], {"Yes"})

    def test_no_text(self):
        """A number, a count, a comparison, an argument that is not given back."""
        code = ('local list = { L.A, L.B }\nprint(#list, n - list, x == L.C, not L.D)\nlocal function Row(cfg, y) return y end\n'
                'print(Row({ L.E }, 1))\nlocal function Red(text) return "x" .. text end\nprint(Red(L.F))')
        self.assertEqual(read(a=code)[0], {"F"})

    def test_queue(self):
        code = 'Q:Add(icon, L.Late)\nQ:Other(L.Never)'
        self.assertEqual((read(a=code)[0], read(queues=("Q:Add",), a=code)[0]), (set(), {"Late"}))


if __name__ == "__main__":
    unittest.main()
