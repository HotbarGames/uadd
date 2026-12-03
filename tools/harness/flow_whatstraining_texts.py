"""The texts flow_whatstraining.py feeds the What's Training? stand-in: its English read from the installed
addon (tools/make_wt_text.py source), what the module ships (UADD_WhatsTraining/data), real texts picked
for each path, and the templates for the half-translation check (halves_mods.wt).
"""
import os
import re
import sys

import session
from halves import tpl
from halves_cover import kinds

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import hashtext  # noqa: E402

MODULE = "UADD_WhatsTraining"
DATA = os.path.join(session.REPO, MODULE, "data")
CYR = re.compile(r"[Ѐ-ӿ]")
NAME = "Quix"
ROLES = ("label", "colour", "spaces", "button", "button2", "long", "later", "later2", "tip", "tip2", "tip3",
         "own", "own2", "chat")


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def shipped():
    """(exact keys {key: uk}, templates {id: [sort letters]}) parsed from the module's data files."""
    exact, temps = {}, {}
    for name in sorted(os.listdir(DATA)):
        with open(os.path.join(DATA, name), encoding="utf-8") as f:
            for line in f:
                m = re.match(r'E\["([^"]+)"\] = "(.*)"$', line.rstrip("\n"))
                if m:
                    exact[m.group(1)] = m.group(2)
                m = re.match(r'T\[#T \+ 1\] = \{ id = "([^"]+)".*sort = \{([^}]*)\}', line)
                if m:
                    temps[m.group(1)] = re.findall(r'"(\w)"', m.group(2))
    return exact, temps


def addon_folder():
    """What's Training?'s folder, as the tools read it (tools/addons_path.py: the pin, docs/LESSONS7.md lesson 58)."""
    import make_wt_text as mk
    return mk.addon_dir()


def installed():
    """True when What's Training?'s folder is there. Only its absence may skip a check (lesson 63)."""
    return os.path.isdir(addon_folder())


def rows():
    """What's Training?'s English: [(en, kind)]; [] only when it is not installed (installed()). Any other
    error raises, and an installed addon that gives no text raises too: a broken reader or a renamed file is
    a FAIL, never a skip (docs/LESSONS7.md lesson 63)."""
    import make_wt_text as mk
    d = addon_folder()
    if not installed():
        return []
    src = mk.source(d)[0]
    if not src:
        raise RuntimeError(f"What's Training? is in {d}, but no text was read from it (its locale files moved?)")
    return [(en, kind) for en, kind, _, _, _ in src]


def title(exact):
    """The main window's title (its locale key TAB_TEXT) from the installed addon, when we ship Cyrillic
    Ukrainian for it; else None. Errors raise (lesson 63)."""
    import make_wt_text as mk
    names = mk.source(addon_folder())[1]
    en = next((e for e, k in names.items() if k == "TAB_TEXT"), None)
    return en if en and CYR.search(exact.get(hashtext.key(en), "")) else None


def picks(src, exact, temps):
    """Real texts for each path: single-line English we ship Cyrillic Ukrainian for (reused across the
    paths when there are few); a template of numbers only, when one is shipped. None: nothing shipped."""
    def ours(en):
        uk = exact.get(hashtext.key(en), "")
        return CYR.search(uk) and "{" not in uk
    plain = sorted({en for en, kind in src if kind == "exact" and "|" not in en and "%" not in en
                    and en == en.strip() and ours(en)}, key=lambda e: (len(e), e))
    if not plain:
        return None
    short = [e for e in plain if len(e) <= 40] or plain
    p = {role: short[i % len(short)] for i, role in enumerate(ROLES)}
    p["long"] = plain[-1]
    tpl_ = [en for en, kind in src if kind == "template" and hashtext.key(en) in temps
            and set(kinds(en)) == {"d"} and set(temps[hashtext.key(en)]) == {"v"}
            and "|" not in en and len(en) < 80]
    p["tpl"] = tpl_[0] if tpl_ else None
    p["n"] = len(plain)
    return p


def templates(src, temps, ours=None):
    """The half-translation check's templates: each shipped template line (a multi-line text's lines
    alone), real English. Slots by the data's sort (tools/wt_rules.py): n a game name (the made-up name
    UALL Forever "knows", flow_whatstraining.lua M.names), t our text (`ours`: a shipped English we have
    Ukrainian for, so a template with no words of its own, a section title glued to its count, can fit),
    v a value (in a template with no words of its own, a %s v slot gets `ours` too: " • 12 spells"), l and o
    a list of names (three made-up names it knows, joined as the addon joins them; `lists`: halves.py also
    feeds a known name joined to made-up English there); no free slots."""
    lines = {hashtext.key(x): x for en, kind in src if "template" in kind for x in en.split("\n")}

    def good(x, sorts):
        bare = not re.search("[A-Za-z]", re.sub(r"%[-\d.]*[sdf]", "", x))
        pick = {"n": NAME, "t": ours, "v": ours if bare else None,
                "l": JOIN["l"].join([NAME] * 3), "o": JOIN["o"].join([NAME] * 3)}
        return {i: pick[s] for i, (s, kind) in enumerate(zip(sorts, kinds(x)), 1)
                if pick.get(s) and kind == "s"}

    def lists(sorts):
        return {i: JOIN[s] for i, s in enumerate(sorts, 1) if s in JOIN}
    return [tpl(k, x, {}, good(x, temps[k]), lists=lists(temps[k])) for k, x in lines.items() if k in temps]


JOIN = {"l": ", ", "o": " or "}     # how What's Training? joins a list slot's names (tools/wt_rules.py)
