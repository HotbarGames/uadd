"""The steps of flow_cua_api.py: ClassicUA's public API (UADD/cua_api.lua) and the probe (UADD/uall_cua.lua) together.

Real names, asked as a module asks them (UADD.UALL.<Route>(english, id); UADD.UALL.Quest(questId, title)). What
ClassicUA's API answers is read from the real ClassicUA_API in the same game, so a change of ClassicUA's words
changes the wanted answer with it.
"""
import flow_classicua as F
from loader import lua_str, txt

ZONES = ("Durotar", "Elwynn Forest", "Westfall")
IDS = (("Npc", "Thrall", 4949), ("Item", "Linen Cloth", 2589), ("Spell", "Fireball", 133),
       ("Quest", "Kobold Camp Cleanup", 7))
RANK = ("Item", "Grimoire of Firebolt (Rank 2)", 16302)   # ClassicUA's name template "(Ранг {1})#(Rank {1})"
PAREN = ("Item", "Remote Detonator (Red)", 5692)          # "(": the probe never asks it
TWIN = ("Item", "Supply Bag", 217014)       # two items share this English: by English the glossary has the other's word
BY_ENGLISH = ("Item", "Rune of Grace")      # asked with an id ClassicUA lacks: the API misses, the probe answers
NO_ID = 999999
FN = {"Zone": "GetZoneName", "Npc": "GetNpcName", "Item": "GetItemName", "Spell": "GetSpellName",
      "Quest": "GetQuestTitle"}
REF = [("Zone", z) for z in ZONES] + [(r, en) for r, en, _ in IDS + (RANK, PAREN, TWIN)] + [BY_ENGLISH]


def ask(c, r, en, id=None):
    """(Ukrainian or None, wait) from the route, as a module asks it."""
    ua, w = c.lua.globals().CUAT.Ask(lua_str(r), lua_str(en) if en is not None else None, id)
    return (txt(ua) if ua is not None else None), bool(w)


def api(c, r, en, id=None):
    """ClassicUA_API's own answer, with the English's capital (as UADD gives it), or None."""
    f = c.lua.globals().ClassicUA_API[FN[r]]
    v = f(lua_str(en)) if r == "Zone" else f(id, None, lua_str(en)) if r == "Npc" else f(id) if r == "Quest" \
        else f(id, lua_str(en))
    v = v[0] if isinstance(v, tuple) else v
    return F.cap(en, txt(v)) if v is not None else None


def pair(t):
    return (txt(t.ua) if t.ua is not None else None), bool(t.wait)


def providers(c):
    return F.providers(c)


def sig(c):
    return txt(c.lua.globals().UADD.UALL.ProviderSig())


def version(c):
    return txt(c.lua.eval('UADD.Meta("ClassicUA", "Version")'))


def probe_size(c):
    return int(c.lua.globals().UADD.UALL.cua.CacheSize())


def option(c, key, value):
    """Sets one of ClassicUA's options; returns the old value."""
    o = c.lua.globals().ClassicUA_Options
    old = o[key]
    o[key] = value
    return old


def before_login(c, check, who):
    P = c.lua.globals().CUAT.P
    check(f"{who}: before login, ClassicUA loaded, its API not set yet: a name is 'not now', Settled false",
          not P.loggedIn and pair(P.zone) == (None, True) and pair(P.item) == (None, True) and P.waiting
          and not P.settled, f"{pair(P.zone)} {pair(P.item)} waiting={P.waiting} settled={P.settled}")
    check(f"{who}: before login, dev_mode on (the probe off): still 'not now', Settled false",
          pair(P.devZone) == (None, True) and not P.devSettled, f"{pair(P.devZone)} settled={P.devSettled}")
    return txt(P.sig)


