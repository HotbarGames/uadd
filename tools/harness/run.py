"""Runs the flow checks and prints each one. Usage: python3 tools/harness/run.py

Needs lupa (pip install lupa) and the Forever AddOns folder (UADD_ADDONS_DIR overrides it).
The Dungeon Journal module's checks (flow_dj_module.py) run after the main flow when
ForeverDungeonJournal and UALLF are in that folder; otherwise they are skipped with a note.
UADD_OpenMap's checks run with them, on a stand-in for OpenMap (flow_openmap.py).
UADD_DialogueUI's checks run next, on a stand-in for DialogueUI (flow_dialogueui.py).
UADD_ForeverXPBar's checks run next, on a stand-in for ForeverXP Bar (flow_fxpb.py).
UADD_Auctionator's checks run next, on a stand-in for Auctionator (flow_auc.py; its popup buttons: flow_auc_popup.py;
the same core popup helper in LiteMount, TomTom, Forever Quest Pins and Attune: flow_popups.py).
UADD_Attune's checks run next, on a stand-in for Attune (flow_att.py).
UADD_LayerSwap's checks run next, on a stand-in for LayerSwap (flow_lsw.py).
UADD_AutoPotion's checks run next, on a stand-in for Auto Potion (flow_autopotion.py).
UADD_Bagnon's checks run next, on stand-ins for Bagnon and Bagnon_Config (flow_bagnon.py).
UADD_Mastercraft's checks run next, on a stand-in for Mastercraft (flow_mastercraft.py; «Українська» in its
language menu: flow_mc_lang.py).
UADD_WhatsTraining's checks run next, on a stand-in for What's Training? (flow_whatstraining.py).
UADD_TomTom's checks run next, on a stand-in for TomTom (flow_tomtom.py; the arrow title's font: flow_tomtom_arrow.py).
UADD_WaypointUI's checks run next, on a stand-in for Waypoint UI (flow_wp.py).
UADD_ForeverQuestPins's checks run next, on the real Forever Quest Pins (flow_fqp.py).
UADD_RareScanner's checks run next, on a stand-in for RareScanner (flow_rarescanner.py).
UADD_Pawn's checks run next, on a stand-in for Pawn that runs Pawn's own locale files (flow_pawn.py).
UADD_GatherMate2's checks run next, on a stand-in for GatherMate2 that runs GatherMate2's own libraries and
locale files (flow_gm.py).
UADD_Scrap's checks run next, on the real Scrap2 and its two load-on-demand parts (flow_scrap.py).
UADD_SpeedyAutoLoot's checks run next, on a stand-in for Speedy AutoLoot that runs its own two files (flow_sal.py).
UADD_LiteMount's checks run next, on a stand-in for LiteMount that runs its own Localization.lua (flow_litemount.py).
UADD_WhatTheWhisper's checks run next, on a stand-in for WhatTheWhisper that runs its own locale files (flow_wtw.py).
UADD_LootTriage's checks run next, on a stand-in for LootTriage fed its English at run time (flow_lt.py).
UADD_WowheadQuickLink's checks run next, on a stand-in for Wowhead Quick Link that runs its own Lua files (flow_wql.py).
UADD_BugSack's checks run next, on a stand-in for BugSack fed its English at run time (flow_bs.py).
UADD_GearQuestForever's checks run next, on a stand-in for GearQuest Forever fed its English at run time (flow_gq.py).
UADD_RoadToSixty's checks run next, on a stand-in for Road to Sixty (flow_rts.py), then its half-translation
check (flow_rts_halves.py).
UADD_OneForAll's checks run next, on a stand-in for OneForAll (flow_ofa.py), then its half-translation check
(flow_ofa_halves.py).
UADD_LeatrixSounds's checks run next, on a stand-in for Leatrix Sounds (flow_ls.py).
UADD_ShortestPathForever's checks run next, on a stand-in for Shortest Path Forever (flow_spf.py).
UADD_EllesmereUI's checks run next, on a stand-in for EllesmereUI (flow_eui.py).
UADD_DBM's checks run next, on a stand-in for Deadly Boss Mods (flow_dbm.py).
UADD_GTFO's checks run next, on a stand-in for GTFO (flow_gtfo.py).
UADD_AtlasLoot's checks run next, on a stand-in for AtlasLoot Forever (flow_alf.py).
UADD_ForeverUwU's checks run next, on a stand-in for Forever UwU (flow_uwu.py).
UADD_BigWigs's checks run next, on a stand-in for BigWigs (flow_bw.py).
UADD_SpellActivationOverlay's checks run next, on a stand-in for SpellActivationOverlay 3.1.5 (flow_sao.py).
UADD_FitCraft's checks run next, on a stand-in for FitCraft (flow_fcr.py).
UADD_FlightPathFitness's checks run next, on a stand-in for Flight Path Fitness (flow_fpf.py).
UADD_PriceHead's checks run next, on a stand-in for PriceHead (flow_ph.py).
UADD_BetterBlizzFrames's checks run next, on a stand-in for BetterBlizzFrames (flow_bbf.py).
UADD_LastTarget's checks run next, on the real Last Target, which is ours (flow_ltg.py).
UADD/Missed.lua's checks (texts noted in English, flow_missed.py) run next, on the LayerSwap stand-in.
UADD/Hash.lua's checks (texts by hash, flow_hash.py) run next.
ClassicUA as the first name source (flow_classicua.py, lesson 25: its zone hook is a harness stand-in that calls
ClassicUA's real options and glossary; ClassicUA's own API hidden) runs next, and ClassicUA's public API (flow_cua_api.py:
ClassicUA_API first, the probe second, lesson 103), then Questie's level letter (flow_qtag.py, lesson 39: also with
another addon's Ukrainian for Questie first), then Questie's map coordinates (flow_questie_coords.py), then the key
notice (flow_keynotice.py).
The keyboard check (flow_focus.py: every stand-in and the modules that load with them; after login no text
box has the keyboard, docs/LESSONS2.md lesson 16) runs next.
The core's button fonts and box guard alone (flow_button.py: a button's state objects get our Cyrillic copies and
back, the box guard finds and repairs boxes by width, lesson 46; `--prove` cuts each fix) run next, and Shortest
Path Forever's middle dot on a game font family (flow_spfdots.py, lesson 70, a stand-in panel, core only), and
/uadd test fonts' check window (flow_testwin.py: every symbol the core fixes in every font, red when bad, core only),
and /uadd test's tester window (flow_testpanel.py: recording, the clear confirm, the checks, save, the aliases).
Another addon's Latin font put on every font object (flow_font_sweep.py, lesson 114) and on the chat windows
(flow_font_chat.py) runs with them, and our names of addons' pages in the game's Options list (flow_tree_rows.py, lesson 30).
The safeguards (flow_safe.py: a failing module falls back to English, the guard puts game-wide breakage
right, lesson 19) run next; `python3 tools/harness/flow_safe.py --prove` shows each step fail without its fix.
The tooltip line that waits for a game name (flow_core_tipwait.py: no miss in combat or with the key held, ours
after; the addon's call found under many hooks; `--prove` cuts each fix) runs with them.
Then /uadd all off and /uadd all on (flow_all.py: every module off and on at once, each font back, a module the
player turned off stays off; `--prove` cuts each fix), then /uadd selftest (flow_selftest.py, on OneForAll),
then the key judge (flow_keyjudge.py: each key press judged while /uadd missed on), then why ours ended English
(flow_lost.py: UADD/Lost.lua's rows while /uadd missed on, the font cap among them, lesson 108).
After each of these, "tooltip font object back after clear: <key>" (tipfont.py, wow_fontfam.lua, lesson 18):
no tooltip line that UADD pinned to a font file stays pinned once the tooltip is cleared.
Each module's flow also runs the half-translation check (halves.py, halves_mods.py); a module in
halves_cover.COVERED whose flow gave no "no half-translated line: <module>" result fails here.
The flows run side by side, one process each (pool.py, jobs.py), and print in the order above;
UADD_JOBS=1 runs them one after another in this process (docs/TESTING.md).
Results of jobs whose inputs did not change are reused (jobcache.py; never in CI or the suite); --fresh runs all.
Exit code 0 = every check passed, 1 = a check failed, 2 = cannot run here.
"""
import json
import os
import sys
import time

