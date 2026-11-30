"""Steps 20-25 of flow_dj_pvp.py: the texts the journal's PvP pages take from the game, not from FDJ.L (the
owner's game, 2026-11-29: the Honor & Ranks card and a battleground page stayed English; LESSONS6.md, "Lesson 1
again, in Dungeon Journal's PvP pages"). Read by flow_dj_pvp_rank.lua, which flow_dj_pvp.py loads last.
  20 the Honor & Ranks card: season, rank title (a game name: ours when the collector has it, else the whole line
     English; a title in PvPGame.lua's NO_WORD whole English though the UI-text route gives a word) and Rank
     Points (its colour code kept), each in a Cyrillic font, also after the journal's own refresh
  21 held, released, off, on: the card English, Ukrainian, English, Ukrainian
  22 a battleground page: the collector asks for its faction, quartermaster and place; the faction ours (English
     while unknown), the standing bar and every standing head ours (Detailed and Compact, she-forms by sex), the
     quartermaster line whole Ukrainian
  23 held, released, off, on: the page English, Ukrainian, English, Ukrainian; no Lua errors
  24 a reader throws: that text stays English, the error is counted, the page is drawn
  25 reward rows (lesson 56): every item name the reward data shows is asked of the collector; a row shows the
     collector's word in a Cyrillic font (Detailed; Compact shows icons), the journal's English while it has none
"""
from loader import lua_str, txt

HELD = 1.2
UK_TITLE0, UK_TITLE2 = "Новобранець", "Лицар"
TITLE0, TITLE2, TITLE3 = "Wobbly Recruit", "Gizmo Knight", "Gizmo Squire"   # made-up titles (the .lua's)
POINTS_UK = "Очки рангу: |cnHIGHLIGHT_FONT_COLOR:100 / 750|r"
# The game's Horde rank 13 and UALL Forever's UI word for the settings tab: NO_WORD in PvPGame.lua keeps it English.
NO_WORD, NO_WORD_UK = "General", "Загальне"
REWARD_UK = "Тестовий меч"     # a made-up word for the page's first reward item (step 25)

# name: (file, old text, new text, the step that must fail); flow_dj_pvp.py adds them to its MUTANTS
MUTANTS = {
    "season": ("PvPGame.lua", '    Hook(c.rankSeason, "season")\n', "", 20),
    "ranktitle": ("PvPGame.lua", '    Hook(c.rankName, "rank")\n', "", 20),
    # a title whose UI-text word is another sense («Загальне» for General) takes it
    "noword": ("PvPGame.lua", " or Cyr(en) or NO_WORD[en] then return nil end\n", " or Cyr(en) then return nil end\n", 20),
    "points": ("PvPGame.lua", '    Hook(c.rankPoints, "points")\n', "", 20),
    # a title nobody has glued into our line
    "titlehalf": ("PvPGame.lua",
                  '    if type(uk) ~= "string" or uk == en or uk:find("[%a|{}]") or not Cyr(uk) then return nil end\n',
                  '    if type(uk) ~= "string" then return en end\n', 20),
    # held: ours stays
    "held": ("PvPGame.lua", "    if busy or not ns.Lang.Active() then return end\n    local read = READ[role[fs]]\n",
             "    if busy then return end\n    local read = READ[role[fs]]\n", 21),
    "faction": ("PvPGame.lua", '    Hook(page.info, "faction")\n', "", 22),
    "bar": ("PvPGame.lua", '    Hook(type(page.repBar) == "table" and page.repBar.label, "bar")\n', "", 22),
    "heads": ("PvPGame.lua", '        if type(h) == "table" and IsText(h.text) then Hook(h.text, "standing") end\n', "", 22),
    "lines": ("PvPGame.lua",
              '        if type(r) == "table" and r.GetObjectType and r:GetObjectType() == "FontString" then Hook(r, "standing") end\n',
              "", 22),
    "feminine": ("PvPGame.lua", "            if Sex() == 3 then return FEMININE[n] end\n", "", 22),
    # the collector never asks for the factions, the quartermasters' places, the quartermasters
    "factions": ("PvPData.lua", "    for _, en in ipairs(D.Factions()) do out[#out + 1] = en end\n", "", 22),
    "places": ("PvPData.lua", "    for _, v in ipairs(Vendors()) do Places(v, out) end\n", "", 22),
    "npcs": ("Names.lua", '    for _, en in ipairs(ns.PvP and ns.PvP.Npcs() or {}) do Add("Npc", en) end', "", 22),
    # the collector never asks for the reward rows' items (lesson 56)
    "items": ("Names.lua", '    for _, e in ipairs(ns.PvP and ns.PvP.Items() or {}) do Add("Item", e.en, e.id) end', "", 25),
    # a reader's error reaches the journal's draw, uncounted
    "guard": ("PvPGame.lua", "local GuardGame = ns.PvP.Guard(OnGameText)\n", "local GuardGame = OnGameText\n", 24),
}