def both(c, ref, check, facts):
    """ClassicUA, its API and UALLF, from before login to dev_mode. c: right after login, the probe not ready."""
    g = c.lua.globals()
    before_login(c, check, "both")
    names = [("Zone", z, None) for z in ZONES] + list(IDS)
    ready = F.state(c)["ready"]
    got = {f"{r} {en}": ask(c, r, en, id) for r, en, id in names}
    want = {f"{r} {en}": (api(c, r, en, id), False) for r, en, id in names}
    facts["api_words"] = {k: v[0] for k, v in want.items()}
    check("both: before the probe is ready, zones and names by id come from ClassicUA's API",
          not ready and got == want and all(v[0] for v in want.values()), f"ready={ready} got {got} want {want}")
    check("both: before the probe is ready, a name with no id still waits for the probe",
          ask(c, "Npc", "Hogger") == (None, True), ask(c, "Npc", "Hogger"))
    s, v = sig(c), version(c)
    check("both: ProviderSig ends in +api1; UADD_DB.cuaApi keeps ClassicUA's version",
          s == f"ClassicUA={v}+api1" and txt(g.UADD_DB.cuaApi) == v, f"{s} {g.UADD_DB.cuaApi}")
    c.H.combat = True
    fight = {"zone": ask(c, "Zone", "Westfall"), "id": ask(c, *PAREN), "plain": ask(c, "Npc", "Riding Horse")}
    c.H.combat = False
    check("both: in combat the API answers zones and names by id; a name with no id waits",
          fight["zone"] == (api(c, "Zone", "Westfall"), False) and fight["id"] == (api(c, *PAREN), False)
          and fight["id"][0] and fight["plain"] == (None, True), fight)
    F.wait(c, 2)
    rank, rank_en = ask(c, *RANK), ask(c, *RANK[:2])
    check("both: a name with '(Rank N)' by its id: ClassicUA's word; by English the probe refuses it",
          rank == (api(c, *RANK), False) and "(Ранг 2)" in (rank[0] or "") and c.lua.globals().UADD.UALL.cua.Fit(
              lua_str(RANK[1])) is None and rank_en[0] == ref[RANK[:2]], f"{rank} {rank_en} uallf {ref[RANK[:2]]}")
    by_id, by_en = ask(c, *PAREN), ask(c, *PAREN[:2])
    check("both: an item by id the probe has none for: ClassicUA's word; by English: UALLF's",
          by_id == (api(c, *PAREN), False) and by_id[0] != ref[PAREN[:2]] and by_en[0] == ref[PAREN[:2]],
          f"{by_id} {by_en} uallf {ref[PAREN[:2]]}")
    twin, twin_en = ask(c, *TWIN), ask(c, *TWIN[:2])
    check("both: by id, the word of that very item; by English the probe's (another item's)",
          twin == (api(c, *TWIN), False) and twin_en[0] == F.cap(TWIN[1], F.gloss(c, TWIN[1])) and twin[0] != twin_en[0],
          f"{twin} {twin_en}")
    miss_probe, miss_uallf = ask(c, *BY_ENGLISH, NO_ID), ask(c, PAREN[0], PAREN[1], NO_ID)
    check("both: the API misses: the probe answers; the probe misses too: UALLF answers",
          miss_probe[0] == F.cap(BY_ENGLISH[1], F.gloss(c, BY_ENGLISH[1])) and miss_probe[0] != ref[BY_ENGLISH]
          and miss_uallf[0] == ref[PAREN[:2]] and miss_uallf[0], f"{miss_probe} {miss_uallf}")
    town, zone, both_ = ask(c, "Zone", "Kargath")[0], ask(c, "Zone", "Badlands"), ask(c, "Zone", "Kargath, Badlands")
    odd = ask(c, "Zone", "Zz Nowhere Qq, Badlands")
    check("both: '<town>, <zone>': the words each has alone (ClassicUA's zone), not UALLF's whole line; one unknown: none",
          zone == (api(c, "Zone", "Badlands"), False) and both_ == (f"{town}, {zone[0]}", False) and odd == (None, False),
          f"{both_} {odd}")
    options(c, ref, check)
    zs = g.ZoneTextString
    check("both: the game's zone text is never written by a lookup",
          int(g.SPY.n) == 0 and txt(zs.GetText(zs)) == "Spy Zone", f"{int(g.SPY.n)} writes, {txt(zs.GetText(zs))!r}")
    check("both: no UADD error", not F.uadd_errors(c), F.uadd_errors(c)[:3])
    return sig(c)


def options(c, ref, check):
    """ClassicUA's options, switched in play: its API checks them on each call, and nothing is kept."""
    ask(c, *PAREN)                                        # asked while on: a kept answer would show below
    old = option(c, "translate_item", False)
    off_id, off_en = ask(c, *PAREN), ask(c, *IDS[1])
    option(c, "translate_item", old)
    check("both: translate_item off: an item the probe cannot ask: UALLF's word, not ClassicUA's (nothing kept)",
          off_id[0] == ref[PAREN[:2]], f"{off_id} uallf {ref[PAREN[:2]]}")
    check("both: translate_item off: an item the probe knows by English: UALLF's word, not ClassicUA's",
          off_en[0] == ref[IDS[1][:2]], f"{off_en} uallf {ref[IDS[1][:2]]}")
    ask(c, "Zone", "Elwynn Forest")
    old = option(c, "translate_zone", False)
    off_zone = ask(c, "Zone", "Elwynn Forest")
    option(c, "translate_zone", old)
    check("both: translate_zone off: UALLF's zone word, not ClassicUA's (nothing kept)",
          off_zone[0] == ref[("Zone", "Elwynn Forest")] and off_zone[0] != api(c, "Zone", "Elwynn Forest"), off_zone)
    old, size = option(c, "dev_mode", True), probe_size(c)
    dev = {"zone": ask(c, "Zone", "Westfall"), "id": ask(c, *PAREN), "plain": ask(c, "Npc", "Riding Horse")}
    asked = probe_size(c) - size
    option(c, "dev_mode", old)
    check("both: dev_mode on: the API still answers, the probe is not asked",
          dev["zone"] == (api(c, "Zone", "Westfall"), False) and dev["id"] == (api(c, *PAREN), False) and asked == 0
          and "ClassicUA" in providers(c), f"{dev} probe asked {asked}")
    old = option(c, "disable_all_translation", True)
    off = {"prov": providers(c), "zone": ask(c, "Zone", "Elwynn Forest"), "id": ask(c, *PAREN)}
    option(c, "disable_all_translation", old)
    check("both: disable_all_translation: ClassicUA is no source; UALLF answers",
          off["prov"] == ["UALLF"] and off["zone"][0] == ref[("Zone", "Elwynn Forest")]
          and off["id"][0] == ref[PAREN[:2]], off)