START = time.time()             # before any input of a check is read (jobcache.py)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import halves_cover  # noqa: E402
import loader  # noqa: E402
import session  # noqa: E402


def halves_guard(checks, skipped=()):
    """[(name, detail)]: one per module in halves_cover.COVERED (not skipped) with no half-translation
    result among the checks, so a flow that stops calling its check cannot pass quietly."""
    return [(f"half-translation check ran: {mod}", "its flow gave no 'no half-translated line' result")
            for mod in halves_cover.COVERED if mod not in skipped
            and not any(f"no half-translated line: {mod} " in c.name for c in checks)]


def run_all(cache=None):
    """Every flow, side by side (jobs.py, also for `cache`). Returns (checks, facts, notes)."""
    import flow
    import flow_att
    import flow_auc
    import flow_auc_popup
    import flow_popups
    import flow_autopotion
    import flow_bagnon
    import flow_mastercraft
    import flow_mc_lang
    import flow_pl_lang
    import flow_wtw_fonts
    import flow_wtw_lang
    import flow_fxpb_lang
    import flow_tomtom
    import flow_tomtom_arrow
    import flow_tomtom_place
    import flow_tomtom_menu
    import flow_wp
    import flow_wp_obj
    import flow_wp_obj2, flow_wp_obj3
    import flow_fqp
    import flow_rarescanner
    import flow_pawn
    import flow_gm
    import flow_scrap
    import flow_sushi_popup
    import flow_sal
    import flow_litemount
    import flow_wtw
    import flow_lt
    import flow_dci
    import flow_wql
    import flow_bs
    import flow_button
    import flow_chat_table
    import flow_font_chat
    import flow_font_sweep
    import flow_spfdots
    import flow_tree_rows
    import flow_testwin
    import flow_testpanel
    import flow_gq
    import flow_rts
    import flow_rts_halves
    import flow_gb
    import flow_ofa
    import flow_ofa_halves
    import flow_lp
    import flow_lm
    import flow_ls
    import flow_spf
    import flow_eui
    import flow_dt
    import flow_pl
    import flow_tmw
    import flow_lim
    import flow_wfit
    import flow_wfit_lang
    import flow_ofa_lang
    import flow_ofa_menus
    import flow_quillshade
    import flow_dbm
    import flow_gtfo
    import flow_wff
    import flow_alf
    import flow_uwu
    import flow_bw
    import flow_sao
    import flow_fcr
    import flow_fpf
    import flow_bgt
    import flow_syn
    import flow_ph
    import flow_wub
    import flow_bbf
    import flow_ltg
    import flow_dialogueui
    import flow_dj_module
    import flow_classicua
    import flow_cua_api
    import flow_qtag
    import flow_questie_coords
    import flow_questie_lang
    import flow_controls
    import flow_questie_journey
    import flow_questie_gamewords
    import flow_keynotice
    import flow_focus
    import chaos
    import flow_fxpb
    import flow_hash
    import flow_lsw
    import flow_missed
    import flow_safe
    import flow_core_tipwait
    import flow_all
    import flow_selftest
    import flow_keyjudge
    import flow_lost
    import flow_whatstraining
    import flow_openmap_hold
    import flow_openmap_pills
    import flow_openmap_nodes
    import jobs
    # (facts key, flow module), in run order; each also gets the tooltip font check (tipfont.py)
    checks, facts, notes, missing = jobs.run_all((
        ("dialogueui", flow_dialogueui), ("fxpb", flow_fxpb), ("auc", flow_auc), ("aucpop", flow_auc_popup),
        ("att", flow_att), ("lsw", flow_lsw), ("ap", flow_autopotion), ("bgn", flow_bagnon), ("mc", flow_mastercraft),
        ("mcl", flow_mc_lang), ("pll", flow_pl_lang),("wtwl", flow_wtw_lang), ("fxpbl", flow_fxpb_lang), ("wt", flow_whatstraining), ("tt", flow_tomtom), ("tta", flow_tomtom_arrow),
        ("ttp", flow_tomtom_place), ("ttm", flow_tomtom_menu), ("wp", flow_wp), ("wpobj", flow_wp_obj), ("wpobj2", flow_wp_obj2), ("wpobj3", flow_wp_obj3),
        ("fqp", flow_fqp),
        ("rs", flow_rarescanner), ("pawn", flow_pawn), ("gm", flow_gm), ("scrap", flow_scrap),
        ("sushipop", flow_sushi_popup), ("sal", flow_sal), ("litemount", flow_litemount), ("wtw", flow_wtw), ("wtwf", flow_wtw_fonts),
        ("lt", flow_lt), ("dci", flow_dci), ("wql", flow_wql), ("bs", flow_bs), ("gq", flow_gq), ("rts", flow_rts),
        ("rtsh", flow_rts_halves), ("gb", flow_gb), ("ofa", flow_ofa), ("ofah", flow_ofa_halves), ("lp", flow_lp), ("lm", flow_lm),
        ("ls", flow_ls),
        ("spf", flow_spf), ("eui", flow_eui), ("dt", flow_dt), ("pl", flow_pl), ("tmw", flow_tmw), ("lim", flow_lim), ("wfit", flow_wfit),
        ("wfitl", flow_wfit_lang), ("ofal", flow_ofa_lang), ("ofam", flow_ofa_menus), ("ofaq", flow_quillshade),
        ("dbm", flow_dbm), ("gtfo", flow_gtfo), ("wff", flow_wff),
        ("uwu", flow_uwu), ("bw", flow_bw), ("alf", flow_alf), ("sao", flow_sao),
        ("fcr", flow_fcr), ("fpf", flow_fpf), ("bgt", flow_bgt), ("syn", flow_syn),
        ("ph", flow_ph), ("wub", flow_wub),
        ("bbf", flow_bbf),
        ("ltg", flow_ltg), ("pops", flow_popups), ("missed", flow_missed), ("hash", flow_hash),
        ("cua", flow_classicua), ("qtag", flow_qtag), ("qcoords", flow_questie_coords), ("ql", flow_questie_lang), ("qctl", flow_controls), ("qjourney", flow_questie_journey), ("qgame", flow_questie_gamewords), ("keynotice", flow_keynotice),
        ("cuaapi", flow_cua_api),
        ("focus", flow_focus),
        ("fontsweep", flow_font_sweep), ("fontchat", flow_font_chat), ("chattable", flow_chat_table),
        ("button", flow_button), ("spfdots", flow_spfdots), ("testwin", flow_testwin), ("testpanel", flow_testpanel), ("omh", flow_openmap_hold), ("omp", flow_openmap_pills),
        ("omn", flow_openmap_nodes), ("treerows", flow_tree_rows), ("safe", flow_safe), ("tipwait", flow_core_tipwait), ("all", flow_all), ("selftest", flow_selftest),
        ("keyjudge", flow_keyjudge), ("lost", flow_lost),
        ("chaos", chaos)), cache)
    skipped = ["UADD_OpenMap"] if missing else []      # its flow runs with the journal's
    checks += [flow.Check(name, False, why) for name, why in halves_guard(checks, skipped)]
    return checks, facts, notes


