"""The tables of tools/rts_rules.py (split off for the file size budget): stay-English keys, slot sorts, notes,
fixed boxes and batches. Keys are Code.<hash> of a literal of Road to Sixty (all rights reserved: no English here).
"""
# Literals it shows but we leave English (by hash), with the reason.
STAY = {
    "Code.b3427cc2": "a map key, not shown", "Code.e1645b58": "a map key, not shown",
    "Code.652fe41b": "a map key, not shown",
    "Code.7dd4d16f": "the addon's own name", "Code.64d88e66": "chat prefix with its name and colour",
    "Code.86ebf99e": "a chat link whose text is matched by the addon",
    "Code.7ca2c130": "colour code piece", "Code.fd3abe8c": "colour value", "Code.f2e83f62": "colour value",
    "Code.fabfb81f": "colour value", "Code.fd3aa506": "colour value", "Code.84c98519": "colour value",
    "Code.fd20db9b": "colour value",
    "Code.3a7e2f4a": "an item name (UALL Forever's to give)",
    "Code.4733fd91": "English plural suffix slot: no Ukrainian form fits it",
    "Code.b9a6fb2f": "a count the addon writes in English units (time/times)",
    "Code.4de27395": "a count the addon writes in English units (run/runs)",
    "Code.c7e4ece5": "a duration the addon writes in English units",
    "Code.d702e5a7": "a duration in English units and a game slot name",
    # a gear bar's tooltip: pieces read only inside their glued rows (rts_source.GLUED), never shown alone
    "Code.a3b91ace": "a piece of glued rows", "Code.afb67e22": "a piece of glued rows",
    "Code.f1ff0bd4": "a piece of glued rows", "Code.e3521fec": "a piece of glued rows",
    "Code.8ce1ba4a": "a piece of glued rows", "Code.17f48157": "a piece of glued rows",
    "Code.0eedb384": "a piece of glued rows", "Code.ba8efa54": "a piece of glued rows",
    "Code.bd30d0a3": "a piece of glued rows", "Code.a3033ddb": "a piece of glued rows",
    # 1.21.0 (2026-12-02): pieces read only inside their glued rows (rts_source.GLUED): the friends panel's help,
    # a friend row's sync head, the Gear screen's stat names (shown only with a colon)
    "Code.004f1c89": "a piece of glued rows", "Code.90343c28": "a piece of glued rows",
    "Code.0e212ca2": "a piece of glued rows", "Code.72b44d9f": "a piece of glued rows",
    "Code.ecaea3c8": "a piece of glued rows", "Code.f2d07eff": "a piece of glued rows",
    "Code.7c86588a": "a piece of glued rows",
    "Code.bf396903": "English plural suffix slot: no Ukrainian form fits it",
    # the Life page (StatsScreen): a name in a colour built from %02x numbers; English plural-s slots that
    # UADD_RoadToSixty/Life.lua reads itself (its own Ukrainian, by hash)
    "Code.38342eb2": "a colour built from numbers around a player's name",
    "Code.4076ae12": "a colour built from numbers around a player's name",
    "Code.525d2448": "English plural suffix slot: Life.lua reads it",
    "Code.e05483e2": "English plural suffix slot: Life.lua reads it",
    # 1.23.1, the Social screen: a piece read only inside its glued row (rts_source.GLUED)
    "Code.9c2ce381": "a piece of glued rows",
    # 1.24.0, PeopleTip.lua: pieces read only inside their glued rows (rts_source.GLUED; People.lua)
    "Code.debda8e4": "a piece of glued rows", "Code.f8bb3877": "a piece of glued rows",
    "Code.5af2a447": "a piece of glued rows", "Code.d7e7d85a": "a piece of glued rows",
}
# Single lowercase words that ARE shown (the rest of such words are code values and are left out).
WORDS = {"on", "off", "enabled", "disabled", "hidden.", "shown.", "quests", "yourself", "pet",
         "sent", "traded",     # (1.23.1: the Social screen's gift row, a t slot)
         "none"}               # (1.23.1: the range bar's end button, the Stats screen's tile)
# Templates with a game-name slot (n) that UADD_RoadToSixty/Journal.lua reads itself, by where the line shows (a
# History row, the map's info line), each name through a UADD.UALL route; one unknown keeps the whole line English.
# The flight detail (Code.0c857d3c, "nnt") is no row: our form has no letters of its own (two zones, a dash, a
# duration), so Journal.lua builds it itself.
ROUTED = {"Code.15605f45", "Code.399f67fa", "Code.d16f1ff0",
          # a gear bar's tooltip, UADD_RoadToSixty/Tips.lua: the worn line (its when, t, and the next item), a drop
          # by an NPC, bought from an NPC, a quest reward with its title
          "Code.e2fa1c2e", "Code.766b0b86", "Code.774e93da", "Code.ec7cd32e"}
