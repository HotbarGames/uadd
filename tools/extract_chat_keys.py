"""List the keys of an addon's own word table that it prints to the chat, read from its code (docs/LESSONS18.md lesson 114).

python3 tools/extract_chat_keys.py               each module: how many keys it prints
python3 tools/extract_chat_keys.py --list mod    each printed key of one module with its place, the keys built at run
                                                 time, and the keys it sends to other players

The addons here build their chat lines from a table our module fills with Ukrainian (L["..."], L.KEY). A key counts when
it stands inside a call that ends in the chat, or in what such a call is given: a variable, a list it walks, what a
function of the addon returns, an argument of a function that prints that parameter itself. A name is followed in its own
file: one name too many only makes a text English while the chat's font has no Ukrainian.
A text it SENDS (whispers, chat channels, addon messages) is no printed one: it must not change with this player's font.
tools/test_chat_keys.py compares this list with each module's own (UADD_*/ChatKeys.lua) and says why a key is not there.
Reads one file: tools/chat_key_reader.py. Standard library only; reads the addons (tools/addons_path.py), writes nothing.
"""
import argparse
import functools
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import addons_path  # noqa: E402
from chat_key_reader import ALL, STRING, files, last  # noqa: E402

PRINTS = {"print", "Print", "Printf", "PrintError"}            # the last part of a printing call's name
NOT_CHAT = re.compile(r"(?:^|[.:])(?:UIErrorsFrame|RaidWarningFrame|RaidBossEmoteFrame)[.:]")
SENDS = {"SendChatMessage", "SendAddonMessage", "SendCommMessage", "SendAddonMessageLogged", "BNSendWhisper", "BNSendGameData",
         "SendWhisper"}
# module -> its addon's folders.
ADDONS = {
    "Bagnon": ("BagBrother", "Bagnon", "Bagnon_Config"),
    "BugSack": ("BugSack",),
    "ForeverQuestPins": ("ForeverQuestPins",),
    "DungeonJournal": ("ForeverDungeonJournal",),
    "EllesmereUI": "EllesmereUI*",
    "GatherMate2": ("GatherMate2",),
    "LiteMount": ("LiteMount",),
    "OpenMap": ("OpenMap",),
    "Pawn": ("Pawn",),
    "RareScanner": ("RareScanner",),
    "Scrap": ("Scrap", "Scrap_Config", "Scrap_Merchant"),
    "TellMeWhen": ("TellMeWhen", "TellMeWhen_Options"),
    "TomTom": ("TomTom",),
    "WhatTheWhisper": ("WhatTheWhisper",),
}

# module -> the names of its word table, L where none is given. A word is read as L["key"], L.key or L("key", ...).
WORDS = {"Pawn": ("PawnLocal",), "RareScanner": ("AL",), "EllesmereUI": ("L", "Lf")}
# module -> the fields a printed or sent text is kept in, followed too. A field not here that holds a word somewhere and
# stands in such a call is given back by follow(): tools/test_chat_keys.py wants a reason for each. Also the methods
# (icon:GetName()) followed by their last name, as nothing says which class they are of.
FIELDS = {
    "LiteMount": ("err", "errors", "Validate"),
    "TellMeWhen": ("GetIconName", "GetGroupName", "GetFullName"),
}
# module -> functions that print what they are given in a way ends() cannot see, found by reading the code: a list another
# function prints later, a method called on a frame of another name.
QUEUES = {
    "RareScanner": ("AddLineError", "button:DisplayMessages", "DisplayMessages"),
    "TellMeWhen": ("TMW:QueueValidityCheck",),
}
# module -> functions whose words no player sees in the chat: they print for the addon's author only (its debug or check
# mode), or are given a number the reader takes for a word. What they are given is no chat text.
QUIET = {
    "EllesmereUI": ("UndoWarn", "Pool.CreateFrame", "Pool.Kept", "Pool.Owned", "EllesmereUI:SelectPage",
                    "EllesmereUI.ApplyBorderStyle", "EllesmereUI.ApplySecretSafeBorderStyle", "EllesmereUI.AttachSmoothScrollbar",
                    "EllesmereUI._RegisterSearchEntry", "EllesmereUI:NavigateToElementSettings"),
    "OpenMap": ("SayHad",),                                              # a count
    "Pawn": ("PawnDebugMessage",),
    "RareScanner": ("RSLogger:PrintDebugMessage", "RSLogger:PrintDebugMessageEntityID", "RSLogger:PrintDebugMessageItemID",
                    "RSLogger:PrintTelemetryDebugMessage"),
}


def is_print(name):
    return last(name) in PRINTS or last(name) == "AddMessage" and not NOT_CHAT.search(name)


def is_send(name):
    return last(name) in SENDS