def kept_results(argv):
    """(makes the jobcache.Cache, None), or (None: every job runs and nothing is kept, why)."""
    import jobcache
    import jobinputs
    why = jobcache.off()
    if why:
        return None, why
    base = jobinputs.Inputs()               # what this process reads before it forks the jobs: inputs of each
    jobinputs.install()
    jobinputs.to(base)
    return (lambda: jobcache.Cache(START, base, wants_fresh="--fresh" in argv)), None


def main(argv=()):
    unknown = [a for a in argv if a != "--fresh"]
    if unknown:                             # it runs every flow; a module key used to be ignored silently
        print("run.py takes only --fresh and runs the full harness; unknown: " + " ".join(unknown))
        print("for one module run its own flow: python3 tools/harness/flow_<x>.py (tools/modules.py lists them)")
        return 2
    if loader.lua_runtime() is None:
        print("cannot run: lupa is not installed (pip install lupa)")
        return 2
    missing = session.missing_addons()
    if missing:
        print("cannot run: missing addons: " + ", ".join(missing))
        return 2
    t0 = time.time()
    cache, why = kept_results(argv)
    checks, facts, notes = run_all(cache)
    if why:
        notes.append(f"results of earlier runs: none reused ({why})")
    bad = [c for c in checks if not c.ok]
    for c in checks:
        print(("ok    " if c.ok else "FAIL  ") + c.name + (f"  [{c.detail}]" if c.detail else ""))
    for n in notes:
        print("note  " + n)
    print(json.dumps(facts, ensure_ascii=False))
    print(f"{len(checks) - len(bad)}/{len(checks)} passed in {time.time() - t0:.0f} s")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