# A letter per slot, %d too (key_text.py): v value, f the player's own name, n game name, t our text, u English duration.
# %d, %f and |cff%s slots are v by themselves.
SORTS = {
    "Code.c52924cc": "nn", "Code.1cbb536c": "nn", "Code.c97b8fde": "vn", "Code.d16f1ff0": "vnv",
    "Code.15605f45": "nn", "Code.399f67fa": "vn", "Code.0c857d3c": "nnt",     # ROUTED (Journal.lua)
    "Code.f8f4014a": "vn", "Code.52617094": "f", "Code.1831f4e0": "f", "Code.48204ce8": "ff",
    "Code.44635a7c": "f", "Code.a141cefe": "vv", "Code.205f37f2": "vu", "Code.9207f3ad": "vt",
    "Code.9ff8af0a": "ft", "Code.9147fc0f": "v", "Code.eda961e9": "vv",
    "Code.83a6ef2d": "vu", "Code.667eca79": "vu", "Code.16a2068b": "vu", "Code.ddd48a7c": "",
    "Code.111e0944": "", "Code.32338925": "", "Code.43114625": "f",
    # the joined rows of rts_source.JOINED: a character's name between two pieces of the code
    "Code.1ec1348d": "f", "Code.1ac8a0ea": "f", "Code.3ea43ef7": "f",
    # a gear bar's tooltip (UADD_RoadToSixty/Tips.lua fills them): t is its when, a level or a week at the cap
    "Code.e2fa1c2e": "tn", "Code.7308e22f": "t", "Code.1ca21ec9": "t", "Code.08bce918": "vv",
    # its glued source lines (rts_source.GLUED)
    "Code.766b0b86": "n", "Code.774e93da": "n", "Code.ec7cd32e": "n", "Code.6df1560c": "f", "Code.0059d024": "f",
    "Code.4c397a02": "f", "Code.1fffdcc0": "v",
    # 1.21.0: a friend row's sync tooltip head with the friend's name (rts_source.GLUED); the auto sync choice
    "Code.1b1ee25a": "f", "Code.226521fd": "v",
    # the Gear screen's glued heads (rts_source.GLUED): at a level, at a week at the cap; a chart mark's number
    "Code.516ba2db": "v", "Code.d770a0ad": "vv", "Code.0d9f887f": "v", "Code.b77ea842": "v",
    # the Life page: world PvP honor, a number with commas
    "Code.97291952": "v",
    # 1.23.1 Range.lua: a day written by date("%a %d %b") has English day and month names: u, the line stays English
    "Code.f8ed6cbe": "vu", "Code.2513eda5": "vu", "Code.c9f0528e": "vvuu", "Code.15a1b029": "uu",
    # 1.23.1 the Social screen: the summary's two short days (UADD.DateUk reads them as values); a gift row (how,
    # then the giver's name as it is); a person card's level counts; the death row's glued cause and level
    "Code.88b5f338": "vv", "Code.3e8e05f0": "tf", "Code.d26d22f4": "vv", "Code.0ab4f926": "v", "Code.facfab9e": "v",
    # 1.24.0 another player's tooltip (rts_source.GLUED, People.lua): a head and its list (t); the list's counts
    "Code.e585be8a": "t", "Code.dc16df9d": "t", "Code.88b3f8bf": "v", "Code.d202446d": "v", "Code.ee51da92": "v",
    # Map FormatTime and StatsScreen Day print English month names (%b): u, so those lines stay English.
}
NOTES = {
    "Code.d44015dc": "plural: write %d {one|few|many}, like %d {квест|квести|квестів}",
    "Code.060f4940": "plural: write %d {one|few|many}",
    "Code.44daf5b4": "a count: no plural needed; keep %d",
    "Code.000eb1e1": "glued in code before another text: keep the trailing space",
    "Code.cd4f6d37": "glued in code before a quest number: keep the trailing space",
    "Code.17f481aa": "glued after a number by the code (not by a slot): short, lowercase",
    "Code.fc3d3329": "glued in code before a level: keep the trailing space",
    "Code.e1ed2344": "glued in code before a time: keep the trailing space",
    "Code.0e5e71d1": "glued in code before a week number: keep the trailing space",
    "Code.14ff1b04": "glued in code before a duration: keep the trailing space",
    "Code.cd418c21": "glued in code before a duration: keep the leading comma and space",
    "Code.9a7ab82b": "glued after a character name (genitive, 'journey of X'): keep the leading text shape",
    "Code.fb33200b": "glued after a character name in a window title",
    "Code.7e0fad59": "glued before a character name: keep the trailing space",
    "Code.b0229344": "glued after a time: keep the leading space",
    "Code.b24711ef": "glued before a character name: keep the trailing space",
    "Code.9551d73b": "glued before a character name and the rest of its sentence: keep spaces",
    "Code.6713713c": "glued after a character name: keep the leading space",
    "Code.a7c8d916": "glued after a character name: keep the leading text shape",
    "Code.9b27ba56": "glued after another sentence: keep the leading space",
    "Code.10592050": "glued before a time ago: keep the trailing space",
    "Code.91f1e1cc": "glued before 'hidden.' or 'shown.': keep the trailing space",
    "Code.6dfae297": "glued before 'off' or 'on': keep the trailing space",
    "Code.ca106cc3": "glued before 'enabled' or 'disabled': keep the trailing space",
    "Code.f0142f83": "glued before a duration: keep the trailing space",
    "Code.4ca3a3e5": "glued after a duration: keep the leading comma",
    "Code.47b48811": "glued after a duration: keep the leading space",
    "Code.c08d2fdd": "glued before a level number: keep the trailing space",
    "Code.069aed5a": "glued after a number",
    "Code.87d1a6d2": "glued after a number (a tile line): keep the leading space",
    "Code.b72cee27": "glued after a number: keep the leading space",
    "Code.04bcff4d": "glued after a number: keep the leading space",
    "Code.ca78a40c": "glued after a time: keep the leading comma",
    "Code.2bb937ad": "glued after a text: keep the leading comma",
    "Code.a4484f7a": "glued after a count: keep the leading space",
    "Code.d1220869": "glued after a count: keep the leading space",
    "Code.9cd31208": "glued after a duration: keep the leading space",
    "Code.29eec211": "glued after a text: keep the leading comma",
    "Code.ca554e64": "Stats tile label: short, a fixed box",
    # a gear bar's tooltip (rts_source.GLUED, Tips.lua): a name slot after a colon, so the name keeps its own case
    "Code.766b0b86": "%s: an NPC's name (UALL Forever's or ClassicUA's); put it after a colon",
    "Code.774e93da": "%s: an NPC's name (UALL Forever's or ClassicUA's); put it after a colon",
    "Code.6df1560c": "%s: a player's name as it is; put it after a colon",
    "Code.0059d024": "%s: a player's name as it is; put it after a colon",
    "Code.4c397a02": "%s: a player's name as it is; put it after a colon; ', level N' may follow",
    "Code.ec7cd32e": "%s: a quest's title (UALL Forever's or ClassicUA's)",
    "Code.1fffdcc0": "%s: a quest's number",
    "Code.0b87efaf": "a gear bar's when line with no zone: '<this>, level N'",
    "Code.08bce918": "a when: week N at the level cap (60); nominative",
    "Code.1ca21ec9": "%s is a when ('level N'): keep it after a colon, nominative",
    "Code.e2fa1c2e": "%s 1: a when ('level N'), %s 2: the next item's name; both after a colon, nominative",
    "Code.7308e22f": "%s is a when ('level N'): keep it after a colon, nominative",
    # 1.23.1: the range bar's end buttons; the Social screen
    "Code.b375bf93": "a button's head glued before a date, a level or a none: keep the trailing space",
    "Code.7c8cff22": "a button's head glued before a date, a level or a none: keep the trailing space",
    "Code.0b3243fd": "glued before a level number: small letters, keep the trailing space",
    "Code.3e8e05f0": "%s 1: how it came (its own row, small letters), %s 2: a player's name as it is",
    "Code.7c9ddb5f": "a gift's how, put into another line: small letters",
    "Code.1ebb3eb9": "a gift's how, put into another line: small letters",
    "Code.88b5f338": "two short days (a day number and a month)",
    "Code.facfab9e": "a death's cause with the killer's level",
}
# Fixed boxes: key -> the longest UA (letters of its first line); LONG overrides the default limit.
BOX = {
    "Code.7c85b904", "Code.0b880763", "Code.f06d95ad", "Code.0e2d9ee6", "Code.51bc68df", "Code.8ebab381", "Code.52ad78ad",
    "Code.392fdf50", "Code.2bd778c7", "Code.cb152b16", "Code.0dddda23", "Code.7c8ac63b", "Code.7c8c7982",
    "Code.82613931", "Code.ce885eaf", "Code.3e22a095", "Code.0276b293", "Code.adde7058", "Code.ab41f40b",
    "Code.6240e346", "Code.a770e2f7", "Code.4ce5b225", "Code.21bda250",
    "Code.0d1fc9f5", "Code.ce876053", "Code.ca554e64", "Code.a5b4e728", "Code.0d879b84", "Code.cd4f6d8a",
    "Code.add8a67e", "Code.7c85e4eb", "Code.73a63428", "Code.0e01d638", "Code.7c8cec74", "Code.e0ddf63a",
    "Code.0e1e39f4", "Code.8fd0686d", "Code.cb609b81",
    # 1.23.1: the end buttons' heads, the Social tab, a person card's tile labels
    "Code.b375bf93", "Code.7c8cff22", "Code.d18be600", "Code.b5cb1185", "Code.5975e307", "Code.7c8c06ed",
    "Code.2badff55",
    # 1.24.0 (the owner's check, 2026-12-09): the level table's note (right-aligned over the chart) and the Life
    # panel's grouped head (cut): ours no wider than the English, measured in Friz Quadrata (Cyrillic) 10
    "Code.a5db3123", "Code.c19f2036", "Code.f13b8b8e",
}
LONG = {
    "Code.0b880763": 8, "Code.a770e2f7": 12, "Code.4ce5b225": 14, "Code.21bda250": 12,
    "Code.6240e346": 20, "Code.82613931": 14, "Code.ce885eaf": 14, "Code.3e22a095": 16, "Code.0276b293": 16,
    # (the terrain and gear card buttons are 90 and 116 wide: 76 and 89 measured in Friz Quadrata 12, 2026-12-01;
    # the Gear screen's tab is 94 wide, ours 76)
    "Code.7c85b904": 11,
    "Code.ca554e64": 14, "Code.a5b4e728": 14, "Code.0d879b84": 14, "Code.cd4f6d8a": 14, "Code.add8a67e": 14,
    "Code.7c85e4eb": 14, "Code.73a63428": 14, "Code.0e01d638": 14, "Code.7c8cec74": 14, "Code.e0ddf63a": 16,
    "Code.adde7058": 16, "Code.ab41f40b": 16, "Code.0d1fc9f5": 16, "Code.ce876053": 16,
    "Code.0e1e39f4": 14, "Code.8fd0686d": 22, "Code.cb609b81": 22, "Code.0dddda23": 14, "Code.7c8ac63b": 14,
    "Code.7c8c7982": 14,
    "Code.b375bf93": 8, "Code.7c8cff22": 8, "Code.d18be600": 11, "Code.b5cb1185": 14, "Code.5975e307": 14,
    "Code.7c8c06ed": 14, "Code.2badff55": 14,
    "Code.a5db3123": 17, "Code.c19f2036": 16, "Code.f13b8b8e": 18,
    # 1.24.0, another player's tooltip (People.lua): "<head>: <list>", the list joined by ", " in one colour
    "Code.e585be8a": "a head before a list (keep its colour codes; the list: a count, a time, runs)",
    "Code.dc16df9d": "a head before a list (keep its colour codes; the list: a count, a time, runs)",
    "Code.7c9bceaa": "a list part: how often (a single time); short, lowercase",
    "Code.88b3f8bf": "a list part, never 1: write %s {one|few|many}; short, lowercase",
    "Code.d202446d": "a list part: write %s {one|few|many} (the code adds an English plural letter; UADD reads both)",
    "Code.ee51da92": "a list part: write %s {one|few|many} (the code adds an English plural letter; UADD reads both)",
}
# A file's first batch; split() cuts a group into batches of at most MAX_BATCH rows.
BATCH_FILES = {"Map.lua": 1, "Screens.lua": 1, "Range.lua": 1, "LevelShot.lua": 1,
               "Panel.lua": 2, "Style.lua": 2, "MinimapButton.lua": 2, "WhatsNew.lua": 2,
               "Options.lua": 3, "Core.lua": 3, "Journal.lua": 3, "LevelChat.lua": 3, "FriendsPanel.lua": 3,
               "StatsScreen.lua": 4, "Parties.lua": 2, "Deaths.lua": 2, "Gathering.lua": 2, "GearScreen.lua": 1,
               "RangeBar.lua": 5, "SocialScreen.lua": 5, "PeopleTip.lua": 5}
BATCHES = [(n, f"batch {n} of Road to Sixty's v1 texts", lambda k, sec: True) for n in range(1, 6)]