def second(c, first_sig, check):
    """A second session (saved variables of the first): the signature a module reads at its ADDON_LOADED."""
    pre = before_login(c, check, "second session")
    now = sig(c)
    check("second session: ProviderSig at ADDON_LOADED (before PLAYER_LOGIN) equals the one after login",
          pre == now == first_sig and pre.endswith("+api1"), f"before {pre!r} after {now!r} first {first_sig!r}")


def cua_only(c, check):
    check("ClassicUA only: Providers is ClassicUA", providers(c) == ["ClassicUA"], providers(c))
    got = {f"{r} {en}": ask(c, r, en, id) for r, en, id in IDS + (PAREN,)}
    want = {f"{r} {en}": (api(c, r, en, id), False) for r, en, id in IDS + (PAREN,)}
    check("ClassicUA only: names by id from its API", got == want and all(v[0] for v in want.values()), got)
    miss = ask(c, PAREN[0], PAREN[1], NO_ID)
    old = option(c, "translate_item", False)
    off = ask(c, *PAREN)
    option(c, "translate_item", old)
    check("ClassicUA only: no word anywhere, or its option off: no name, not a wait",
          miss == (None, False) and off == (None, False), f"{miss} {off}")
    check("ClassicUA only: no UADD error", not F.uadd_errors(c), F.uadd_errors(c)[:3])


STRAY = ('ClassicUA_API = { version = 1, GetItemName = function() return "Хиткий ґаджет" end, '
         'GetZoneName = function() return "Хиткий Ґизмо-дол" end } ClassicUA_Options = ClassicUA_Options or {}')


def no_cua(c, ref, check, who):
    """UALLF only (ref given) or neither: a ClassicUA_API left by something else, ClassicUA not loaded, is never used."""
    c.lua.execute(lua_str(STRAY))
    want = ["UALLF"] if ref else []
    got = {"prov": providers(c), "sig": sig(c), "id": ask(c, *PAREN), "zone": ask(c, "Zone", "Westfall")}
    check(f"{who}: a ClassicUA_API with ClassicUA not loaded is not asked",
          got["prov"] == want and got["sig"] == "" and got["id"][0] == (ref or {}).get(PAREN[:2])
          and got["zone"][0] == (ref or {}).get(("Zone", "Westfall")), got)
    check(f"{who}: no UADD error", not F.uadd_errors(c), F.uadd_errors(c)[:3])


# Item ids no item has, wrapped round the real GetItemName (made-up words): BARE answers its bare name whatever the
# English, FULL a fuller word when given the English. Every id asked of GetItemName and GetSpellName is noted.
SUFFIX = r'''
local t = ClassicUA_API
CUAT.seen = { item = {}, spell = {} }
local item, spell = t.GetItemName, t.GetSpellName
CUAT.undo = function() t.GetItemName, t.GetSpellName = item, spell end
t.GetItemName = function(id, en)
    CUAT.seen.item[#CUAT.seen.item + 1] = id
    if id == 990001 then return "бляшка" end
    if id == 990002 then return en and "бляшка ведмедя" or "бляшка" end
    return item(id, en)
end
t.GetSpellName = function(id, en)
    CUAT.seen.spell[#CUAT.seen.spell + 1] = id
    if id == 990012 then return "вогняна іскра (Ранг 2)" end
    return spell(id, en)
end
'''


