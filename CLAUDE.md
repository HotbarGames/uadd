# UADD

## Lessons (index; full lessons by number)

@docs/LESSONS-INDEX.md

Before you write module code (Lua of `UADD/` or `UADD_*/`, not only words), use the index above (already loaded: never Read it again), then read in full
every lesson of the index groups your change touches. Reviewers of module code read all `docs/LESSONS*.md`
files (not the index) in full.

## Translation skills

They live outside this repo, in the workspace folder above it (`../.claude/skills/`): a private GitHub repo, HotbarGames/hotbar-claude.

- `update-translations`: after the addons update, or after a test with `/uadd missed on`.
  It runs `tools/drift.py` and `tools/missed.py` first; when both are empty it stops at once.
- `translate-addon`: a new addon, from `docs/LESSONS.md` "Before a new addon" to the
  owner's test.
- `translations-review`: about every 5 runs (`python3 tools/ledger.py summary` says when).
  Each run adds a row with `python3 tools/ledger.py add` (`../.claude/ledger.tsv`, in the private skills repo).

## Other addons' texts

**Rule.** Never commit another addon's text or code in bulk unless its licence allows it.
The words and short phrases we translate are fine for any addon (owner, 2026-12-08: "we only take specific
words/phrases to translate so it should be green"): a licence only adds the addon to a list below, it is never
a question or news for the owner.

- Not allowed (all rights reserved): Auctionator (LICENSE: All Rights Reserved), Bagnon and BagBrother
  (TOC: All Rights Reserved; Bagnon's texts are in BagBrother), Mastercraft and Mastercraft_Inbox
  (LICENSE.txt: all rights reserved), Attune, DialogueUI,
  ForeverXPbar, ForeverDungeonJournal, LayerSwap, AutoPotion (no licence file), TomTom and RareScanner (TOC:
  All Rights Reserved), Pawn (CC BY-NC-ND 3.0: no derivatives), GatherMate2 (TOC: ARR, while its
  LICENSE.txt says GPL-2.0; treated as ARR until the owner settles it), Scrap, DeleteCheapestItem Reloaded, BugSack, EllesmereUI, Details! Damage Meter, Deadly Boss Mods, BigWigs, LittleWigs and BetterBlizzFrames (TOC: All Rights Reserved),
  Flight Path Fitness (LICENSE.txt: all rights reserved), Baganator and Syndicator (LICENSE: All Rights Reserved),
  Speedy AutoLoot, Waypoint UI, WhatTheWhisper, LootTriage, Wowhead Quick Link, Road to Sixty, GearQuest Forever, Leatrix Plus, Leatrix Maps, Leatrix Sounds, Liminal Passage, GTFO, Plater, WoW Fitness, WoW Forever Fitness and FitCraft (no licence file).
- Allowed: Questie (GPL-3.0), Forever Quest Pins (GPL-3.0), LiteMount (GPL-2.0), OneForAll and Shortest Path Forever (GPL-3.0-or-later), TellMeWhen (GPL-3.0), Forever UwU (GPL-3.0), AtlasLoot Forever (GPL-2.0), SpellActivationOverlay 3.1.5 (MIT), Glowing Bars (MIT), PriceHead (MIT), Wuber (GPL-3.0), Last Target (MIT), OpenMap (MIT; its notice must go with copies),
  What's Training? (MIT; its
  notice must go with copies). See `THIRD-PARTY-NOTICES.md`.

For the not-allowed ones:

- Our data keeps only our Ukrainian, keyed by the addon's own locale key or by a hash of the English.
- Read the English from the installed addon at build or test time. Never commit it; write files made from it
  to a git-ignored place (add the path to `.gitignore`).
- No English of theirs in comments.
- `tools/harness/` stand-ins may use a few short real labels (the check allows 10 per file), not bulk.

**Why.** This repo is public. A bulk copy of an all-rights-reserved addon breaks its authors' rights, and
CurseForge can pull the whole project for it.

**How to check.** `python3 tools/check_repo.py` (the pre-push hook runs it). Lines that start with `[copy]`
are this rule. It reads the addons (their `.lua` and `.xml`) from `$UADD_ADDONS_DIR`, else the pin
(`local/addons-pinned/`, `tools/pin_addons.py`), else the WoW `_forever_` AddOns folder (`tools/addons_path.py`,
the only file that names it); one that is not there is a note, not a problem. It checks tracked
files and untracked ones git does not ignore. It counts their sentences (any file outside `tools/harness/`:
none; one harness file: 10; all harness files together: 20) and their short labels ("Buy Now"), which fail
only in bulk (a limit per addon, per file). The scan is cached in `tools/.cache/` (git-ignored) until a file
it reads changes; delete it to force a fresh scan. Thresholds: `tools/copy_check.py`; what counts as a
sentence or a label, and the scan itself: `tools/copy_scan.py`.

## No half translations

**Rule.** A line is all Ukrainian or all English, never a mix. A template ("Level %s") may fill a slot only
with a value (a number, a time, money, a link), a name we translate, or a slot marked free (one that holds a
name as it is: a player, an addon, a version). If any slot holds other English, the whole line stays English.
Text the player wrote (a pin's note, chat) is never changed, on or off: only our words around it.

**Why.** A half line ("Рівень card theme") looks broken and is harder to read than plain English. It also
hides a missing translation, so nobody adds it.

**How to check.** `python3 tools/harness/run.py` runs the check (`tools/harness/halves.py`). For each module
it takes every real template, puts made-up English ("wobbly gizmo") in each slot, and sends the text through
the module's own translate code (`tools/harness/halves_mods.py`, one function per module). Any output that is
not the input but still has the made-up English fails, and so does a path that takes over 5 ms on one long or
tricky text (`halves.hard`: many short Cyrillic words, a 160-byte note, many separators). Each template must also fit: with its real sample
values the output must differ from the input. A template that stays English goes in `UNFIT` in
`tools/halves_unfit.py` (imported by `tools/halves_cover.py`) with a reason (a real gap: no Ukrainian for it); an `UNFIT` entry that fits now, or
whose template is gone, fails too. Feed texts the way the addon really builds them (OpenMap: its English
around L's words, which are ours). `run.py` fails a module in `COVERED` whose flow gave no result.
`python3 -m unittest tools.test_halves` makes sure no module is missed: each `UADD_*` folder is in
`COVERED` or `NO_SLOTS` (with a reason), its flow really calls its function (not in a comment), and each
free-slot mark points to a real `%s` slot. Free slots are marked here, by English or locale key:

- ForeverXPBar: `FREE`, `BLANK` and `COLOUR` in `tools/fxpb_words.py` (`COLOUR`: slots that hold only an item
  quality colour code; Words.lua keeps one only when it is exactly `|c` and 8 hex digits).
- LayerSwap: `FREE` and `BLANK` in `tools/lsw_words.py`.
- AutoPotion: `FREE` and `GLUED` in `tools/make_ap_text.py`.
- Bagnon: `FREE` in `tools/make_bgn_text.py` (`VALUE`: slots that hold only a number or money).
- DialogueUI: `SLOTS` in `UADD_DialogueUI/Slots.lua` (what each `%s` holds).
- Auctionator: `FREE` in `UADD_Auctionator/Words.lua`; code texts: `SLOTS` in `tools/make_auc_text.py`.
- Attune: `KIND`, `BYKEY` and `FREE` in `UADD_Attune/Pairs.lua`.
- OpenMap: `Lc.FREE` in `UADD_OpenMap/Locale.lua`.
- Questie: none free; its one template is the map coordinates line (`UADD_Questie/Coords.lua`), whose four slots
  hold only numbers (`halves_mods.questie`). UALL Forever translates its tracker.
- What's Training?: none free; what each slot holds (value, game name, our text) is in `tools/wt_rules.py`.
- TomTom: `SORTS` in `tools/tt_rules.py` (`f`: a waypoint title, a profile or page name, a sender).
- RareScanner: `SORTS` in `tools/rs_rules.py` (`v` value, `f` free name, `n` game name, `t` our text, `u` a
  duration with English units: the line stays English).
- Pawn: `SORTS` in `tools/pawn_rules.py` (`v` value, `f` free name: a scale, player or realm name, `n` game
  name, `t` our text: the line stays English when a slot holds an `n`).
- GatherMate2: `SORTS` in `tools/gm_rules.py` (same marks as Pawn; `f`: an addon's folder name kept as it is;
  the pin menu's node name is `n`, so that line stays English).
- Scrap: `SORTS` in `tools/scrap_rules.py` (`v` money or a count, `f` a tag's or addon's own name, `n` an item's game
  name, `t` our text).
- Speedy AutoLoot: `SORTS` in `tools/sal_rules.py` (only `v`: the sound's number).
- BetterBlizzFrames: `SORTS_KEY` and `GLUED` in `tools/bbf_rules.py` (`f`: a profile's or streamer's name, what the
  player typed; `t` our text, `u` a duration: English when the slot is not ours).

A new module that fills slots gets a function in `tools/harness/halves_mods.py` and a line in `COVERED`. Mark a slot free
only when the game or the addon puts a name there that has no translation; never one that holds only a
colour code, a number or a clock. In modules that find whole lines on screen (`glue=True` in
`halves_mods*.py`), a free slot at a template's start or end is also fed a name glued to made-up English ("   ",
a line break, " - "), as when the addon glues two texts (`docs/LESSONS.md`, lesson 7).
