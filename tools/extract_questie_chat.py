"""List the l10n keys Questie prints to the chat, read from its code (docs/LESSONS18.md lesson 114).

python3 tools/extract_questie_chat.py             print UADD_Questie/ChatKeys.lua to stdout
python3 tools/extract_questie_chat.py --list      each key with the file it is printed in, and the keys built at run time

A key counts when `l10n("key" ...)` stands inside a call that ends in the chat (SINKS), or in a variable handed to one
(`local message = l10n(...)  Questie:Print(message)`), or in an argument of a Questie function that prints that
parameter itself. A variable is followed by name in its own file: one name too many only makes a text English while the
chat's font has no Ukrainian. A call that sends to other players (SENDS) is no printing; a printed key that also ends in
one is marked "sent" (ChatWords.lua turns only its printed text). tools/test_questie_chat.py fails when ChatKeys.lua is
not this list.
Standard library only; reads Questie (tools/addons_path.py), writes nothing.
"""
import argparse
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import extract_questie_keys as eqk  # noqa: E402

SINKS = {"print", "Questie:Print", "Questie.Print", "Questie.Error", "Questie:Error", "Questie.Warning",
         "DEFAULT_CHAT_FRAME:AddMessage"}
SENDS = {"QuestieCompat.SendPlayerChat", "SendChatMessage", "C_ChatInfo.SendChatMessage", "sendChatMessage",
         "C_ChatInfo.SendAddonMessage", "SendAddonMessage", "Questie:SendCommMessage", "DoEmote", "BNSendWhisper",
         "C_BattleNet.SendWhisper"}
SKIP = re.compile(r"(^|/)(Libs|cli|Localization/Translations)/|\.test\.lua$")
TOKEN = re.compile(r"""--\[(?P<c>=*)\[.*?\](?P=c)\]|--[^\n]*|\[(?P<l>=*)\[(?P<long>.*?)\](?P=l)\]
    |(?P<str>"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')|(?P<name>[A-Za-z_]\w*)|(?P<op>\.\.\.|\.\.|[=~<>]=|\d[\w.]*|\S)""",
                   re.S | re.X)
OPEN, CLOSE = {"function", "if", "do", "repeat"}, {"end", "until"}
KEYWORDS = OPEN | CLOSE | {"local", "then", "else", "elseif", "for", "while", "in", "return", "and", "or", "not", "nil",
                           "true", "false", "break"}


def lex(text):
    """[(kind, value, line)]: kind is "str", "name" or "op"; comments left out."""
    out, line, at = [], 1, 0
    for m in TOKEN.finditer(text):
        line += text.count("\n", at, m.start())
        at = m.start()
        if m.group("name"):
            out.append(("name", m.group("name"), line))
        elif m.group("str"):
            value = next(v for t, v in eqk.tokens(m.group("str").encode("utf-8")) if t == eqk.STR)
            out.append(("str", value, line))
        elif m.group("long") is not None:
            out.append(("str", m.group("long"), line))
        elif m.group("op"):
            out.append(("op", m.group("op"), line))
    return out


def closing(toks, i):
    """The index of the bracket that closes toks[i]."""
    depth = 0
    for j in range(i, len(toks)):
        if toks[j][0] == "op":
            depth += (toks[j][1] in "([{") - (toks[j][1] in ")]}")
            if depth == 0:
                return j
    return len(toks) - 1


def chain(toks, i):
    """The dotted name that ends at toks[i] ("Questie:Print")."""
    s = toks[i][1]
    while i >= 2 and toks[i - 1][1] in (".", ":") and toks[i - 1][0] == "op" and toks[i - 2][0] == "name":
        s, i = toks[i - 2][1] + toks[i - 1][1] + s, i - 2
    return s


