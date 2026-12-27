"""flow_gb.py's real glued lines (lesson 6): every line Glowing Bars glues from its own texts, built from the pinned addon's
files at run time (none written down), through the module's Words.Translate: each one must be ours. A list that moved or
came out short fails (an update changed the shape), so a new hint or Help line is never missed.

What is glued where (GlowingBars.lua): the add row's hint (ADD_TIPS + TIP_ADD_IDS), the Help tab's bullets (the *_HELP
lists), the Cooldown Manager warning (icon + text), a rule's CDM note, the two sample messages.
Left English, on purpose: "<spell> (<group>)" in the table (saved group names), NOTE_CHECK_SPELLS (spell names in a list).
"""
import os
import re

STR = r'"(?:[^"\\]|\\.)*"'
CHOICE = "|cffffd100"
LISTS = ("WHERE_HELP", "RULES_HELP", "TEXT_HELP", "TALENT_HELP", "GLOW_ON_HELP", "ANIMATION_HELP")
KINDS = {"TYPE_HELP": "TYPE_TEXTS", "WHEN_HELP": "WHEN_TEXTS"}      # its label is another table's text
TIPS, BULLETS = 10, 50                                             # at least so many (the pin has 10 and 58)


def unquote(s):
    return re.sub(r"\\(.)", lambda m: {"n": "\n", "t": "\t"}.get(m[1], m[1]), s[1:-1])


def texts(src):
    """{locale key: English} of the addon's text tables (the first one of a name)."""
    out = {}
    for m in re.finditer(rf"^\s*(?:local ____exports = \{{)?([A-Z][A-Z0-9_]+) = ({STR}(?:\s*\.\.\s*{STR})*),?\}}?$", src, re.M):
        out.setdefault(m[1], "".join(unquote(x) for x in re.findall(STR, m[2])))
    return out


def table(src, name):
    """The body of `local NAME = {...}` or `____exports.NAME = {...}`, by its brackets."""
    m = re.search(rf"^(?:local |____exports\.)?{name} = \{{", src, re.M)
    if not m:
        return ""
    depth, i = 1, m.end()
    while depth and i < len(src):
        depth += {"{": 1, "}": -1}.get(src[i], 0)
        i += 1
    return src[m.end():i - 1]


def lines(src):
    """([(name, English line)], [what is wrong with the lists])."""
    t, out, bad = texts(src), [], []

    def add(name, make):
        try:
            out.append((name, make()))
        except (KeyError, TypeError) as e:
            bad.append(f"{name}: {e}")
    tips = re.findall(r'(\w+) = "(TIP_ADD_\w+)"', table(src, "ADD_TIPS"))
    for kind, key in tips:
        add(f"hint {kind}", lambda: t[key] + " " + t["TIP_ADD_IDS"])
    n = len(out)
    for name in (*LISTS, *KINDS):
        named = dict(re.findall(r'(\w+) = "(\w+)"', table(src, KINDS[name]))) if name in KINDS else None
        pairs = re.findall(r'\{"(\w+)", "(\w+)"\}', table(src, name))
        if not pairs:
            bad.append(f"{name}: not found")
        for a, b in pairs:
            add(f"{name} {a}", lambda: "•  " + CHOICE + t[named[a] if named is not None else a] + "|r: " + t[b])
    for name, off, off_help, on_help in (("REPEAT_CHOICES", "REPEAT_OFF", "HELP_REPEAT_OFF", "HELP_REPEAT_SECONDS"),
                                         ("GLOW_TIME_CHOICES", "GLOW_UNTIL_DONE", "HELP_GLOW_UNTIL_DONE", "HELP_GLOW_SECONDS")):
        secs = [x for x in re.findall(r"\d+", table(src, name)) if x != "0"]
        if not secs:
            bad.append(f"{name}: not found")
        add(name + " off", lambda: "•  " + CHOICE + t[off] + "|r: " + t[off_help])
        add(name, lambda: "•  " + CHOICE + ", ".join(t["REPEAT_SECONDS"].replace("%d", x) for x in secs) + "|r: " + t[on_help])
    for label, text in (("BTN_RESET", "HELP_ACTION_RESET"), ("HELP_LABEL_REMOVE", "HELP_ACTION_REMOVE")):
        add(text, lambda: "•  " + CHOICE + t[label] + "|r: " + t[text])
    if len(tips) < TIPS or len(out) - n < BULLETS:
        bad.append(f"only {len(tips)} hints, {len(out) - n} Help lines")
    for key in ("WARN_MANAGER_TURNS_ON", "WARN_MANAGER_TURNS_OFF"):
        add(key, lambda: "|TInterface\\Gizmo:16|t " + t[key])
    for key in ("CDM_BY_HAND", "CDM_UNLEARNED", "CDM_NONE"):
        add(key, lambda: t["NOTE_CDM"].replace("%s", CHOICE + t[key] + "|r"))
    add("samples", lambda: t["TEXT_MESSAGE_SAMPLE"] + ", " + t["TEXT_MESSAGE_SAMPLE_2"])
    return out, bad


def check(chk, M, folder, lua_str):
    """One check: every real glued line has our Ukrainian."""
    name = "real glued lines of the addon (hints, Help lines, notes) are ours"
    path = os.path.join(str(folder), "GlowingBars.lua")
    if not os.path.isfile(path):
        return chk(name, None, "SKIP: Glowing Bars is not installed or pinned")
    with open(path, encoding="utf-8") as f:
        got, bad = lines(f.read())
    left = [n for n, en in got if not M.glued(lua_str(en))]
    chk(name, not left and not bad, f"{len(got)} lines; English: {left[:8]}; lists: {bad[:4]}")
