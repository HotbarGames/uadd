"""The "feed" check of flow_wff.py (UADD_WoWForeverFitness/Feed.lua, steps in flow_wff_feed.lua): the Live Feed's
achievement and rank lines. The two templates' English and one rank name of ours are the addon's real rows, read from
the installed addon at run time (never written down); a missing addon or row is a named skip."""
from loader import lua_str, txt

FEED_KEYS = ("Code.0c282436", "Code.f69fa14b", "Code.d3d57c5a")    # the feed's achievement and rank rows, a rank of ours
_feed_en = []


def feed_en():
    """The English of FEED_KEYS from the installed addon; () when unreadable."""
    if not _feed_en:
        try:
            import wff_source as S
            rows, _ = S.source(S.addon_dir())
            got = {r[0]: r[1] for r in rows if r[0] in FEED_KEYS}
            _feed_en.append(tuple(got[k] for k in FEED_KEYS))
        except (Exception, SystemExit):  # noqa: BLE001
            _feed_en.append(())
    return _feed_en[0]


def feed(check, c):
    """Feed.lua: one line and many, a slot with no row, names, the time, a long feed, the window held, off and on."""
    en = feed_en()
    if len(en) != len(FEED_KEYS):
        return check("feed", None, "SKIP: addon not readable or its feed rows gone")
    for r in c.H.wff.feed(*(lua_str(x) for x in en)).values():
        check("feed: " + txt(r[1]), r[2], txt(r[3]).replace("\n", "\\n")[:200] if r[3] is not None else "")
