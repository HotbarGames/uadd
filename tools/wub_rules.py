"""UADD_Wuber's tables: which keys of Wuber are left out and why, what each slot holds, which small box a text stands
in, and how the rows are cut into review files. Read by tools/wub_source.py; the checks of a Ukrainian text are in
tools/make_wub_text.py.

To leave a key out add it to STAY, GAME or CODE (with its reason), a news file to NEWS. A key the code holds only as a
plain string ("by variable") is a row unless every place of it is in NOT_DRAWN; DRAWN brings a key back from there.
"""
import re

import news_texts as N

FEW = "plural few: "
BATCHES = []          # [(n, area)]: filled by batches()
SIZE = 600            # rows of one review file, more or less
LEFT, INFO = {}, {}   # {English: reason} of the last source(); {row key: what is known of the row}

# ── Left out ─────────────────────────────────────────────────────────────────────────────────

NEWS = ("UI/WhatsNew.lua",)     # lesson 43; tools/news_texts.py knows the usual names of such files
STAY = {                        # saved or sent to another player
    "Thank you, {driver}! o/": "saved in the settings and whispered to the driver",
    "To get your order faster, wait at an Inn or in a city and I'll come to you.": "put into the chat box and sent",
    "Looking for 2 clickers for Warlock summons!": "posted in guild chat, drawn nowhere",
    "Summoning the next rider, please click the portal!": "said in group chat, drawn nowhere",
    "Summoning %s, please click the portal!": "said in group chat, drawn nowhere",
    "Summoning": "said in group chat, drawn nowhere",
    "uc, under city": "an example of the English words riders type",
    "the pages' frame, not a list": "a code note", "dan rider": "the key of a sample rider",
    " rider is": "a piece of a line no code builds in 2.9.12", " riders are": "the same",
}
# A game name alone: the module asks UALL Forever or ClassicUA for it while the game runs (lesson 9).
GAME = {"zone: Winterspring", "Azeroth", "Eastern Kingdoms", "Kalimdor", "Ritual of Summoning", "Ritual"}
MATCHED = ("how do does did i me my we can could would should will ", "privacy limits limit hidden messages message ")
CODE = {                        # plain strings that are ids, compared or never drawn, though a drawing file holds them
    "by boat", "by zeppelin", "same continent", "not open", "Pop", "Sorry, I have to cancel - thanks anyway", "Lock", "Mode",
}
NOT_DRAWN = ("Core/Perf.lua", "Net/", "Theme/Tokens.lua", "Theme/Anim.lua", "Theme/Widgets.lua", "Drive/", "FX/",
             "Eats/", "UI/Secure.lua", "UI/Bug.lua", "UI/Commands.lua", "UI/Driver/")
DRAWN = {                       # ids of those files that W.L[variable] draws
    # a block's reason (UI/Driver/Messages.lua, Customers.lua)
    "didn't pay", "blocked by hand", "left without paying", "skipped and blocked by hand",
    # what the line tester says (Drive/LineTest.lua why(); ids of Drive/Careful.lua and Drive/Queue.lua)
    "wuber advert", "too long", "price question", "word not understood", "thanks about the past", "no request word",
    "an offer, not a request", "a question", "no asking word", "clear request", "game link", "another place",
    "not a buyer", "asks for a mage's portal", "no place named", "unclear destination", "seller word", "advert phrase",
    "you marked this player's invite as wrong", "you marked these words as a wrong invite",
}
BRANDS = {"Wuber", "WUBER", "VIG", "Uber", "Helper", "EU", "US", "x", "Eats", "OpenMap", "CurseForge", "Discord", "PvE", "PvP", "RP", "OK", "GG"}
CODES = re.compile(r"\|c[0-9a-fA-F]{8}|\|r|\|T[^|]*\|t|\|A[^|]*\|a|\|H[^|]*\|h|\|h|\|n")
SLOT = re.compile(r"%%|%(?:(\d+)\$)?([-+#0]*\d*(?:\.\d*)?[sdifxcgu])")
# Longer texts with a place's name inside (map B, section 7).
PLACE = re.compile(r"\b(?:Undercity|Booty Bay|Ratchet|Orgrimmar|Ironforge|Gadgetzan)\b")


