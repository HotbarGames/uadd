"""Step 30 of flow_ofa.py (lesson 5 again, 2026-12-20): every OneForAll place where a word of ours must fit a room,
measured by the client's own glyph widths (tools/data/client_glyphs.json), and the module asked what it shows there.

  * its small-caps titles (UI.SmallCaps: box titles, its list's column heads, page heads), each built as its pinned
    code builds it (SITES; `shapes` checks the code still has them): Caps.lua's answer, read on the next frame;
  * its buff card titles (QoL.lua: a 270-wide card, its title at GameFontNormalLarge 16 from 68 in, no snooze button
    shown) and its flight bar's stop (Flights.lua paint: GameFontNormal 12, room 210 - 7 - 26 - 6 - time - 6 - 22 - 7
    - 4): Fit.Room's answer for each name UALL Forever has (read at test time, never kept).

The rule (UADD_OneForAll/Fit.lua): ours when it fits its real room, or when it is no wider than an English that would
not fit there either (5% and 2 more). The check fails where the module shows English though ours fits by that rule,
or shows ours where it would be cut while the English is not. It counts the English shown, before (the old rule: no
wider than its English, a column head with room beside its arrow) and now. Close calls (within 1.5 px of a limit) are
not judged: the two measures may round apart.
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.dirname(HERE)
if TOOLS not in sys.path:
    sys.path.insert(0, TOOLS)

TOL, PX, NEAR = 1.05, 2, 1.5
LATIN, CYR = "fonts\\frizqt__.ttf", "fonts\\frizqt___cyr.ttf"

# Its small-caps titles: (where, English, big, small, template, parent kind, parent width, how placed, x, y, arrow,
# a close button at its right). How placed: "left" (TOPLEFT/LEFT at x), "center" (LEFT at its parent's CENTER),
# "right" (RIGHT at -4 less its arrow, its dungeon list's right-aligned heads).
LARGE = "GameFontNormalLarge"


def _heads():
    # UI/Dungeons.lua headerCol: a Button w wide, label LEFT 10 / centred / RIGHT; sortable columns get an arrow (16)
    out = []
    for lst, cols in (("dungeons", (("Dungeon", 286, "left", 1), ("Level", 44, "right", 1), ("Zone", 150, "left", 1),
                                    ("Key", 56, "center", 0), ("Quests", 76, "center", 1),
                                    ("Prepare", 76, "center", 0), ("Actions", 100, "center", 0))),
                      ("raids", (("Raid", 286, "left", 1), ("Level", 44, "right", 1), ("Size", 76, "center", 1),
                                 ("Zone", 150, "left", 1), ("Attunement", 72, "center", 0),
                                 ("Quests", 76, "center", 1), ("Actions", 100, "center", 0)))):
        for en, w, how, arrow in cols:
            out.append(("Dungeons.lua %s head" % lst, en, 12, 9, None, "Button", w, how, 10, 0, bool(arrow), 0))
    # UI.ColumnHeader (Widgets.lua): a Frame c.w wide, label LEFT 10 or centred
    for where, cols in (("Books.lua", (("Status", 110, 0), ("Book Title", 300, 0), ("Territory", 60, 1),
                                       ("Zone / Coordinates", 190, 0), ("Actions", 92, 1))),
                        ("Professions.lua", (("Recipe", 500, 0), ("Skill", 80, 0), ("Cost", 140, 0))),
                        ("ProfitUI.lua", (("Recipe", 270, 0), ("Skill", 50, 0), ("Crafts", 60, 0), ("Cost", 110, 0),
                                          ("Sale", 110, 0), ("Profit", 120, 0), ("Margin", 80, 0))),
                        ("SkillUpUI.lua", (("Skill", 80, 0), ("Recipe", 360, 0), ("Crafts", 90, 0), ("Cost", 130, 0),
                                           ("Learn", 160, 0)))):
        for en, w, c in cols:
            out.append((where + " column head", en, 12, 9, None, "Frame", w, "center" if c else "left", 10, 0,
                        False, 0))
    return out


SITES = _heads() + [
    ("HunterPets.lua box", "Modifiers", 15, 11, None, "Frame", 211, "left", 12, -9, False, 0),
    ("HunterPets.lua box", "Family abilities", 15, 11, None, "Frame", 211, "left", 12, -9, False, 0),
    ("HunterPets.lua box", "Where to tame", 15, 11, None, "Frame", 430, "left", 34, -9, False, 0),
    ("HunterPets.lua families", "Supported Families", 14, 10, None, "Frame", 430, "left", 50, -9, False, 0),
    ("HunterPets.lua ranks", "Ranks", 16, 12, None, "Frame", 430, "left", 2, -150, False, 0),
    ("ProfessionRecipes.lua section", "Details", 15, 11, None, "Frame", 400, "left", 12, -9, False, 0),
    ("ProfessionRecipes.lua section", "Reagents", 15, 11, None, "Frame", 400, "left", 12, -9, False, 0),
    ("ProfessionRecipes.lua section", "Recipe", 15, 11, None, "Frame", 400, "left", 12, -9, False, 0),
    ("Welcome.lua title", "OneForAll - Setup", 19, 15, LARGE, "Frame", 600, "left", 52, -14, False, 24),
    ("Dungeons.lua band", "Dungeons", 19, 15, LARGE, "Button", 407, "left", 66, -9, False, 0),
    ("Dungeons.lua band", "Raids", 19, 15, LARGE, "Button", 407, "left", 66, -9, False, 0),
]

# The pinned code each site's numbers come from (lesson 60): gone from the addon, this file needs a look.
SHAPES = {
    "UI/Dungeons.lua": ('local room=(justify=="RIGHT") and 999 or w-4', 'local arrowW=sortKey and 16 or 0',
                        'headerCol(N"Attunement",COL.key-8,COL_W.key+16,"CENTER")',
                        'local COL_W={ name=180, level=44, side=76, zone=150, key=56, quests=76, actions=100, prep=76 }',
                        'tt:SetPoint("TOPLEFT",66,-9)', 'local HALF_W=math.floor(ROW_W/2)'),
    "UI/Widgets.lua": ('else label:SetPoint("LEFT", 10, 0) end', 'UI.CONTENT_W = 988'),
    "UI/Books.lua": ('local COL_W = { status = 110, name = 300, side = 60, zone = 190, actions = 92 }',),
    "UI/HunterPets.lua": ('local bw = math.floor((W - 8) / 2)', 'local W = 430',
                          'ft:SetPoint("TOPLEFT", 50, -9)'),
    "UI/ProfessionRecipes.lua": ('b:SetWidth(400)', 't:SetPoint("TOPLEFT", 12, -9)'),
    "UI/Welcome.lua": ('local W, H = 600, 470', 'title:SetPoint("TOPLEFT", 52, -14)',
                       'close:SetPoint("TOPRIGHT", -12, -12)'),
    "QoL/Buffs.lua": ("local MAXC, CARD_W, CARD_H, GAP, ICON = 4, 270, 64, 6, 46",),
    "Flights.lua": ("local W, PAD, H = 210, 7, 44", "local room = math.max(40, W - PAD - 26 - 6 - tw - 6 - 22 - PAD - 4)"),
}

# Its buff cards' names (QoL.lua PRESETS, WEAPON_ITEMS, POISONS, WARLOCK_STONES, by their ids' game names)
CARDS = ("Demon Skin", "Demon Armor", "Shadow Ward", "Frost Armor", "Ice Armor", "Mage Armor", "Arcane Intellect",
         "Ice Barrier", "Mana Shield", "Dampen Magic", "Amplify Magic", "Power Word: Fortitude", "Inner Fire",
         "Divine Spirit", "Shadow Protection", "Fear Ward", "Mark of the Wild", "Thorns", "Omen of Clarity",
         "Righteous Fury", "Blessing of Might", "Blessing of Wisdom", "Blessing of Kings", "Blessing of Sanctuary",
         "Lightning Shield", "Battle Shout", "Trueshot Aura",
         "Rough Sharpening Stone", "Coarse Sharpening Stone", "Heavy Sharpening Stone", "Solid Sharpening Stone",
         "Dense Sharpening Stone", "Elemental Sharpening Stone", "Rough Weightstone", "Coarse Weightstone",
         "Heavy Weightstone", "Solid Weightstone", "Dense Weightstone", "Minor Wizard Oil", "Lesser Wizard Oil",
         "Wizard Oil", "Brilliant Wizard Oil", "Minor Mana Oil", "Lesser Mana Oil", "Brilliant Mana Oil",
         "Shadow Oil", "Frost Oil", "Instant Poison", "Deadly Poison", "Crippling Poison", "Mind-numbing Poison",
         "Wound Poison", "Spellstone", "Greater Spellstone", "Major Spellstone", "Lesser Firestone", "Firestone",
         "Greater Firestone", "Major Firestone")
CARD_ROOM = 270 - 68                  # Cards.lua LEFT: its title from 68 in, no snooze button shown
CLOCK = "2:15"                        # its flight bar's time (Flights.lua fmt) at 14


class Glyphs:
    def __init__(self, table):
        self.f = table["fonts"]
        self.size = table.get("size") or 20

    def width(self, text, size, font):
        own, cyr = self.f[font]["widths"], self.f[CYR]["widths"]
        box = self.f[font].get("box") or self.size * 0.5
        s = 0.0
        for ch in text:
            w = own.get(str(ord(ch)))
            if w is None:
                w = cyr.get(str(ord(ch)), box)
            s += w
        return s * size / self.size

    def caps(self, text, big, small, font):
        """UI.SmallCaps: each word's first letter at big, the rest in capitals at small, a gap between words."""
        gap = int(small * 0.35 + 0.5)
        words = text.split()
        w = sum(self.width(x[0].upper(), big, font) + self.width(x[1:].upper(), small, font) for x in words)
        return w + gap * (len(words) - 1)


