"""What's New, News and changelog texts: UADD never translates them (lesson 43, docs/LESSONS4.md).

Our update always comes after the addon's, so players have seen its news in English already, and each news line
would cost drift work on every update for nothing. So these texts stay the addon's own English (on, held, off),
the extractors and generators leave them out, and drift does not list them.

  is_news(rel)       a file of the addon that holds only news (WhatsNew.lua, News.lua, Changelog.lua, ...)
  news_only(where)   a text whose every place [(file, line), ...] is in such a file
  drop(rows)         generator rows [key, English, batch, where, note] without the news-only ones
  news_row(mod, r)   a drift row (tag, key, English, where) of news: its file, or a text in TEXTS
TEXTS: per module, texts outside a news file that only a news window or an update chat line shows. By English
for a licence-allowed addon, by the key our data uses (a hash) for the others: never another addon's English.
A label in another window that only opens the news ("What's new" in a menu) is not news: it stays ours.
A fixed one-line chat notice that a new version is out, or that the addon was updated to X, is not news either:
it tells no changes, so it stays ours (KEEP), also when the addon keeps it in its news file.
Mastercraft keeps its news in the locale tables (Locales/ru.lua), under headings that say "What's new", and its
window in Help.lua (WHATS_NEW, /mc new): no news file by name. mc_news(rows, addon) finds them: a text under
such a heading that no other Mastercraft file (not Locales/, not Help.lua) also shows. TEXTS holds their keys
(hashtext.key of the English, as our data keys it) so drift, which has no headings, skips them too;
`python3 tools/news_texts.py mc-keys` prints the keys of the installed addon, and make_mc_text.py fails while
TEXTS lacks one.
Standard library only.
"""
import re
import sys
from pathlib import Path

FILE = re.compile(r"(?i)(?:^|/)(?:whats?_?new[^/]*|news|changelog[^/]*)\.(?:lua|xml)$")

# Modules whose TEXTS and KEEP are keys of the English (hashtext.key), matched also on a row's English.
HASHED = ("UADD_Mastercraft",)
MC_HEAD = re.compile(r"(?i)what'?s new|changelog")
MC_MIXED = ("Settings, What's new, error report, confirm",)    # a section of many topics: only its sub-headings count