def words(en):
    """`en` without its slots, colour codes, pictures and {places}."""
    return re.sub(r"\{\w+\}", "", SLOT.sub("", CODES.sub("", en)))


def tail(en):
    """The text a key shows: "ctx: text" (W.LC) and "plural few: text" show only the text."""
    head = CONTEXTS.get(en)
    return en[len(FEW):] if en.startswith(FEW) else en[len(head) + 2:] if head else en


CONTEXTS = {}         # {key: its W.LC context}


def left_out(en, info):
    """Why `en` is no row, or "" for a row. info: wub_source.read's."""
    files = {f for f, _ in info["places"]}
    for u in info["uses"]:
        if u["meaning"]:
            CONTEXTS[en] = u["meaning"]
    if files and all(f.endswith(NEWS) or N.is_news(f) for f in files):
        return "news"
    if en in STAY:
        return "saved or sent"
    if en in GAME:
        return "game name"
    if info.get("search") or en.startswith(MATCHED):
        return "search words, only matched"
    if info["seen"] == "name" and en not in DRAWN:
        if info.get("twin"):
            return "drawn only through its W.LC form"
        if en in CODE or all(f.startswith(NOT_DRAWN) for f in files):
            return "never drawn (id, match word, debug, sent in English)"
    if not [w for w in re.findall(r"[A-Za-z]+(?:-[A-Za-z]+)*", words(tail(en))) if not set(w.split("-")) <= BRANDS]:
        return "reads the same"
    return ""


# ── Slots: v a value, f a free name, n a game name, t our own text ───────────────────────────

SORTS = {}            # {English: letters}, by hand, where the code's own words do not tell
KINDS = (             # the first that fits an argument's code wins
    ("t", r"^\(?(?:W\.(?:L\[|Lf\(|LC\(|Plural\()|T\.Code\(\s*W\.L|pauseWord|tabWord|onOff|yesNo|dayText|channelLabel|"
          r"badgeName|glowName|tierName|W\.TierName|waitText|howText|lookLine|W\.UI\.Ordinal|day\(|words\(|K\(\"|\")"),
    ("t", r"\bor W\.L\[|\band W\.L\[|^(?:why|label|item|fareWords|when|words|m\[2\]|m\.section|toggle\.text|lookLine\(.*)$"),
    ("f", r"^table\.concat\((?:names|n\.riders|n\.drivers)|^(?:svc|word|arg)$|^S\(r\.name\)"),
    ("t", r"^table\.concat\(|^tostring\((?:why|miss\.why)\)"),
    ("v", r"^(?:live|newN|favN|usual|tapped|upl|c|sv|summons)$|W\.VERSION|^tostring\((?:at|cur|c|call\(|opts\()"),
    ("n", r"PlaceLabel|^S?\(?(?:rv\.|r\.|d\.|c\.)?(?:dest|place|zone|topPlace)\b|Eats\.ItemName|^dest\(|^(?:from|to)$"),
    ("f", r"ShowName|WhoShown|crewName|^(?:short|who|name|client|drv|payee|payto|payTo|giver|summoner|provider)\b"
          r"|\.(?:short|name|who|summoner|payto|topDriver)$|^short\(|^n?ameOf\("),
    ("v", r"^(?:money|amt|coins|duration|earned|gph|pay|count|num|span|ordinal|N|m|earned|roundMoney|hoursText|"
          r"minutesLeft|tonumber|priceText|fareWords)\(|^W\.(?:Money|Ago|Clean|QueueLength|Locale\.Decimal)|"
          r"Duration\(|^Stow\.Clock|^math\.|^#|^\d|^tostring\(math|^T\.Code\(|/wuber|^Y \.\."),
    ("v", r"^(?:n|mins|rides|total|h|left|count|i|price|pass|idx|stars|pct|need|days|wait|clicks|hours|v|yd|hhmm|streak|"
          r"asked|asking|checking|shards|bty|skipped|casts|got|got2|th|due|auto|wrong|m|s|g|c|x|dur|cap|worth|hrs|open)$"),
    ("v", r"\.(?:rides|total|riders|shards|n|count|asks|places|known|ahead|live|gold|streak|bestHour|at|team|price)$"),
)
KINDS = tuple((letter, re.compile(rx)) for letter, rx in KINDS)