def cyr(s):
    return any("Ѐ" <= ch <= "ӿ" for ch in s)


def latin(s):
    return any("a" <= ch.lower() <= "z" for ch in s)


def lines(s, P):
    shown, season, rank, points, fonts = (list(P.rankLines()) + [None] * 5)[:5]
    return {"shown": bool(shown), "season": txt(season or ""), "rank": txt(rank or ""), "points": txt(points or ""),
            "fonts": bool(fonts)}


def card_uk(c, rank_uk):
    return c["shown"] and c["season"] == "Сезон 1" and c["rank"] == rank_uk and c["points"] == POINTS_UK and c["fonts"]


def card_en(c):
    return c["shown"] and c["season"] and c["rank"] and c["points"] and \
        not any(cyr(c[k]) for k in ("season", "rank", "points"))


def page(s, P, compact=False):
    P.bgDetailed(not compact)
    P.open("AB", "Alliance", compact)
    s.pump(10)
    info, bar, where, n_en, n_uk, fonts = (list(P.standings()) + [None] * 6)[:6]
    return {"info": txt(info or ""), "bar": txt(bar or ""), "where": txt(where or ""), "en": int(n_en or 0),
            "uk": int(n_uk or 0), "fonts": bool(fonts)}


def page_uk(p, faction_uk, bar_word="Нейтральний"):
    return p["info"] == faction_uk and p["bar"].startswith(bar_word + "  ") and not latin(p["bar"]) \
        and cyr(p["where"]) and not latin(p["where"]) and p["en"] == 0 and p["uk"] > 0 and p["fonts"]


def page_en(p):
    return p["info"] and not cyr(p["info"]) and p["bar"] and not cyr(p["bar"]) and p["uk"] == 0 and p["en"] > 0


def held(s, read):
    s.M.key(True)
    s.M.wait(HELD)
    s.pump(10)
    a = read()
    s.M.key(False)
    s.M.wait(1)
    s.pump(10)
    b = read()
    s.uadd("dj off")
    s.pump(10)
    c = read()
    s.uadd("dj on")
    s.M.wait(1)
    s.pump(20)
    return a, b, c, read()


def rank(s, P):
    """Yields (step, name, ok, detail) for steps 20-25."""
    s.new_errors()
    P.rankStage(0, 100, 750)
    P.know(lua_str(TITLE0), lua_str(UK_TITLE0))         # the collector's answer
    P.knowText(lua_str(TITLE2), lua_str(UK_TITLE2))     # the UI-text route's, kept after off and on
    P.rankTitle(2, lua_str(TITLE2))
    P.rankTitle(3, lua_str(TITLE3))
    P.openCards()
    s.M.wait(1)
    s.pump(10)
    seen = {"civilian": lines(s, P)}
    P.rankStage(2, 100, 750)
    refreshed = P.rankRefresh()
    s.pump(10)
    seen["rank2"] = lines(s, P)
    P.rankStage(3, 100, 750)
    P.rankRefresh()
    s.pump(10)
    seen["unknown"] = lines(s, P)
    P.knowText(lua_str(NO_WORD), lua_str(NO_WORD_UK))   # a title whose UI-text word is another sense
    P.rankTitle(4, lua_str(NO_WORD))
    P.rankStage(4, 100, 750)
    P.rankRefresh()
    s.pump(10)
    seen["noword"] = lines(s, P)
    ok = card_uk(seen["civilian"], UK_TITLE0) and bool(refreshed) and \
        card_uk(seen["rank2"], "Ранг 2 — " + UK_TITLE2) and \
        seen["unknown"]["rank"] == "Rank 3: " + TITLE3 and seen["unknown"]["points"] == POINTS_UK and \
        seen["noword"]["rank"] == "Rank 4: " + NO_WORD
    yield 20, "Honor & Ranks card: season, rank, Rank Points ours; an unknown title whole English", ok, seen
    P.rankStage(2, 100, 750)
    P.openCards()
    s.M.wait(1)
    s.pump(10)
    before = lines(s, P)
    a, b, c, d = held(s, lambda: lines(s, P))
    ok = card_uk(before, "Ранг 2 — " + UK_TITLE2) and card_en(a) and card_uk(b, "Ранг 2 — " + UK_TITLE2) \
        and card_en(c) and card_uk(d, "Ранг 2 — " + UK_TITLE2)
    yield 21, "the card held, released, off, on: English, ours, English, ours", ok, (before, a, b, c, d)
    yield from battleground(s, P)