# Mastercraft 2.3.2: keys (hashtext.key) of the texts mc_news finds; regenerate with `mc-keys`. Keys only: its
# English is all rights reserved and never goes in this repo. 2.3.2 added 14, all under its "What's New 2.3.2"
# headings (the 2.3.2 news and its website / Instagram / Discord block). 2.3.7 added 4, 2.3.9 added 5 (the two lines before those), 2.4.7 added 18 (the three lines before the last two),
# 2.4.9 added 9 (the two lines before the last ones), 2.5.4 added 28 (the last lines).
# 2.4.7 dropped 6:c5380ebb: that word is now also a price-source label on a settings page, so it is ours.
MC_KEYS = """
    101:4558d96e 115:bef3be1b 119:051bd7d7 119:c01d4ad5 11:7b8d0ffd 12:08ad750a
    13:4e8b1348 13:94fee7c1 13:f57c1145 14:6a9ce763 14:71549482 14:c7c8fcd9
    15:10578155 15:10cdb7fa 15:326bf56f 15:36b70853 15:8c310b62 16:05117fcd
    16:72471091 16:78ff7868 16:a5db92cf 16:bbf357fe 17:6bd0c2b1 17:7ab57e71
    18:0826a73e 18:1014e58b 18:60e4e1b4 18:8538caf9 18:9cb41406 18:a9ec225f
    18:be11ff1b 18:c7c29570 18:d10d5f12 19:a330b889 19:f0bc0d91 204:bb84537b
    20:0445afdd 20:3a58769a 20:44ca2c4c 20:52662cac 20:608b7a7c 20:8121b85a
    20:e5242020 21:5b24afa9 21:7192c995 21:a7ac395a 22:28e81b23 22:4f5fad68
    22:55edad58 22:5834a5da 22:f4c087d0 23:13549031 23:1e9f44b0 23:6c84ee00
    23:7de753ab 23:84fa0df8 23:b39a0f63 23:d7246b71 23:ef7c6967 23:f45b08fa
    24:0a59406a 24:3ac52d23 24:603e0f44 24:6caf3d55 24:9f59a226 24:e8f04f38
    24:f1de71c0 24:fc8161f3 25:0b337535 25:37a611b6 25:7a0c2c43 25:b39320b2
    25:c5502551 26:0fb1bba9 26:0fdf82fa 26:10a0512d 26:2b88bf1d 26:371354a8
    26:3aa47d4b 26:89089048 26:ee57e4e7 27:4610f09a 27:7a5ce31d 27:8c4ea9ad
    27:ed134011 27:fc8291d1 28:0efd9852 28:32ddf6b6 28:4590833e 28:5175f44d
    28:880e6d2a 28:9aa63da4 28:a64c28b1 28:f8c05fa8 29:ce048316 29:e6691e84
    29:ece3b6b1 29:fdccce5b 30:131e17b4 30:9d60b636 30:fb9fb1ed 322:8a361c43
    32:754ed31d 32:828a35de 32:c8106202 33:79819b55 33:fd592867 34:24cd80b3
    35:64856479 35:a5b9eef2 35:cb9db41a 35:fa8949ac 36:4efa5b39 36:80346ab2
    36:8eaf3994 37:0845e29d 39:c88a9963 40:ce256e63 44:f12fe122 44:f334b869
    53:637fe955 54:f87a0a08 58:d8a47478 60:d1570092 66:058b0121 66:16d39f2b
    68:1c8aa244 70:6d6f37f5 77:46b2190f 7:14ff1d25 7:737e9d6d
    84:84d3ee26 8:05fa0083 8:323b4a83 96:7a338f2b
    11:d645de91 129:7e65e264 134:e5f87ffa 139:b3204b23 13:5b94759e 143:a44979d3
    151:96e38e46 166:d06ec47a 181:5af25ffd 185:d5687ae9 22:5b8384a8 26:78c1e62e
    27:224d8bb6 28:e37e01ce 29:053e704a 31:95f70312 35:ef82467b 45:13ccfd4a
    78:9fad6eb9 97:7909dcc9
    18:cd40ce2c 8:c966558c 9:323722f0 9:4ec5280b
    11:3bfee4f9 14:f0616da2 253:3a60e219 58:fd7da1ed
    11:c33df9a3 134:70501c0b 185:c136a63a 27:bc7ddba7 9:57f7a60b
    101:6ac1a337 103:ea3c5fd8 115:74ca580e 116:f9529e68 117:e0aa4a32 121:e5113cf9
    127:55ed169a 128:969db039 12:afa928d1 131:33dc4765 139:1561bc7d 13:90d18066
    13:c218dd4d 142:271b5211 14:719b0704 14:819e5b12 14:e2f06155 157:b9e459a9
    161:361028fa 163:d2d6e2a8 181:86f7ff4e 18:412dfba6 20:6170a0dc 21:5e63d974
    21:8e79892a 22:51a16a7a 22:8c95849e 24:38635b5b 25:b03f9c51 28:47606df0
    31:ad76cbe2 32:7f95a37e 53:e2c52d50 62:ced36c0b 72:bf781625 77:3e4cb0ba
    8:3448bc6b 90:47a8b72b 90:5950e0ef
    10:0099bf30 129:14afc57a 13:ef5e284e 157:165ed9e5 166:e52a74e8 173:a23cb560
    183:4f64edfd 193:bdca8ca1 195:1edddaab 22:03766398 241:a395c147 24:93ef2595
    24:eabd0ed4 28:af1460a2 33:58863a0a 7:0fae4879 98:a2180fdd 9:3f0ce0a2
    108:8d53dddc 135:e97766ca 170:77ccc9c1 22:20781642 28:74d7faf9 38:602b68a2
    40:c99e79b8 51:42a5cd87 83:99c406c9
    115:d2786336 124:abae8042 129:841aacd7 167:07027c35 170:3b6836e5 179:59d0e890
    181:1d8192c2 194:5b0675f1 195:3f550329 214:3596bf7c 230:2b17827c 24:c28b6e80
    25:0bffadae 26:bf7d764f 33:15673b20 36:04a9f863 37:2268eb2d 37:c2fbafd5
    40:3b53137c 41:9e06455c 45:857fb80c 50:8000b227 57:9d9c1607 70:65ede8cf
    73:494c7a5c 81:c0775355 82:e5e8c293 88:c1c415bc
"""