def letter_of(expr):
    return next((letter for letter, rx in KINDS if rx.search(expr)), None)


def slot_letters(en, info):
    """([letter or None], [the code that fills it]) of the slots of `en`."""
    text, over = tail(en), SORTS.get(en, "")
    filled = [u["args"] for u in info["uses"] if u["args"]]
    slots = [m for m in SLOT.finditer(text) if m.group(2)] if filled or not info["uses"] else []
    letters, exprs = [], []
    for i, m in enumerate(slots):
        at = int(m.group(1) or i + 1) - 1
        found = [a[at] for a in filled if at < len(a)]
        if i < len(over):
            letter = over[i]
        elif m.group(2)[-1] != "s" or re.search(r"\|c(?:ff)?$", text[:m.start()]):
            letter = "v"
        else:
            letter = next((x for x in map(letter_of, found) if x), None)
        letters.append(letter)
        exprs.append(found[0] if found else "?")
    return letters, exprs


def sorts(key, en):
    return INFO[key]["letters"] if key in INFO else [None] * sum(1 for m in SLOT.finditer(en) if m.group(2))


# ── Small boxes (map A, section 6) and the row's "#" line ────────────────────────────────────

BOXES = {"Ride": 12, "Trips": 12, "Drive": 12, "Clickers": 12, "Ride here": 20}   # these never shrink nor wrap
SMALL = re.compile(r"\b(?:Pill|Chip|SetChip|Badge|Tag|Segmented|MainButton|SetLabel)\b")
WHERE = (("T.Tip", "tooltip"), ("UI.Toast", "toast"), ("T.Pill", "button"), ("toggleRow", "settings row"),
         ("section", "settings heading"), ("say", "chat line"), ("W.Print", "chat line"), ("T.Segmented", "choice"))


def length(text):
    return len(words(text).strip())


def box_of(en, info):
    """The most letters the Ukrainian may have, or None: a fixed box, or a small one that grows a little."""
    if en in BOXES:
        return BOXES[en]
    if any(SMALL.search(u["ctx"]) for u in info["uses"]):
        return max(14, int(length(tail(en)) * 1.4) + 2)
    return None


def note_of(en, info):
    """What the translator needs, for the row's "#" line."""
    out = [", ".join(f"{f}:{n}" if n else f for f, n in dict.fromkeys(info["places"][:3]))]
    out += [f"+{len(info['places']) - 3} more"] if len(info["places"]) > 3 else []
    if en in CONTEXTS:
        out.append(f'meaning: "{CONTEXTS[en]}"; write only the text after "{CONTEXTS[en]}: "')
    roles = {u["role"]: u["trio"] for u in info["uses"] if u["role"]}
    if en.startswith(FEW):
        out.append("plural: 2, 3, 4, 22... and parts; write only the text")
    elif "one" in roles and "many" in roles:
        out.append("plural: the same text for 1 and for 5: make it fit every number")
    elif roles:
        out.append("plural: 1, 21, 31..." if "one" in roles else "plural: 0, 5-20, 25...")
    ctx = list(dict.fromkeys(u["ctx"] for u in info["uses"] if u["ctx"] not in ("", "W.LWords", "W.Lf")))[:2]
    for i, c in enumerate(ctx):
        ctx[i] = next((f"{word} ({c})" for name, word in WHERE if name in c), c)
    out.append(" / ".join(ctx))
    letters, exprs = info["letters"], info["exprs"]
    out.append(" ".join(f"{i}={x or '?'}:{e if len(e) < 42 else e[:40] + '..'}"
                        for i, (x, e) in enumerate(zip(letters, exprs), 1)))
    out.append(f"box {info['box']}" if info["box"] else "")
    out.append("settings heading: keep \"X: Y\", Y with a capital" if info["heading"] else "")
    out.append("a settings row's name: no other row may have the same Ukrainian" if info.get("label") else "")
    out.append("place name inside: rephrase without it or leave out" if PLACE.search(en) else "")
    out.append({"name": "drawn by variable", "": "not seen in code"}.get(info["seen"], ""))
    out.append("" if info["listed"] else "not in the locale file")
    said = next((u["comment"] for u in info["uses"] if u["comment"]), "")
    out.append(f"code says: {said[:110]}" if said else "")
    return re.sub(r"\s+", " ", "; ".join(x for x in out if x))