def room_of(site):
    _, _, _, _, _, kind, pw, how, x, _, arrow, close = site
    a = 16 if arrow else 0
    if how == "right":
        return 999
    if how == "center":
        return pw - 4 - a
    return pw - x - 4 - a - ((close + 12 + 4) if close else 0)


def verdict(uk, room, en):
    """Fit.lua's rule: ours within its room, or no wider than an English that would not fit there either."""
    return uk <= room + PX or (uk <= en * TOL + PX and en > room + PX)


def near(uk, room, en):
    return abs(uk - room - PX) < NEAR or abs(uk - en * TOL - PX) < NEAR or abs(en - room - PX) < NEAR


def old_caps(site, uk, en):
    """Caps.lua before 2026-12-20: no wider than its English; a dungeon list head: its column less 4 and an arrow."""
    if uk <= en * TOL + PX:
        return True
    return site[5] == "Button" and site[0].endswith("head") and uk + 16 <= site[6] - 4


def q(s):
    """A Lua string literal of s, plain ASCII (each other byte of its UTF-8 as a decimal escape)."""
    return '"' + "".join(chr(b) if 32 <= b < 127 and b not in (34, 92) else "\\%d" % b
                         for b in s.encode("utf-8")) + '"'


def lua_cases(cards, flights, clock_w):
    lua_str = q
    rows = []
    for i, s in enumerate(SITES):
        rows.append("{ i = %d, en = %s, big = %d, small = %d, tpl = %s, kind = %s, pw = %d, how = %s, x = %d, y = %d, "
                    "arrow = %s, close = %d }" % (i + 1, lua_str(s[1]), s[2], s[3], lua_str(s[4]) if s[4] else "nil",
                                                  lua_str(s[5]), s[6], lua_str(s[7]), s[8], s[9],
                                                  "true" if s[10] else "false", s[11]))
    names = []
    for kind, lst, font, room in (("card", cards, LARGE, CARD_ROOM), ("flight", flights, "GameFontNormal",
                                                                     max(40, 132 - clock_w))):
        for en, uk in lst:
            names.append("{ kind = %s, en = %s, uk = %s, font = %s, room = %g }" % (
                lua_str(kind), lua_str(en), lua_str(uk), lua_str(font), room))
    return "HARNESS.ofa.roomCases = { caps = {%s}, names = {%s} }" % (",\n".join(rows), ",\n".join(names))