TEXTS = {
    "UADD_ForeverQuestPins": {"What is new in %s:"},                    # its login header, in Setup.lua (GPL-3.0)
    "UADD_Mastercraft": set(MC_KEYS.split()),                           # its What's New texts, by key (Help.lua, /mc new)
}
# KEEP: per module, texts that sit in a news file but show elsewhere (or are a one-line update notice), so they
# stay ours and drift lists them. By key, or by English for a licence-allowed addon, as in TEXTS.
KEEP = {
    "UADD_RoadToSixty": {"Code.77d053bb"},                              # its /rts help line that opens the news
    # its two update chat lines, printed from Map/News.lua (MIT)
    "UADD_OpenMap": {"Updated to %s: see What's new in the OpenMap menu.",
                     "OpenMap %s is out (you have %s). Update through CurseForge."},
}


def is_news(rel):
    return bool(rel) and bool(FILE.search(str(rel)))


def news_only(where):
    return bool(where) and all(is_news(w[0]) for w in where)


def drop(rows):
    return [r for r in rows if not news_only(r[3])]


def news_row(mod, row):
    tag, key, en, where = row[:4]
    kept = KEEP.get(mod, ())
    names = TEXTS.get(mod, ())
    hk = None
    if mod in HASHED:
        import hashtext
        hk = hashtext.key(en)
    if tag == "!" or en in kept or (key is not None and key in kept) or (hk is not None and hk in kept):
        return False
    return (is_news(where) or en in names or (key is not None and key in names)
            or (hk is not None and hk in names))


_PIECE = re.compile(r"%[-+ #0-9.$]*[a-zA-Z]|\|n|\|c[0-9a-fA-F]{8}|\|r|\\n|\n")


def _mc_code(addon):
    """Mastercraft's Lua outside Locales/ and Help.lua (the news window), quotes unescaped."""
    parts = []
    for p in sorted(Path(addon).rglob("*.lua")):
        rel = p.relative_to(addon).parts
        if "Locales" in rel or p.name == "Help.lua":
            continue
        parts.append(p.read_text(encoding="utf-8", errors="replace").replace('\\"', '"').replace("\\'", "'"))
    return "\n".join(parts)


def mc_news(rows, addon):
    """The English of the `rows` ((en, kind, section, sub, file) of tools/mc_text_lib.source) that only
    Mastercraft's news window shows: under a heading that says what's new or changelog, and no other file of
    the addon (not Locales/, not Help.lua) has the text as a literal. A text a settings page or tooltip also
    shows stays ours."""
    code = _mc_code(addon)
    out = set()
    for en, _kind, sec, sub, _f in rows:
        head = sub if sec in MC_MIXED else sec + " / " + sub
        if not MC_HEAD.search(head):
            continue
        probe = max(_PIECE.split(en), key=len)
        shown = (f'"{probe}"' in code or f"'{probe}'" in code) if len(probe) < 8 else probe[:40] in code
        if not shown:
            out.add(en)
    return out


def _main(argv):
    if argv[1:] != ["mc-keys"]:
        print(__doc__)
        return 2
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import hashtext
    import make_mc_text as M
    import mc_text_lib as L
    addon = M.addon_dir()
    news = mc_news(L.source(addon), addon)
    for k in sorted(hashtext.key(e) for e in news):
        print(k)
    return 0


if __name__ == "__main__":
    sys.exit(_main(sys.argv))