def learn(rows):
    """Fill INFO for the rows. rows: {row key: (English, info)}."""
    INFO.clear()
    for key, (en, info) in rows.items():
        info["places"] = [p for p in info["places"] if not p[0].endswith(NEWS)] or info["places"]
        letters, exprs = slot_letters(en, info)
        heading = any(u["ctx"].startswith("section") for u in info["uses"]) and re.match(r"[^:]+: .", en) is not None
        info.update(letters=letters, exprs=exprs, slots="; ".join(exprs), box=box_of(en, info), heading=heading,
                    trios=list(dict.fromkeys(u["trio"] for u in info["uses"] if u["trio"])))
        info["note"] = note_of(en, info)
        INFO[key] = info


# ── Review files ─────────────────────────────────────────────────────────────────────────────

AREAS = (("rider windows", ("UI/Window.lua", "UI/Rider/", "UI/Phone.lua", "UI/Coach.lua", "UI/Clickers.lua", "UI/Map/",
                            "UI/Eats/", "UI/Stow/", "UI/")),
         ("settings", ("UI/Settings/", "UI/QuickSetup.lua", "Theme/Skins/")),
         ("driver windows", ("UI/Driver/",)),
         ("driving lines and commands", ("Drive/", "UI/Commands.lua")),
         ("the rest", ("",)))


def area_of(file):
    """(area number, place inside the area): the longest prefix wins."""
    return max(((len(p), -a, -i) for a, (_, ps) in enumerate(AREAS) for i, p in enumerate(ps) if file.startswith(p)))


def site(info):
    """Where a row stands in the review: (area, order in it, file, line)."""
    if not info["seen"]:
        return (len(AREAS) - 1, 99, "~ not seen in code", 0)
    out = []
    for f, n in info["places"]:
        _, a, i = area_of(f)
        out.append((-a, -i, f, n))
    return min(out)


def groups(names):
    """The rows that stay together: [[(key, English)]]. A plural's one, few and many, and those that share one."""
    key_of, up = {en: key for key, en in names.items()}, {}

    def top(x):
        while up.get(x, x) != x:
            x = up[x]
        return x
    for info in INFO.values():
        for one, many in info["trios"]:
            for en in (FEW + many, many):
                up[top(en)] = top(one)
    out = {}
    for en, key in key_of.items():
        out.setdefault(top(en), []).append((key, en))
    order = {}                                                 # one, few, many of each trio, in this order
    for info in INFO.values():
        for one, many in info["trios"]:
            for en in (one, FEW + many, many):
                order.setdefault(en, len(order))
    return [sorted(g, key=lambda r: order.get(r[1], 0)) for g in out.values()]


def batches(names):
    """The rows in review order: [(key, English, batch, [(file, line)], note)]; sets BATCHES. names: {key: English}."""
    placed = sorted((min(site(INFO[k]) for k, _ in g), g) for g in groups(names))
    out, n, size, held, last = [], 0, SIZE, [], None
    for i, (where, group) in enumerate(placed):
        file, area = where[2], where[0]
        rest = sum(len(g) for w, g in placed[i:] if w[2] == file) if last is None or file != last[2] else 0
        new_file = last is None or file != last[2]
        if n == 0 or size >= SIZE + 150 or new_file and size + rest > SIZE + 150 and size > SIZE // 2:
            n, size = n + 1, 0
            held.append([area, file, area, file])
        held[-1][2:], last = [area, file], where
        for key, en in group:
            places = INFO[key]["places"]
            first = [p for p in places if p[0] == file] or [(file, 0)]
            out.append((key, en, n, first + [p for p in places if p[0] != file], INFO[key]["note"]))
            size += 1
    BATCHES[:] = [(i, AREAS[a][0] + (f" to {AREAS[b][0]}" if a != b else "") + f" ({f} ... {g})")
                  for i, (a, f, b, g) in enumerate(held, 1)]
    return out