def ends(all_files, is_end, quiet=()):
    """What gives the places of the arguments a call prints ({ALL}: every one): the calls is_end names, and the functions
    that hand a parameter of their own to one."""
    found = {}

    def test(f, call):
        if is_end(call):
            return {ALL}
        return found.get(call) or found.get((f.rel, call)) or call[:5] == "self:" and found.get((f.rel, call[5:])) or set()

    bodies = [(f, name, f.params(a), a, b, f.inside(a, b)) for f in all_files for name, _, a, b in f.functions
              if name not in quiet]
    names, before = {}, -1
    while sum(map(len, found.values())) != before:
        before = sum(map(len, found.values()))
        for f, name, params, a, b, calls in bodies:
            for call, i, j in calls:
                for x, y in f.at_places(call, i, j, test(f, call)):
                    if (f.rel, x, y, a) not in names:
                        names[f.rel, x, y, a] = f.comes(x, y, a, b)
                    for n, p in enumerate(params):
                        if p in names[f.rel, x, y, a]:
                            place = n + (":" in name) - (0.5 if p == "..." else 0)
                            found.setdefault((f.rel, last(name)), set()).add(place)
                            if last(name) != name:
                                found.setdefault(name, set()).add(place)
    return test


def follow(all_files, test, take=()):
    """({key: "file:line"}, {"file:line" whose key is no string}, {field}) of the word table's reads that reach such a call.
    take: the fields whose values are followed too (x.err); given back: the others some value of which has a word in it."""
    named, methods, fields = {}, {}, {}
    for f in all_files:
        for name, _, a, b in f.functions:
            if last(name) in f.words:                                    # the word table's own call: its key is read there
                continue
            named.setdefault(name if last(name) != name else (f.rel, name), []).append((f, a, b, name))
            if last(name) != name:                                       # icon:GetName() is some class's X:GetName
                methods.setdefault(last(name), []).append((f, a, b, name))
        for name, a, b in f.puts():
            fields.setdefault(name, []).append((f, a, b))
    worded = {name for name, puts in fields.items() if any(next(f.reads(a, b), None) for f, a, b in puts)}
    keys, built, seen, left = {}, set(), set(), set()
    todo = [(f, x, y, False) for f in all_files for call, i, j in f.calls for x, y in f.at_places(call, i, j, test(f, call))]

    def lost(f, a, b):
        """The tokens there whose word does not go on: File.dead, an argument a function of the addon does not give back."""
        off = f.dead(a, b)
        for call, i, j in f.inside(a, b):
            to = named.get((f.rel, call)) or named.get(call) or (
                methods.get(last(call)) if ":" in call and last(call) not in STRING else None)
            if to and i != a:                                            # i == a: the printing call itself
                back = set(f.at_places(call, i, j, {n + (":" in name) for g, x, y, name in to for n in g.passes(x, y)}))
                for x, y in set(f.parts(i, j)) - back:
                    off.update(range(x, y))
        return off

    while todo:
        f, a, b, known = todo.pop()                                      # known: the call that led here gave L[parameter] its key
        if (f.rel, a, b) in seen:
            continue
        seen.add((f.rel, a, b))
        off = lost(f, a, b)
        for key, i in f.reads(a, b):
            if i in off:
                continue
            place = f"{f.rel}:{f.toks[i][2]}"
            if key is None and not known:
                given = f.given(i + 2, all_files)
                for k in given:
                    keys.setdefault(k, place)
                if not given:
                    built.add(place)
            elif key is not None:
                keys.setdefault(key, place)
        for name in f.names(a, b, off):
            todo += [(f, x, y, False) for x, y in f.values(name, a)]
        for name in f.kept(a, b, off):
            if name in take:
                todo += [(*put, False) for put in fields.get(name, [])]
            elif name in worded:
                left.add(name)
        for call, i, j in f.inside(a, b):
            for g, x, y, _ in () if i in off else named.get((f.rel, call), []) + (
                    methods.get(last(call), []) if ":" in call and last(call) in take else named.get(call, [])):
                for p, q in g.returns(x, y):
                    holes = [g.place(r + 2) for key, r in g.reads(p, q) if key is None]
                    got = [f.argument(i, j, hole[1]) for hole in holes if hole]
                    known = bool(holes) and len(got) == len(holes) and all(got)
                    for k in (k for keys_ in got if known for k in keys_):
                        keys.setdefault(k, f"{f.rel}:{f.toks[i][2]}")
                    todo.append((g, p, q, known))
    return keys, built, left


def extract(root, folders, take=(), words=("L",), quiet=(), queues=()):
    """(printed keys, their places built at run time, sent keys, the fields not followed)."""
    all_files = list(files(root, folders, words))
    keys, built, left = follow(all_files, ends(all_files, lambda call: is_print(call) or call in queues, quiet), take)
    sent, _, more = follow(all_files, ends(all_files, is_send, quiet), take)
    return keys, built, sent, left | more


@functools.lru_cache(maxsize=None)
def module(name, root=None):
    return extract(Path(root or addons_path.addons_dir()), ADDONS[name], FIELDS.get(name, ()), WORDS.get(name, ("L",)),
                   QUIET.get(name, ()), QUEUES.get(name, ()))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--list", metavar="MODULE", choices=sorted(ADDONS))
    args = ap.parse_args(argv)
    for name in [args.list] if args.list else sorted(ADDONS):
        keys, built, sent, left = module(name)
        if args.list:
            for k in sorted(keys, key=lambda k: (keys[k], k)):
                print(f"{keys[k]}: {k!r}")
        print(f"{name}: {len(keys)} printed keys; built at run time: {sorted(built)}; sent: {sent}; "
              f"fields: {sorted(left)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
