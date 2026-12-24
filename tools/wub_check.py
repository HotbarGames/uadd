"""The checks of UADD_Wuber's Ukrainian: check() for one text, together() for texts that must agree with each other.
Used by tools/make_wub_text.py (build, review, stats, check); the row facts come from tools/wub_rules.py's INFO.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
import key_text as K  # noqa: E402
import wub_rules as R  # noqa: E402

# ── The check of one text ────────────────────────────────────────────────────────────────────

# Latin words a Ukrainian text may hold when the English has them; more: words the player types ("...", <...>)
NAMES = R.BRANDS | {"UADD", "Twitch", "YouTube", "OBS", "TomTom", "Leatrix", "Questie", "UI", "FX", "FPS", "MB", "KB", "GPL",
                    "LookingForGroup", "Ctrl", "Shift", "Alt", "Enter", "Esc", "Tab", "Polestar", "Helper", "HC",
                    "Windows", "wuber", "io", "helper", "mage"}      # and the address wuber.io/helper
SUBCOMMANDS = {"language", "emblem", "tips", "updates", "drive", "improve", "test", "bug", "netreport", "fx",
               "theme", "price"}      # what stands after /wuber in its texts
CHOICES = {"on", "off", "auto", "light", "low", "medium", "high"}   # typed after a command: "/wuber fx off, light or on"
# Names, channel names and words the player types: they stand in the Ukrainian as they stand in the English.
KEPT = ("Zensunim", "services, trade, lookingforgroup, world, general", "services, trade, lookingforgroup",
        "summon summons summ sum inv invite ride taxi", " summ)", "uc, under city", "Esc > AddOns",
        "off, low, medium", " high)", "preview [driver]", "mine on|off", "on|off",
        "Trade, LookingForGroup, Services, World, General", "Shortest Path Forever", "RestedXP", "Wuber Streamer Kit")
MARKS = "«»’№"      # not in the English, but always fine
COMMAND = re.compile(r"(?<![\w/])/[a-z]+(?: (?:[a-z0-9.]+|<[^>]*>)(?![\w']))*")
ALONE = re.compile(r"(?<![\w'])[aceiopxyABCEHIKMOPTXY](?![\w'])")   # a Latin twin of a Ukrainian letter, as a word
TYPED = re.compile(r'"[^"]*"|<[^<>]*>|\b\w+(?:\|\w+)+')
_font = []


def font_draws(ch):
    """Does ARIALN, the font our texts are drawn with, have this letter? (UADD/GlyphHave.lua)"""
    if not _font:
        text = (ROOT / "UADD" / "GlyphHave.lua").read_text(encoding="utf-8")
        part = text.split('["fonts\\\\arialn.ttf"]', 1)[1].split("\n    },", 1)[0]
        nums = [int(x) for x in re.findall(r"\d+", re.sub(r"lack = \{.*?\n\s*\}", "", part, flags=re.S))]
        _font.extend(zip(nums[::2], nums[1::2]))
    return any(a <= ord(ch) <= b for a, b in _font)


def fix(en, ua):
    """`ua` with the edge spaces of its English, on each line (editors strip them)."""
    el, ul = R.tail(en).split("\n"), ua.split("\n")
    return "\n".join(K.restore_edges(e, u) for e, u in zip(el, ul)) if len(el) == len(ul) else ua


def slot_problems(en, ua):
    found = [m for m in R.SLOT.finditer(en) if m.group(2)]
    if found and all(m.group(1) for m in found):       # "%2$s from %1$d ride": the numbers say which slot is which
        found.sort(key=lambda m: int(m.group(1)))
        if not all(m.group(1) for m in R.SLOT.finditer(ua) if m.group(2)):
            return ["number every slot as the English does"]
    se = [m.group(2) for m in found]
    found = [m for m in R.SLOT.finditer(ua) if m.group(2)]
    su, at = [m.group(2) for m in found], [m.group(1) for m in found]
    out = []
    if any(at) and not all(at):
        out.append("number every slot (%1$s, %2$s) or none")
    elif any(at):
        if sorted(map(int, at)) != list(range(1, len(se) + 1)):
            out.append(f"numbered slots {at}: each of 1..{len(se)} once")
        elif [s for _, s in sorted((int(a), s) for a, s in zip(at, su))] != se:
            out.append(f"slots differ: the English has {se}, the UA {su} by number")
    elif se != su:
        out.append(f"slots differ: the English has {se}, the UA {su}")
    if en.count("%%") != ua.count("%%") or R.SLOT.sub("", en).count("%") != R.SLOT.sub("", ua).count("%"):
        out.append("the percent signs differ")
    return out


def latin_problems(en, ua):
    """English left in the Ukrainian, and commands changed."""
    ce, cu, out = COMMAND.findall(en), COMMAND.findall(ua), []
    known = [[w for w in c.split()[:2] if w[0] == "/" or w.strip(".") in SUBCOMMANDS] for c in ce + cu]
    if known[:len(ce)] != known[len(ce):] or any(c not in en for c in cu):
        out.append(f"commands differ: the English has {ce}, the UA {cu}")
    typed = set(re.findall(r"[A-Za-z]+", " ".join(TYPED.findall(en)))) | (CHOICES if ce else set())
    have = set(re.findall(r"[A-Za-z]+", R.words(en)))
    have |= {w.capitalize() for w in have & {"shift", "ctrl", "alt"}}      # "shift-drag": «з Shift»
    have |= {"Esc"} if "Escape" in have else set()
    for phrase in KEPT:
        ua = ua.replace(phrase, " ") if phrase in en else ua
    left = [w for w in re.findall(r"[A-Za-z]{2,}", COMMAND.sub(" ", R.words(ua))) if w not in have & (NAMES | typed)]
    return out + (["English left: " + ", ".join(dict.fromkeys(left))] if left else [])


def letter_problems(en, ua):
    out, plain = [], R.CODES.sub("", ua)
    if re.search(r"[ыэёъ]", ua, re.I):
        out.append("a Russian letter (ы э ё ъ)")
    alone = set(ALONE.findall(R.words(ua))) - set(ALONE.findall(R.words(en)))
    if alone or re.search(r"[A-Za-z][Ѐ-ӿ]|[Ѐ-ӿ][A-Za-z]", R.words(ua)):
        out.append("a Latin letter inside a Ukrainian word" + (", or alone: " + " ".join(sorted(alone)) if alone else ""))
    new = sorted({c for c in plain if ord(c) > 126 and not ("Ѐ" <= c <= "ӿ") and c not in MARKS and c not in en})
    if new:
        out.append("marks the English does not have: " + " ".join(new))
    boxes = sorted({c for c in plain if c != "\n" and not font_draws(c)})
    if boxes:
        out.append("our font has no " + " ".join(f"{c} (U+{ord(c):04X})" for c in boxes))
    return out


def banned_problems(ua):
    from test_banned_words import BANNED
    return [f"banned word «{m.group(0)}»: use {use}" for rx, (use, _) in BANNED.items() for m in [re.search(rx, ua, re.I)] if m]


def check(key, en, ua):
    """What makes `ua` unfit as the Ukrainian of the key `en`."""
    info, en, ua = R.INFO.get(key, {}), R.tail(en), fix(en, ua)
    if ua == en:
        return ["the same as the English"]
    out = [] if K.CYR.search(ua) or ua == "№%d" else ["no Ukrainian letters"]      # "2nd" is «№2»: no gender
    out += slot_problems(en, ua)
    for name, rx in (("colour codes and pictures", R.CODES), ("{places}", re.compile(r"\{\w+\}"))):
        if sorted(rx.findall(en)) != sorted(rx.findall(ua)):
            out.append(f"{name} differ: the English has {rx.findall(en)}, the UA {rx.findall(ua)}")
    if en.count("\n") != ua.count("\n"):
        out.append(f"line breaks: the English has {en.count(chr(10))}, the UA {ua.count(chr(10))}")
    out += latin_problems(en, ua) + letter_problems(en, ua) + banned_problems(ua)
    if any(u["role"] == "one" for u in info.get("uses", ())) and re.search(r"\b(?:один|одна|одне|одного|одну)\b", ua, re.I):
        out.append("the form for 1 is also shown for 21 and 31: no «один/одна»")
    if info.get("heading") and not re.match(r"[^:]+: [^a-zа-яіїєґ]", ua):
        out.append("a settings heading keeps \"X: Y\", Y with a capital letter")
    if info.get("box") and R.length(ua) > info["box"]:
        out.append(f"{R.length(ua)} letters, its box holds {info['box']}")
    return out


# ── The check of all texts together ──────────────────────────────────────────────────────────

AGAIN, AGAIN_TRY = "summon again", "summon again (try %d)"


def together(rows, ua_of):
    """[(key, [problem])] of rows that are fine alone but not with the others. rows: {key: English}; ua_of: {key: UA}
    of the texts that passed check()."""
    key_of, bad = {en: k for k, en in rows.items()}, {}
    again = True
    while again:                                               # a refused trio may break one that shares a form
        again = False
        for key, en in rows.items():
            for trio in R.INFO[key]["trios"]:
                keys = [key_of.get(e) for e in (trio[0], R.FEW + trio[1], trio[1])]
                ok = [k in ua_of and k not in bad for k in keys]
                for k, good in zip(keys, ok):
                    if good and not all(ok):
                        bad[k], again = [f"the plural of {trio[0]!r} needs all three forms: one, few and many"], True
    first, tried = key_of.get(AGAIN), key_of.get(AGAIN_TRY)
    if tried in ua_of and not (first in ua_of and ua_of[tried].startswith(ua_of[first])):
        bad.setdefault(tried, []).append(f"must start with the Ukrainian of {AGAIN!r} (Wuber looks for it)")
    seen = {}
    for key, en in rows.items():
        if R.INFO[key].get("label") and key in ua_of:
            if ua_of[key] in seen:
                bad.setdefault(key, []).append(f"two settings rows with one name: {seen[ua_of[key]]!r} has it too")
            seen.setdefault(ua_of[key], en)
    return list(bad.items())
