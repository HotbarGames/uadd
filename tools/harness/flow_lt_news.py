"""Step 16 of flow_lt.py: the game's word (GAMEMENU_NEW_BUTTON, which ClassicUA alone leaves English) on
LootTriage's two New buttons, its window's and the one on the game's Settings panel. Ours in our font, also
through its hover (it sets the label's font object again, lesson 32); the window button sized to it (lesson 5);
English on the hold key (in our font, its record kept: owner, 2026-11-27) and off (its own font), also off while
held; the global never written; one already Cyrillic left as it is.
Run from flow_lt.steps, on game A; it leaves the game as it found it.
"""
from loader import lua_str, txt

NEW_UK = "Що нового"
NEW_CYR = "Новинки"                  # the game's word as another addon may have put it into Ukrainian


def labels(M):
    """((text, in our font) window, (text, in our font) panel, the window button's width left over, the global)."""
    a, b, w, g = M.newsLabels()
    one = lambda x: tuple(txt(x).split("\t"))  # noqa: E731
    return one(a), one(b), w, txt(g)


def steps(check, M, E):
    en = E["N"]
    ours = (NEW_UK, "1")
    a, b, w, g = labels(M)
    check("16 its New buttons: ours in our font, the button sized to it, the global not written",
          a == ours and b == ours and w == 0 and g == en, (a, b, w, g))
    M.hoverNews(True)
    h = labels(M)[0]
    M.hoverNews(False)
    check("16 New button hover sets its font object: ours stays", h == ours and labels(M)[0] == ours,
          (h, labels(M)[0]))
    n0 = int(M.newsRecords())
    M.key(True)
    k, kn = labels(M), int(M.newsRecords())
    M.key(False)
    r, rn = labels(M), int(M.newsRecords())
    # held: the English in our font, both records kept (owner, 2026-11-27); released: ours, the records its own
    check("16 New buttons, hold key: English in our font, records kept; released: ours",
          k[0] == (en, "1") and k[1] == (en, "1") and k[2] == 0 and r[0] == ours and r[1] == ours
          and n0 == 2 and kn == 2 and rn == 2, (k, r, n0, kn, rn))
    M.key(True)
    M.uadd("lt off")                             # off while held: English, its own font, no record left
    oh, on_ = labels(M), int(M.newsRecords())
    M.key(False)
    M.uadd("lt on")
    check("16 New buttons, off while held: English in its own font, the button sized back, no record; on: ours",
          oh[0] == (en, "0") and oh[1] == (en, "0") and oh[2] == 0 and on_ == 0 and labels(M)[0] == ours,
          (oh, on_, labels(M)))
    M.uadd("lt off")
    o = labels(M)
    M.uadd("lt on")
    check("16 New buttons, off: English, the button sized back; on: ours", o[0] == (en, "0") and o[1] == (en, "0")
          and o[2] == 0 and labels(M)[0] == ours, (o, labels(M)))
    M.uadd("lt off")
    M.newsGlobal(lua_str(NEW_CYR))
    M.uadd("lt on")
    y = labels(M)
    M.uadd("lt off")
    M.newsGlobal(lua_str(en))
    M.uadd("lt on")
    check("16 the game's word already Cyrillic: left as it is, the global too",
          y[0][0] == NEW_CYR and y[1][0] == NEW_CYR and y[3] == NEW_CYR and labels(M)[0] == ours, y)
