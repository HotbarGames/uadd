"""Reads WoW Forever Fitness's texts for UADD_WoWForeverFitness: a config over tools/lua_literals.py and
tools/wff_chains.py. WoW Forever Fitness has no licence file: all rights reserved.

Nothing here names its English. A row is one text as the addon draws it, keyed Code.<hash> of that English:
  - a string literal shown as it is;
  - a glued line (lessons 6, 15): a `..` chain folded into one template (tools/wff_chains.py: literals side by side
    and colour constants folded, every other part a %s slot, its sort in tools/wff_rules.py SORTS). Its literals are
    no rows of their own. Split at its line breaks, but the popups in WHOLE, whose sentences run over hard line
    breaks (map hazard 5): one row for the whole text;
  - a workout text ("<count> <exercise>" lines, saved and compared English, lesson 14): one row per exercise name and
    one per count form (QTY, made-up templates of ours), never the whole text;
  - an upper-cased header (string.upper on a category name; Lua leaves Cyrillic as it is): the name's upper-case
    English as its own row, its UA in capitals (UPPER_FIELDS).
Left out, with the reason `python3 tools/wff_source.py all` prints (for a look, never into a tracked file):
FlightTimes.lua (numbers per flight node); EXCLUDE (the patch-notes and "WoW Forever Keeps" popups: news, lesson 43,
the lead keeps both English; the exercise alias table: lookup keys; debug lines); fields never drawn (HIDDEN: the
library's names, no code reads them; the F.A.Q.'s search keywords); outgoing chat and addon messages (OUTGOING, the
guild-news tag: others read them); the theme's `Try` labels; what tools/lua_literals.py and tools/wff_rules.py keep
find no text.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import lua_literals as LL  # noqa: E402
import luatok  # noqa: E402
import news_texts as N  # noqa: E402
import wff_rules as R  # noqa: E402
from wff_chains import chains, enclosing, template, tokens  # noqa: E402

FOLDER, TOC = "WoWForeverFitness", "WoWForeverFitness.toc"
FILES_OUT = ("FlightTimes.lua",)          # flight times per node: numbers only, nothing shown
# Line ranges (first, last) left out, lines of WoW Forever Fitness 1.3.0 (2026-12-15).
EXCLUDE = {
    "Core.lua": [(110, 140),              # the guild-post sender and its breadcrumb (debug)
                 (255, 266),              # the blocked-action report (debug)
                 (868, 909),              # the patch-notes popup (news, lesson 43)
                 (986, 1026)],            # the "WoW Forever Keeps" promo popup and /wffkeeps (lead: stays English)
    "Workouts.lua": [(1129, 1160)],       # exercise aliases: lookup keys, never drawn
    "LiveFeed.lua": [(555, 580),          # the receiver's reject reasons (debug counters)
                     (1662, 1672)],       # /wfffeed debug
}
HIDDEN = {"N", "keywords"}                # fields never drawn: library names (no code reads them), F.A.Q. search words
OUTGOING = {"GuildSay", "GuildSayLater", "PostGuildNow", "WFF_SendGuildAnnouncement", "WFF_QueueGuildPost",
            "SendChatMessage", "SendAddonMessage", "WFF_Feed"}
QUIET = {"Try"}                           # the theme's error-report labels
# Capital words that read like keys but are drawn: the role popup's two buttons (WFF_ROLE_SELECT). The same words as
# role codes elsewhere stay out (their own lines are key-like); a button's text is never read back by its code.
SHOWN_KEYS = {("MainSystem.lua", "button1="), ("MainSystem.lua", "button2=")}
NEWS_TAG = re.compile(r"^\[WFF NEWS\]")
# Popups whose sentences run over hard line breaks: one row for the whole text (file -> line ranges).
WHOLE = {"Core.lua": [(914, 985)], "MainSystem.lua": [(90, 130), (460, 500)]}
WORKOUT_FILES = {"Workouts.lua", "Database.lua", "Events.lua", "Endurance.lua", "Profession.lua", "PvP.lua",
                 "MainSystem.lua", "ForgePathLink.lua"}
# Core.lua WFF_GetScaledWorkout rescales every count at run time (difficulty), so a whole workout text is never a row:
# the module reads each line by its form (UADD_WoWForeverFitness/Workout.lua), which must know every form here.
QTY_LINE = re.compile(r"^(\d+)(x\d+s?|s| Seconds?| Miles?|) (?=[A-Z])(.+)$")
# The count forms of a workout line: made-up templates of ours (no English of the addon), keyed like the rest.
QTY = {"x": "%dx%d %s", "xs": "%dx%ds %s", "s": "%ds %s", "": "%d %s", " Second": "%d Second %s",
       " Seconds": "%d Seconds %s", " Mile": "%d Mile %s", " Miles": "%d Miles %s"}
QTY_PLAIN = {"%d %s", "%dx%d %s"}         # forms with no letter of a unit: filled as they are (Workout.lua PLAIN)
# A template that starts with a label and its colon, then a slot ("Label: %s", "|cff...Label:|r %s (%s)").
LABEL = re.compile(r"^(?:\|c[0-9a-fA-F]{8})?([A-Za-z0-9][A-Za-z0-9' ./+-]*?):(?:\|r)? %s")
# Not a card row's label: a slot's own text, a tooltip or chat line, a button, a bar.
TWINS = {"Code.bb93d466"}        # "<earlier output>Played: ..." (UI.lua account roster): also its own line alone
HIDDEN_LABELS ={"pick", "step", "Sound", "Four-hit drum rhythm", "Includes", "Quest XP earned", "DEADPOOL", "DEATHROLL",
                 "Bet now", "Guess the number", "Your bet", "Level XP", "XP", "Reward"}
BOSS_HEAD =re.compile(r"^[A-Z]+ BOSS$")
UPPER_FIELDS = {("FAQ.lua", "category="), ("Achievements.lua", "Category="), ("Database.lua", "Category=")}


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def files(addon):
    return [f for f in LL.toc_files(addon, TOC) if f not in FILES_OUT]


def wanted(f, line):
    return not any(a <= line <= b for a, b in EXCLUDE.get(f, []))


def whole(f, line):
    return any(a <= line <= b for a, b in WHOLE.get(f, []))


def workout_rows(en):
    """[(English, kind)] of one workout text: each exercise name ("name"), each count form ("qty"), boss heads."""
    out = []
    for line in en.split("\n"):
        line = line.strip()
        m = QTY_LINE.match(line)
        if m:
            g = m.group(2)
            form = ("xs" if g.endswith("s") else "x") if g.startswith("x") else g
            out += [(m.group(3), "name"), (QTY[form], "qty")]
        elif BOSS_HEAD.match(line):
            out.append((line, "name"))
        elif line:
            return None                  # not a workout text
    return out or None


def chain_rows(f, t, info):
    """([(English, line, reason or '', ctx, "chain")], token indexes of the chains' pieces) of one file."""
    out, piece = [], set()
    for pieces, parts, ops in chains(t):
        piece.update(pieces)
        rows = [info[i] for i in pieces]
        if not rows:
            continue
        line = rows[0][1]
        left = next((r[2] for r in rows if r[2] and not r[2].startswith("key-like") and r[2] != "path"), "")
        ctx = next((r[3] for r in rows if r[3]), "")
        bracket, name = enclosing(t, ops[0])
        if bracket == "[":
            left = left or "table key"
        elif bracket == "(" and name in LL.SKIP_CALLS:
            left = left or "call " + name
        en = template(parts)
        if en is None:
            out.append(("", line, "glued: a % in a piece", ctx, "chain"))
        elif left or NEWS_TAG.match(en):
            out.append((en, line, left or "outgoing guild news", ctx, "chain"))
        else:
            out += [(x, line, "", ctx, "chain") for x in ([en] if whole(f, line) or "\n" not in en else en.split("\n"))]
    return out, piece


def scan(addon, f):
    """[(English, line, reason or '', ctx, kind)] of one file: literals, chains, workout names, upper heads."""
    path = Path(addon) / f
    t = tokens(path)
    strs = [i for i, x in enumerate(t) if x[0] == luatok.STR]
    info = dict(zip(strs, LL.literals(path)))      # token index -> (value, line, left, ctx)
    out, piece = chain_rows(f, t, info)
    for i in strs:
        if i in piece:
            continue
        en, line, left, ctx = info[i]
        w = workout_rows(en) if not left and f in WORKOUT_FILES else None
        if w:
            out += [(x, line, "", ctx, kind) for x, kind in w]
            continue
        out.append((en, line, left, ctx, "lit"))
        if not left and (f, ctx) in UPPER_FIELDS and en != en.upper():
            out.append((en.upper(), line, "", ctx, "upper"))
    return out


def reason(f, en, line, left, ctx, kind):
    """'' when the text is a row, else why it is left out."""
    if not wanted(f, line):
        return "line left out"
    if left and not (left.startswith("key-like") and (f, ctx) in SHOWN_KEYS):
        return left.split(" ")[0]
    if ctx.rstrip("=") in HIDDEN:
        return "field never drawn"
    if ctx in OUTGOING:
        return "outgoing chat or addon message"
    if ctx in QUIET:
        return "error-report label"
    if NEWS_TAG.match(en):
        return "outgoing guild news"
    if kind == "qty":                    # our own form: a row when it has a unit (seconds, miles), however short
        return "no words" if en in QTY_PLAIN else ""
    kept, why = R.keep("Code." + H.djb2(en), en, ctx)
    return "" if kept else why


def source(addon):
    """(rows, why). rows: (key, English, batch, [(file, line)], note) in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why = {}, {}
    for f in files(addon):
        for en, line, left, ctx, kind in scan(addon, f):
            key = "Code." + H.djb2(en)
            r = reason(f, en, line, left, ctx, kind)
            if r:
                why[r] = why.get(r, 0) + 1
            elif key in found:
                found[key][3].append((f, line))
            else:
                found[key] = [key, en, R.batch_of(f, line, ctx, kind, en), [(f, line)], R.note(key, f, ctx, kind)]
    rows = N.drop(list(found.values()))
    if len(rows) < len(found):
        why["news"] = len(found) - len(rows)
    rows += labels(rows)
    return R.split(sorted(rows, key=lambda r: r[2])), why


def labels(rows):
    """Rows of the label alone ("<label>:" with the colon and value left off) for each template that starts with one.
    The addon's card lists (WFF_CreateRowList, UI.lua WFF_SplitRow) cut "<label>: <value>" at the colon and draw the
    label and the value as two texts: the template never fits either, but Words.lua Dressed asks "<label>" + ":"."""
    have = {r[0] for r in rows}
    out = []
    for key, en, batch, places, _ in rows:
        if key == "Code.beb9d21b":                       # the value cell of "Account Played" (drawn apart from its label)
            k = "Code." + H.djb2(en.split(": ", 1)[1])
            if k not in have:
                have.add(k)
                out.append([k, en.split(": ", 1)[1], batch, list(places), "the played-time value of a card row"])
        if key in TWINS and en.startswith("%s"):         # the card's line alone, when the page splits the text at "\n"
            k = "Code." + H.djb2(en[2:])
            if k not in have:
                have.add(k)
                out.append([k, en[2:], batch, list(places), "the line alone (the code glues earlier lines before it)"])
        m = LABEL.match(en)
        if not m or m.group(1) in HIDDEN_LABELS:
            continue
        k = "Code." + H.djb2(m.group(1))
        if k not in have:
            have.add(k)
            out.append([k, m.group(1), batch, list(places), "label of a card row (the text before its colon)"])
    return out


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] == "all":
        for f in files(a):
            for en, line, left, ctx, kind in scan(a, f):
                r = reason(f, en, line, left, ctx, kind)
                print(f, line, H.djb2(en), r or "KEEP", kind, ctx, repr(en)[:90])
    else:
        rs, w = source(a)
        for r in rs:
            print(r[2], r[0], repr(r[1])[:80], r[3][:2], r[4][:40])
        print(w)