def names():
    """(cards, flights): [(English, Ukrainian)] for the names UALL Forever has; ([], []) without it."""
    import game_names_src as G
    got = G.uallf_names()
    cards = [(en, got[en][0]) for en in CARDS if en in got and got[en][1] in ("item", "spell")]
    flights = []
    try:
        import ofa_source
        src = open(os.path.join(ofa_source.addon_dir(), "Data", "FlightPaths.lua"), encoding="utf-8").read()
    except Exception:  # noqa: BLE001
        return cards, flights
    seen = set()
    for full in re.findall(r'^\s*\["([^"]+)"\]=\d+,', src, re.M):
        en = full.split(", ")[0]
        if en not in seen and en in got and got[en][1] == "zone":
            seen.add(en)
            flights.append((en, got[en][0]))
    return cards, flights


def shapes():
    """The pinned code lines SITES rests on that are gone ([] when all there); None when OneForAll is not there."""
    try:
        import ofa_source
        root = ofa_source.addon_dir()
    except Exception:  # noqa: BLE001
        return None
    missing = []
    for f, want in SHAPES.items():
        p = os.path.join(root, *f.split("/"))
        if not os.path.isfile(p):
            return None
        code = open(p, encoding="utf-8").read()
        missing += ["%s: %s" % (f, s) for s in want if s not in code]
    return missing


