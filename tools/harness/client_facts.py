"""What the harness assumes about the client's fonts, and what the real client recorded.

UADD/Probe.lua runs once per session in the game and saves facts about fonts in UADD_DB.health.probe (the
owner only logs in; the game writes the file at logout). tools/test_client_facts.py compares each recorded
fact with FACTS below: a mismatch means the harness models the client wrong, as when it dropped a hand-set
file on SetFontObject and boxes in tooltips reached the owner (docs/LESSONS4.md, lesson 44).

FACTS: {fact: (what the harness assumes, note)}. Where the client differs, fix the harness model
(tools/harness/wow_widgets.lua, wow_fontfam.lua), then the value here. INFO_ONLY facts are recorded, not
compared. Standard library only.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import missed  # noqa: E402  (find_files, parse: the same finder and reader as tools/missed.py)

FACTS = {
    "keepsFileOverObject": (True, "wow_widgets.lua: SetFont marks a FontString or EditBox __hand, and "
                                  "SetFontObject then sets the object but keeps the hand-set file (lesson 44)"),
    "otherThenBackKeepsFile": (True, "same model: another object, then back, keeps the hand-set file"),
    "nilKeepsFile": (True, "SetFontObject(nil) has no object file to copy, so the file stays"),
    "nilClearsObject": (True, "SetFontObject(nil) sets __fontObject to nil"),
    "objectPath": ("fonts\\frizqt__.ttf", "GameTooltipText:GetFont(), lower case, \\ (wow_fontfam.lua); "
                                          "with ClassicUA: CUA_FACTS"),
    "objectReportsLatin": (True, "GetFont on the family shows only its Latin file"),
    "fsPath": ("fonts\\frizqt__.ttf", "a FontString on GameTooltipText reports the object's file"),
    "fsReportsLatin": (True, "same"),
    "setFontReturnsFS": ("true", "Widget:SetFont returns true when the file exists"),
    "setFontReturnsMissing": ("false", "Widget:SetFont returns false for a file the client lacks"),
    "setFontReturnsObject": ("none", "a font object's SetFont returns nothing (lesson 2)"),
    "hasFontFamily": (True, "boxes_by.lua: CreateFontFamily makes a family; one with a Cyrillic member draws "
                            "Cyrillic (ForeverDungeonJournal's ForeverDJ_* fonts)"),
}
INFO_ONLY = {"widthObject", "widthFriz", "widthCyr", "widthNormal", "build", "at"}   # harness: #text * 6 for all three
# With ClassicUA's override_system_fonts on (its default), GameTooltipText inherits ClassicUA's file from Tooltip_Med
# (the client's probe, 2026-12-12; wow_fontfam.lua models it). The probe marks that setup: cuaFonts, read at load
# (STANDARD_TEXT_FONT is ClassicUA's file, set by the same fonts.prepare). A probe from an older UADD has no mark: its
# setup is read from objectPath, and the other object facts must then match that setup.
CUA_FONT = "interface\\addons\\classicua\\assets\\frizqt_ua.ttf"
CUA_FACTS = {"objectPath": CUA_FONT, "fsPath": CUA_FONT}


def cua_setup(probe):
    """True when the probe's client ran ClassicUA's font override (its mark, else inferred from objectPath)."""
    if "cuaFonts" in probe:
        return probe["cuaFonts"] is True
    return probe.get("objectPath") == CUA_FONT

# ── The render oracle's model of the client's font objects (render_oracle.lua) ─────────────────────────────────
# Assumed from the client's FontStyles.xml / Fonts.xml (not read: they ship inside the game's archive), not yet
# probed: each game object (key) inherits live from the shared object (value) that ClassicUA's
# override_system_fonts re-fonts; every name on either side is a FontFamily (one file per alphabet). A line with
# Cyrillic letters on a family is drawn whole in its Cyrillic member (docs/LESSONS6.md lesson 54, LESSONS9.md 70).
GAME_FONT_BASE = {
    "GameFontNormal": "SystemFont_Shadow_Med1", "GameFontHighlight": "SystemFont_Shadow_Med1",
    "GameFontDisable": "SystemFont_Shadow_Med1", "GameFontGreen": "SystemFont_Shadow_Med1",
    "GameFontRed": "SystemFont_Shadow_Med1", "GameFontWhite": "SystemFont_Shadow_Med1",
    "GameFontNormalLeft": "SystemFont_Shadow_Med1", "GameFontHighlightLeft": "SystemFont_Shadow_Med1",
    "GameFontNormalMed1": "SystemFont_Shadow_Med1",
    "GameFontNormalSmall": "SystemFont_Shadow_Small", "GameFontHighlightSmall": "SystemFont_Shadow_Small",
    "GameFontDisableSmall": "SystemFont_Shadow_Small", "GameFontRedSmall": "SystemFont_Shadow_Small",
    "GameFontGreenSmall": "SystemFont_Shadow_Small", "GameFontHighlightSmallLeft": "SystemFont_Shadow_Small",
    "GameFontNormalSmallLeft": "SystemFont_Shadow_Small", "GameFontDisableSmallLeft": "SystemFont_Shadow_Small",
    "GameFontNormalSmall2": "SystemFont_Shadow_Small2", "GameFontHighlightSmall2": "SystemFont_Shadow_Small2",
    "GameFontNormalLarge": "SystemFont_Shadow_Large", "GameFontHighlightLarge": "SystemFont_Shadow_Large",
    "GameFontDisableLarge": "SystemFont_Shadow_Large", "GameFontGreenLarge": "SystemFont_Shadow_Large",
    "GameFontRedLarge": "SystemFont_Shadow_Large",
    "GameFontNormalHuge": "SystemFont_Shadow_Huge1", "GameFontDisableTiny": "SystemFont_Tiny",
    "GameTooltipText": "Tooltip_Med", "GameTooltipTextSmall": "Tooltip_Small",
    "GameTooltipHeaderText": "GameTooltipHeader",
    "QuestTitleFont": "QuestFont_Large", "QuestFontNormalSmall": "QuestFontNormalSmall",
    "ChatFontNormal": "ChatFontNormal", "ChatFontSmall": "ChatFontSmall",
    "NumberFontNormal": "NumberFont_Outline_Med", "NumberFontNormalSmall": "NumberFont_Outline_Med",
}
# A family's members by its Latin file: the file the client draws a line of that alphabet in.
FAMILY_MEMBERS = {
    "fonts\\frizqt__.ttf": {"russian": "fonts\\frizqt___cyr.ttf", "korean": "fonts\\2002.ttf",
                            "chinese": "fonts\\arkai_t.ttf"},
    "fonts\\arialn.ttf": {"russian": "fonts\\arialn.ttf", "korean": "fonts\\2002.ttf",
                          "chinese": "fonts\\arkai_t.ttf"},
    "fonts\\morpheus.ttf": {"russian": "fonts\\morpheus_cyr.ttf", "korean": "fonts\\2002.ttf",
                            "chinese": "fonts\\arkai_t.ttf"},
    "fonts\\skurri.ttf": {"russian": "fonts\\skurri_cyr.ttf", "korean": "fonts\\2002.ttf",
                          "chinese": "fonts\\arkai_t.ttf"},
}
# The object a text with no font of its own is drawn in: chat frames (ChatFontNormal: ARIALN, a family).
DEFAULT_OBJECT = {"chat": "ChatFontNormal", "tooltip": "GameTooltipText", "tooltipHeader": "GameTooltipHeaderText"}


def game_families():
    """Every game font object the oracle treats as a family (both sides of GAME_FONT_BASE)."""
    return set(GAME_FONT_BASE) | set(GAME_FONT_BASE.values()) | {"GameTooltipHeader", "Tooltip_Med", "Tooltip_Small"}


def mismatches(probe):
    """[message] for each recorded fact that differs from FACTS; facts the probe lacks are skipped."""
    out = []
    cua = cua_setup(probe)
    for name, (assumed, note) in sorted(FACTS.items()):
        if name not in probe:
            continue
        if cua and name in CUA_FACTS:
            assumed, note = CUA_FACTS[name], note + "; with ClassicUA's font override (wow_fontfam.lua)"
        got = probe[name]
        if got != assumed:
            out.append("%s: the client says %r, the harness assumes %r: fix the harness model (%s)"
                       % (name, got, assumed, note))
    return out


def probes(files):
    """[probe dict] from each readable UADD.lua in `files` ([(label, path)]); unreadable files are skipped."""
    out = []
    for _label, path in files:
        try:
            with open(path, "rb") as f:
                saved = missed.parse(f.read())
        except (OSError, ValueError):
            continue
        db = saved.get("UADD_DB") if isinstance(saved, dict) else None
        health = db.get("health") if isinstance(db, dict) else None
        probe = health.get("probe") if isinstance(health, dict) else None
        if isinstance(probe, dict):
            out.append(probe)
    return out


def latest_probe(argv=None):
    """The newest probe (largest `at`) in the owner's SavedVariables, or None."""
    found = probes(missed.find_files(argv or []))
    if not found:
        return None
    return max(found, key=lambda p: p.get("at") if isinstance(p.get("at"), (int, float)) else 0)


if __name__ == "__main__":
    p = latest_probe(sys.argv[1:])
    if p is None:
        print("no probe recorded yet (log in once with UADD on, then log out)")
        sys.exit(0)
    bad = mismatches(p)
    print("\n".join(bad) if bad else "every recorded fact matches the harness")
    sys.exit(1 if bad else 0)
