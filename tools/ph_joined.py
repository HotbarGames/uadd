"""The lines PriceHead glues from pieces with .. (or fills with another piece), as the templates UADD_PriceHead looks up.
Used by tools/ph_source.py. PriceHead is MIT (its notice goes with copies).

A row of JOINED: (file, note, pieces). A piece "#<hash>" is a string literal of its code by UADD.Hash (read from the
addon at build time); ("#<hash>", "word") is that literal with its one %s filled by the word; ("#<hash>", None) is that
literal without ", " at its start; any other piece is as it is (a slot, a switch word, a full stop). A lone % of a raw
literal is doubled, as string.format wants it. A row with a piece the addon no longer has is not made: tools/
test_ph_text.py names it (test_every_row_is_made).
"""
import re

import key_text as K

SWITCHES = ("#82f6e63a", "#9e98a1d9", "#f4ca841d", "#a5fa0597", "#482b96da", "#fbb77525")
HAS, HASNT = "#496aedd5", "#d110b986"  # an item is, is not in the prices

JOINED = [
    ("Locale.lua", "a switch's state, a faction or no answer, alone in a slot", [w])
    for w in ("on", "off", "button", "none", "Alliance", "Horde", "commands:")
] + [
    ("Slash.lua", "/ph <switch> on, off", [s, w, "."]) for s in SWITCHES for w in ("on", "off")
] + [
    ("Slash.lua", "/ph reminder", ["#e238cc9a", w, "."]) for w in ("#fb477bbd", "#4817e02b")
] + [
    ("Locale.lua", "/ph state", ["#4dcd78b8", "#7a176081"]),
    ("Locale.lua", "/ph state", ["#4c04e989", "#28fac5b4"]),
    ("Locale.lua", "/ph state", ["#52241782", "#7ac9920f"]),
    ("Slash.lua", "/ph debug, after the version", ["%d", "#eeeed7b0", "%d", "#b0ada1ba", "%d."]),
    ("Slash.lua", "/ph why", ["#0fac64d4", "%d", "#9144eebf", "%s", "#6b5405a3"]),
    ("Slash.lua", "/ph why", ["#0fac64d4", "%d", "#9144eebf", "%s", "#ecbd35c1"]),
    ("Slash.lua", "/ph why", ["#a0956fba", "%s", "#63213878", HAS, "#abf077fd", "%s", "."]),
    ("Slash.lua", "/ph why", ["#a0956fba", "%s", "#63213878", HASNT, "#abf077fd", "%s", "."]),
    ("Slash.lua", "/ph why, the app data slot", ["%d", "#5a317de7", " of %s %s"]),
    ("Slash.lua", "/ph why, the app data slot", ["#37188d64", " of %s %s"]),
    ("Slash.lua", "/ph why, the scan slot", ["#10c5e662", "%s"]),
    ("Slash.lua", "/ph why", ["%d", "#4f212718", "."]),
    ("Slash.lua", "/ph why", ["%d", "#4f212718", "#a4d5b218", "."]),
    ("Save.lua", "the save button's tooltip", ["#c3e5e843", "%d", "#7c707949", "#2fb84438"]),
    ("Save.lua", "the save button's tooltip", ["#c3e5e843", "%d", " h", "#2fb84438"]),
    ("Scan.lua", "chat", ["#1c9f84e7", "%d", "#5c67146c"]),
    ("Scan.lua", "chat", ["#901880a0", "%d", "#93ad7d59"]),
] + [       # one small word, or a template with one: ph_rules.keep takes such a literal for a key, so it is a row here
    ("Locale.lua", "the end of a loot line in chat: where its price is from", [w])
    for w in ("auction", "vendor", "disenchant")
] + [
    ("Locale.lua", "Inventory, grey, after an item's name", [w]) for w in ("soulbound", "warbound")
] + [
    ("Locale.lua", "Gold Ledger, the second part of a sum: Auction 861, other 157", [w])
    for w in ("other", "repairs", "flights", "trainers", "postage")
] + [
    ("Locale.lua", "Gold Ledger, how old the record is", ["today"]),
    ("Locale.lua", "Gold Ledger, a button: the last 7 or 30 days", ["%dD"]),
    ("Locale.lua", "Trades, a transfer: to an own character or the Warband bank", ["To %s"]),
] + [
    ("Locale.lua", "a date", ["%d " + m])
    for m in ("Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")
]


def hashes():
    """Every literal the rows above are made from."""
    out = set()
    for _, _, pieces in JOINED:
        for p in pieces:
            p = p[0] if isinstance(p, tuple) else p
            if p.startswith("#"):
                out.add(p[1:])
    return out


def text(pieces, literal):
    """The template of one row, or None (a piece is gone). literal: {hash: text}."""
    out = []
    for p in pieces:
        word = None
        if isinstance(p, tuple):
            p, word = p
        if p.startswith("#"):
            p = literal.get(p[1:])
            if p is None:
                return None
            if not K.slots(p):
                p = re.sub(r"%(?!%)", "%%", p)
            if word:
                p = p.replace("%s", word, 1)
        out.append(p)
    return "".join(out)
