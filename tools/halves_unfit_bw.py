"""BigWigs' part of halves_cover.UNFIT (in a file of its own: halves_cover.py is at its size limit).

{template id: why it stays English even with fitting values}; tools/harness/halves.py fails on a missing or stale one.
"""

UNFIT = {
    **{"Code." + k: "a real gap: a game-name slot (n: a spell, a boss) beside another slot; U.Shapes finds a word slot only alone at an end, so the line stays whole English (lesson 9)" for k in ("052fdad3", "1c94b625", "885aec52", "de08f4b3", "0224e678", "c2b40aaf")},
    **{"Code." + k: "stays English by rule: a slot holds our own text (t: a time or an option name BigWigs glues in) or a boss name no source has, which the sample fills with a number" for k in ("0bcc4ddf", "35334cb1", "218080a9", "8f125860", "97fa5876", "521bb8ac")},
    "Code.5f126624": "a real gap: a game-name slot (n: a spell) beside a number slot; U.Shapes finds a word slot only alone at an end, so the line stays whole English (lesson 9)",
    **{"Code." + k: "no Ukrainian for it yet: its review row (local/bw/review_06) is empty; drop this once the text agents fill it" for k in ("313a0748", "b7167844")},
}