def judge(g, got, cards, flights, clock_w):
    """[(name, ok, detail)] from the module's answers (got: {caps = {i: {ours, uk}}, names = {en..kind: ours}})."""
    out, wrong = [], []
    count = {"caps": [0, 0, 0, 0], "card": [0, 0, 0, 0], "flight": [0, 0, 0, 0]}   # cases, EN before, EN now, ours ok
    for i, s in enumerate(SITES):
        r = got["caps"].get(i + 1)
        if not r or not r.get("uk"):
            continue
        uk = g.caps(r["uk"], s[2], s[3], CYR)
        en = g.caps(s[1], s[2], s[3], LATIN)
        room = room_of(s)
        c = count["caps"]
        c[0] += 1
        c[1] += not old_caps(s, uk, en)
        c[2] += not r["ours"]
        want = verdict(uk, room, en)
        if not near(uk, room, en) and bool(r["ours"]) != want:
            wrong.append("%s %s: %s, ours %.0f room %.0f en %.0f" % (s[0], s[1], "ours" if r["ours"] else "English",
                                                                   uk, room, en))
    for kind, lst, size, room in (("card", cards, 16, CARD_ROOM), ("flight", flights, 12, max(40, 132 - clock_w))):
        for en_t, uk_t in lst:
            r = got["names"].get(kind + ":" + en_t)
            if r is None:
                continue
            uk, en = g.width(uk_t, size, CYR), g.width(en_t, size, LATIN)
            c = count[kind]
            c[0] += 1
            c[1] += not (uk <= room + PX or uk <= en * TOL + PX)
            c[2] += not r
            want = verdict(uk, room, en)
            if not near(uk, room, en) and bool(r) != want:
                wrong.append("%s %s: %s, ours %.0f room %.0f en %.0f" % (kind, en_t, "ours" if r else "English",
                                                                       uk, room, en))
    facts = "; ".join("%s %d: English %d before, %d now" % (k, v[0], v[1], v[2]) for k, v in count.items())
    out.append(("every OneForAll room: ours where it fits its real room or is no wider than an English that does "
                "not fit either; English only where ours would be cut (" + facts + ")", not wrong,
                facts + (" | wrong: " + "; ".join(wrong[:8]) if wrong else "")))
    return out, count
