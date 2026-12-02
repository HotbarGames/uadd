"""Live-names checks (flow_live.lua): names found in a running game show in Questie at once.

Questie keeps its own quest, NPC and item objects. After a collection they must hold the
Ukrainian names in the same session, with no /reload: the quest QuestieDB.GetQuest hands out,
the object Questie's quest log holds (and it must be that same object, not a stale copy), and
the NPC and item objects. A /reload must give exactly the same names.
"""
import re

from loader import txt

CYRILLIC = re.compile("[Ѐ-ӿ]")
READY = "назви готові"        # starts the /reload line; names shown in Questie get no chat line (2026-12-02)
LOG = [97291, 867, 4921, 7, 8386, 33]     # F.logIds in flow_live.lua


def told(c):
    """How the module's collections ended so far (ns.Told in UADD_Questie/Module.lua): (shown, reload)."""
    t = c.H.ns.UADD_Questie.Told
    return int(t.shown), int(t.reload)


class Live:
    def __init__(self, f):
        self.f = f
        self.names = None

    def got(self, c):
        return [txt(x) for x in c.lines(c.F.questieNames())]

    def expected(self, c):
        """The names we published, in the order questieNames() lists them."""
        m = c.H.ns.UADD_Questie.Names.maps
        out = [f"quest 2={txt(m.Quest[2])}"]
        out += [f"log {i}={txt(m.Quest[i])}" for i in LOG]
        return out + [f"npc 6={txt(m.Npc[6])}", f"item 5064={txt(m.Item[5064])}"]

    def english(self, c, step):
        """Before any names are known: Questie's objects are English (so the later check means something)."""
        got = self.got(c)
        uk = [x for x in got if CYRILLIC.search(x)]
        self.f.check(f"{step}: Questie's own objects English", not uk and len(got) == 9, str(uk or got))

    def shown(self, c, step):
        """Questie's own objects carry our Ukrainian names, and none is stale."""
        got, want = self.got(c), self.expected(c)
        bad = [f"{a} (want {b})" for a, b in zip(got, want) if a != b or not CYRILLIC.search(a)]
        self.f.check(f"{step}: Questie's quest, quest-log, NPC and item objects Ukrainian, none stale",
                     len(got) == len(want) and not bad, "; ".join(bad[:3]) or f"{len(got)} names")
        return got

    def first(self, c, chat):
        """The first collection: one rebuild, Ukrainian at once, ended as shown, and no chat line about it
        (the owner, 2026-12-02: the player sees the names; a "ready" line was noise)."""
        frames, done = c.F.settle()
        self.f.check("live: Questie's rebuild finishes", done, f"{frames} frames")
        self.f.check("live: Questie rebuilt exactly once", c.F.resets == 1, str(c.F.resets))
        self.names = self.shown(c, "live")
        self.f.check("live: the collection ended as shown, no /reload asked", told(c) == (1, 0), str(told(c)))
        ready = [x for x in chat() if READY in x]
        self.f.check("live: no chat line when the names are shown", not ready, str(ready))
        self.f.facts["questie_names_live"] = self.names

    def same_after_reload(self, c):
        got = self.shown(c, "reload")
        self.f.check("reload: the same names as the live session", got == self.names, str(got[:3]))

    def extra(self, c, step, after):
        """A logged quest with an English title and a translated target (flow_live.lua F.pickExtra,
        chosen at run time from UALL Forever and QuestieDB). Before: its map pins are English. After the
        live apply: the pins of the NPCs that drop its item carry UALLF's Ukrainian names, the title stays
        English, and every tooltip points at the quest's current objectives."""
        name = f"{step}: English-titled logged quest, map pins and tooltips " + (
            "English" if not after else "Ukrainian and fresh")
        e = c.F.extra
        if not e:
            self.f.check(name, False, "no quest fits: none that UALL Forever lacks by id and title, with one item "
                         "objective whose item and dropping NPCs UALL Forever names (flow_live.lua F.pickExtra)")
            return
        N, src = c.H.ns.UADD_Questie.Names, c.H.ns.UALLF
        npcs = sorted(int(k) for k in e.npcs.keys())
        got = [txt(x) for x in c.lines(c.F.objectiveNames(e.id))]
        title = [x for x in got if x.startswith("title=")]
        spawns = {int(x.split()[1].split("=")[0]): x.split("=", 1)[1] for x in got if x.startswith("spawn ")}
        tips = [x for x in got if x.startswith("tooltip ")]
        ok = title == [f"title={txt(e.title)}"] and all(i in spawns for i in npcs) and bool(tips)
        if not after:
            ok = ok and not any(CYRILLIC.search(v) for v in spawns.values())
        else:
            want = {i: txt(src.npcNames[e.npcs[i]]) for i in npcs}
            ok = ok and all(CYRILLIC.search(w) and spawns.get(i) == w and txt(N.maps.Npc[i]) == w
                            for i, w in want.items()) and all(x.endswith(" fresh") for x in tips)
        self.f.check(name, ok, f"quest {int(e.id)} {txt(e.title)!r}, item {txt(e.itemName)!r}: " + "; ".join(got[:8]))

    def failures(self, c, collect):
        """Each way the live path can go wrong ends with one "/reload" message and no "shown"."""
        pump = c.ev("function(s) return HARNESS.pump(math.floor(s / 0.05), nil, 0.05) end")
        cases = [("rebuild never ends", lambda: c.F.stuckReset(True), lambda: c.F.stuckReset(False), 20, 15),
                 ("Questie never starts", lambda: c.F.notStarted(True), lambda: c.F.notStarted(False), 110, 15),
                 ("end of collection fails", c.F.failAtFinish, lambda: None, None, 5)]
        for name, setup, teardown, early, late in cases:
            before, was = len(c.chat()), told(c)
            setup()
            c.slash("questie rebuild")
            collect()
            too_soon = []
            if early is not None:              # nothing said (and nothing ended) while we still wait
                pump(early)
                too_soon = [x for x in c.chat()[before:] if READY in x]
                if told(c) != was:
                    too_soon.append(f"ended early {told(c)}")
            pump(late)
            teardown()
            said = [x for x in c.chat()[before:] if READY in x]
            self.f.check(f"{name}: player told to /reload once, not before giving up",
                         not too_soon and len(said) == 1 and "/reload" in said[0]
                         and told(c) == (was[0], was[1] + 1), f"{too_soon or said} {was}->{told(c)}")

    def fallback(self, c, run):
        """The Questie function we need is missing: the old way, saved and shown after /reload."""
        before, resets, was = len(c.chat()), c.F.resets, told(c)
        c.F.breakLive(True)
        run()
        c.F.breakLive(False)
        said = [x for x in c.chat()[before:] if READY in x]
        self.f.check("live path missing: player told to /reload",
                     len(said) == 1 and "/reload" in said[0] and c.F.resets == resets
                     and told(c) == (was[0], was[1] + 1), f"{said} {was}->{told(c)}")
