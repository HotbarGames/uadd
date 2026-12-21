"""Sentences and slot texts whose Ukrainian may differ between modules (docs/LESSONS16.md, lesson 109).

Same keys, reasons and rules as tools/word_allow.py (module without UADD_, hash of the normalised English, our
Ukrainian normalised) -> (reason, why); word_allow.py merges this table into its ALLOW. Never the English here.
"""

ALLOW_TEXT = {
    ("EllesmereUI", "272b467d", "символів: %s"): ("SENSE", "a count of letters in a text box, not the player's characters (FitCraft)"),
    ("FitCraft", "272b467d", "%s {персонаж|персонажі|персонажів}"): ("SENSE", "a count of the player's characters (alts) in its totals popout, not letters"),
    ("Mastercraft", "87ee594c", "%s у зоні: %s"): ("SENSE", "a place: the item sits in a zone, not a time «через» as in DBM and EllesmereUI"),
}