def suffix_and_links(c, check):
    """An item's " of ..." suffix (cua_api.lua Word): a word by id equal to the bare name is no word; and the core's
    links (UADD/Names.lua): an item link's id reaches GetItemName, a spell link's never does."""
    c.lua.execute(lua_str(SUFFIX))
    g = c.lua.globals()
    got = {"bare": ask(c, "Item", "Tin Plate of the Bear", 990001), "full": ask(c, "Item", "Tin Plate of the Bear", 990002)}
    check("both: an item ' of ...' by id: ClassicUA's bare name is refused, a fuller word is used",
          got["bare"][0] != "Бляшка" and got["full"] == ("Бляшка ведмедя", False), got)
    rank = {"bare": ask(c, "Spell", "Fireball (Rank 2)", 133), "whole": ask(c, "Spell", "Fire Spark (Rank 2)", 990012)}
    check("both: a spell '(Rank N)' by id: ClassicUA's word without the rank is refused, a whole word is used",
          rank["bare"][0] != F.cap("Fireball", api(c, "Spell", "Fireball", 133))
          and rank["whole"] == ("Вогняна іскра (Ранг 2)", False), rank)
    g.CUAT.seen.item, g.CUAT.seen.spell = c.lua.table(), c.lua.table()
    link = c.lua.eval("function(s, k) return UADD.NameText(s, k) end")
    item = link(lua_str("|cffffffff|Hitem:2589::::::::60:::::|h[Linen Cloth]|h|r"), "item")
    spell = link(lua_str("|cff71d5ff|Hspell:133|h[Fireball]|h|r"), "spell")
    item, spell = (txt(x[0] if isinstance(x, tuple) else x) if x is not None else None for x in (item, spell))
    seen = {k: list(g.CUAT.seen[k].values()) for k in ("item", "spell")}
    check("both: an item link's id reaches GetItemName; a spell link asks by English only (UADD/Names.lua)",
          seen["item"] == [2589] and seen["spell"] == [] and "Лляна тканина" in (item or "")
          and "Вогняна куля" in (spell or ""), f"{seen} {item!r} {spell!r}")
    g.CUAT.undo()


ZONE_OFF = "function CUAT.setup() ClassicUA_Options = ClassicUA_Options or {} ClassicUA_Options.translate_zone = false end"


def expected(c, again, check):
    """ClassicUA's zone option off (the probe off), before login. again: UADD_DB.cuaApi kept from the last session
    (cua_api.lua Expected): a name by id waits for the API, the signature is the one after login. A first session:
    as before (UALL Forever's word at once; the signature may change once, at login)."""
    P, g = c.lua.globals().CUAT.P, c.lua.globals()
    before = {"sig": txt(P.sig), "npc": pair(P.npc), "loggedIn": bool(P.loggedIn), "apiOn": bool(P.apiOn)}
    after = sig(c)
    who = "zone option off, " + ("second session" if again else "first session")
    if again:
        check(f"{who}: before login a name by id is 'not now'; ProviderSig equals the one after login",
              not before["loggedIn"] and before["apiOn"] and before["npc"] == (None, True)
              and before["sig"] == after and after.endswith("+api1"), f"{before} after {after!r}")
    else:       # the route's answer is UALL Forever's own then (its "not now" before login included)
        check(f"{who}: before login ClassicUA is no source yet (as before), its signature '' changes once at login",
              not before["loggedIn"] and not before["apiOn"] and before["sig"] == ""
              and after.endswith("+api1") and g.UADD_DB.cuaApi is not None, f"{before} after {after!r}")
    check(f"{who}: by id ClassicUA's API answers after login; no UADD error",
          ask(c, *IDS[0]) == (api(c, *IDS[0]), False) and not F.uadd_errors(c), F.uadd_errors(c)[:3])


def old_cua(c, ref, check):
    """An old ClassicUA: no ClassicUA_API after login (saved variables of a session that had it)."""
    g = c.lua.globals()
    early = {"api": g.ClassicUA_API, "wait": bool(g.UADD.UALL.cua.api.Waiting()), "zone": ask(c, "Zone", "Durotar")}
    check("old ClassicUA: no API after login: not waiting for it; before the probe is ready a name waits",
          early["api"] is None and not early["wait"] and early["zone"] == (None, True), early)
    s, v = sig(c), version(c)
    check("old ClassicUA: ProviderSig has no +api1; UADD_DB.cuaApi is cleared", s == f"ClassicUA={v}"
          and g.UADD_DB.cuaApi is None, f"{s} {g.UADD_DB.cuaApi}")
    F.wait(c, 2)
    got = {"id": ask(c, *IDS[1]), "paren": ask(c, *PAREN), "zone": ask(c, "Zone", "Elwynn Forest")}
    check("old ClassicUA: by id the probe asks by English; what it refuses goes to UALLF",
          got["id"][0] == F.cap(IDS[1][1], F.gloss(c, IDS[1][1])) and got["paren"][0] == ref[PAREN[:2]]
          and got["zone"][0] == F.cap("Elwynn Forest", F.gloss(c, "Elwynn Forest")), got)
    check("old ClassicUA: no UADD error", not F.uadd_errors(c), F.uadd_errors(c)[:3])
