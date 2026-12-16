"""The "feed" check of flow_wff.py (UADD_WoWForeverFitness/Feed.lua, steps in flow_wff_feed.lua): the Live Feed's
achievement and rank lines. The two templates' English and one rank name of ours are the addon's real rows, read from
the installed addon at run time (never written down); a missing addon or row is a named skip. And the "names" check
(Names.lua, steps in flow_wff_names.lua): a player named like a row of ours keeps the name in each name position."""
from loader import lua_str, txt

FEED_KEYS = ("Code.0c282436", "Code.f69fa14b", "Code.d3d57c5a")    # the feed's achievement and rank rows, a rank of ours
# a rank of ours (the name), the loserboard line, a placeholder; prints with a free name slot (core U.Shapes; the last: money, name)
NAME_KEYS = ("Code.d3d57c5a", "Code.6a47c839", "Code.0e3144e3", "Code.b1a678a3", "Code.cee6faab", "Code.0281de96")
_en = {}


def rows_en(keys):
    """The English of keys from the installed addon; () when unreadable or a row is gone."""
    if keys not in _en:
        try:
            import wff_source as S
            rows, _ = S.source(S.addon_dir())
            got = {r[0]: r[1] for r in rows if r[0] in keys}
            _en[keys] = tuple(got[k] for k in keys)
        except (Exception, SystemExit):  # noqa: BLE001
            _en[keys] = ()
    return _en[keys]


def feed_en():
    return rows_en(FEED_KEYS)


def feed(check, c):
    """Feed.lua: one line and many, a slot with no row, names, the time, a long feed, the window held, off and on."""
    en = feed_en()
    if len(en) != len(FEED_KEYS):
        return check("feed", None, "SKIP: addon not readable or its feed rows gone")
    for r in c.H.wff.feed(*(lua_str(x) for x in en)).values():
        check("feed: " + txt(r[1]), r[2], txt(r[3]).replace("\n", "\\n")[:200] if r[3] is not None else "")


def names(check, c):
    """Names.lua, Screen.lua (flow_wff_names.lua; lesson 13): a player named like a row of ours, in each name position."""
    en = rows_en(NAME_KEYS)
    if len(en) != len(NAME_KEYS):
        return check("names", None, "SKIP: addon not readable or its rows gone")
    for r in c.H.wff.names(*(lua_str(x) for x in en)).values():
        check("names: " + txt(r[1]), r[2], txt(r[3]).replace("\n", "\\n")[:200] if r[3] is not None else "")