class File:
    def __init__(self, rel, text):
        self.rel, self.toks = rel, lex(text)
        t = self.toks
        self.calls = [(chain(t, i), i + 1, closing(t, i + 1)) for i in range(len(t) - 1)
                      if t[i][0] == "name" and t[i][1] not in KEYWORDS and t[i + 1][1] == "(" and t[i + 1][0] == "op"
                      and not self.defines(i)]
        self.functions = list(self.find_functions())

    def defines(self, i):
        while i >= 2 and self.toks[i - 1][1] in (".", ":"):
            i -= 2
        return i > 0 and self.toks[i - 1][1] == "function"

    def find_functions(self):
        """(name, parameters, first token, last token) of each named function."""
        t = self.toks
        for i, tok in enumerate(t):
            if tok[:2] != ("name", "function") or t[i + 1][0] != "name":
                continue
            j = i + 1
            while t[j][1] != "(":
                j += 1
            end, depth = closing(t, j), 1
            k = end + 1
            while k < len(t) and depth:
                if t[k][0] == "name":
                    depth += (t[k][1] in OPEN) - (t[k][1] in CLOSE)
                k += 1
            yield chain(t, j - 1), {x[1] for x in t[j:end] if x[0] == "name"}, end, k

    def names(self, a, b):
        """The plain variables between two tokens: no field, no call, no table key."""
        t = self.toks
        return {t[i][1] for i in range(a, b) if t[i][0] == "name" and t[i][1] not in KEYWORDS
                and t[i - 1][1] not in (".", ":") and t[i + 1][1] not in ("(", ".", ":")}

    def inside(self, i, j, a, b):
        """The variables between two tokens and those their values are made of, within one function (a, b)."""
        found, new = set(), self.names(i, j)
        while new:
            found |= new
            new = {n for name in new for x, y in self.values(name) if a < x < b for n in self.names(x, y)} - found
        return found

    def values(self, name):
        """(first, last) token of each value assigned to a variable in this file."""
        t = self.toks
        for i in range(len(t) - 2):
            if t[i][:2] == ("name", name) and t[i + 1][:2] == ("op", "=") and t[i - 1][1] not in (".", ":"):
                j = i + 2
                while j < len(t):
                    if t[j][0] == "op" and t[j][1] in "([{":
                        j = closing(t, j)
                    j += 1
                    if j < len(t) and t[j][2] > t[j - 1][2] and t[j][1] not in ("..", "and", "or") \
                            and t[j - 1][1] not in ("..", "and", "or", "="):
                        break
                yield i + 2, min(j, len(t) - 1)


def files(questie):
    root = Path(questie)
    for path in sorted(root.rglob("*.lua")):
        rel = path.relative_to(root).as_posix()
        if not SKIP.search(rel):
            yield File(rel, path.read_text(encoding="utf-8", errors="replace"))


def extract(questie):
    """({key: file} printed, the keys among them also sent, [(file, name)] of l10n calls in a printed line whose key is no
    string)."""
    all_files = list(files(questie))
    keys, built = reach(all_files, SINKS)
    return keys, set(keys) & set(reach(all_files, SENDS)[0]), built


def reach(all_files, ends):
    """({key: file}, built): the l10n keys whose text ends in one of these calls."""
    sinks, local = set(ends), set()
    while True:                                          # a function that prints its own parameter prints its argument
        before = len(sinks) + len(local)
        for f in all_files:
            for name, params, a, b in f.functions:
                for call, i, j in f.calls:
                    if a < i < b and (call in sinks or (f.rel, call) in local) and f.inside(i, j, a, b) & params:
                        if "." in name or ":" in name:
                            sinks.add(name)
                        else:
                            local.add((f.rel, name))
        if len(sinks) + len(local) == before:
            break
    keys, built = {}, set()
    for f in all_files:
        spans, seen = [(i, j) for call, i, j in f.calls if call in sinks or (f.rel, call) in local], set()
        while spans:
            a, b = spans.pop()
            for call, i, _ in f.calls:
                if call == "l10n" and a <= i <= b:
                    if f.toks[i + 1][0] == "str":
                        keys.setdefault(f.toks[i + 1][1], f.rel)
                    else:
                        built.add((f.rel, f.toks[i + 1][1]))
            for name in f.names(a, b) - seen:
                seen.add(name)
                spans.extend(f.values(name))
    return keys, sorted(built)


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def lua(keys, both):
    head = ("-- Made by tools/extract_questie_chat.py; do not edit. The l10n keys Questie prints to the chat, read from its\n"
            "-- code: ChatWords.lua (\"sent\": it sends them to other players too). tools/test_questie_chat.py fails when Questie\n"
            "-- prints a key that is not here.\n"
            "local _, ns = ...\nns.chatKeys = {\n")
    how = {True: '"sent"', False: "true"}
    return head + "".join(f"    [{lua_str(k)}] = {how[k in both]},\n" for k in sorted(keys)) + "}\n"


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--questie", default=eqk.DEFAULT_QUESTIE)
    ap.add_argument("--list", action="store_true", help="each key with its file")
    args = ap.parse_args(argv)
    keys, both, built = extract(args.questie)
    if args.list:
        for k in sorted(keys, key=lambda k: (keys[k], k)):
            print(f"{keys[k]}: {k!r}" + (" (sent too)" if k in both else ""))
        print(f"{len(keys)} keys; built at run time: {built}")
    else:
        sys.stdout.write(lua(keys, both))
    return 0


if __name__ == "__main__":
    sys.exit(main())