def battleground(s, P):
    faction, npc, place = (txt(x) for x in P.sideNames("AB", "Alliance"))
    asked = list(P.asked("AB", "Alliance")) + [bool(P.askedPlace("AB", "Alliance"))]
    unknown = page(s, P)
    P.know(lua_str(faction), lua_str("Тестова ліга"))
    P.knowNpc(lua_str(npc), lua_str("Тест Тестенко"))
    P.know(lua_str(place), lua_str("Тестові гори"))
    P.namesCame()
    s.M.wait(1)
    s.pump(10)
    full, compact = page(s, P), page(s, P, True)
    P.sex(3)
    she = page(s, P)
    P.sex(2)
    ok = all(asked) and unknown["info"] == faction and page_uk(full, "Тестова ліга") \
        and page_uk(compact, "Тестова ліга") and page_uk(she, "Тестова ліга", "Нейтральна")
    yield 22, "a battleground page: faction, standing bar and heads, quartermaster ours", ok, \
        {"asked": asked, "unknown": unknown, "full": full, "compact": compact, "she": she}
    a, b, c, d = held(s, lambda: page(s, P))
    errs = s.new_errors()
    ok = page_en(a) and page_uk(b, "Тестова ліга") and page_en(c) and page_uk(d, "Тестова ліга") and not errs
    yield 23, "the page held, released, off, on: English, ours, English, ours; no Lua errors", ok, \
        (a, b, c, d, errs[:3])
    s.new_errors()
    shown, bar, counted = (list(P.readThrows()) + [None] * 3)[:3]
    errs = s.new_errors()     # the guard's error is counted, never a Lua error at the journal's SetText
    ok = bool(shown) and txt(bar or "") and not cyr(txt(bar or "")) and int(counted or 0) > 0 and not errs
    yield 24, "a reader throws: that text English, the error counted, the page drawn", ok, \
        (shown, txt(bar or ""), counted, errs[:2])
    yield from rewards(s, P)


def reward(s, P, en):
    page(s, P)
    text, font = (list(P.rewardRow(lua_str(en))) + [None] * 2)[:2]
    return txt(text or ""), bool(font)


def rewards(s, P):
    """Step 25 (lesson 56): the reward rows' item names are asked of the collector and drawn from its answer."""
    miss, total = (int(x or 0) for x in (list(P.itemsMissing()) + [0, 0])[:2])
    page(s, P)
    en = txt(P.firstReward() or "")
    was = P.knowItem(lua_str(en), None)           # unknown: the row keeps the journal's English
    P.namesCame()
    s.M.wait(1)
    unknown = reward(s, P, en)
    P.knowItem(lua_str(en), lua_str(REWARD_UK))
    P.namesCame()
    s.M.wait(1)
    full = reward(s, P, en)        # Detailed: Compact draws a battleground's rewards as icons, no names
    shown = txt(P.rewardTexts() or "")
    P.knowItem(lua_str(en), was)
    P.namesCame()
    ok = total > 0 and miss == 0 and bool(en) and unknown == (en, True) and full == (REWARD_UK, True)
    yield 25, "reward rows: every item name asked of the collector; a row ours when known, else English", ok, \
        {"missing": miss, "of": total, "item": en, "unknown": unknown, "full": full, "rows": shown}
