"""Which Deadly Boss Mods texts UADD_DBM translates, what each template slot holds, the batches, and the check.
Used by tools/make_dbm_text.py (through tools/key_text.py) and tools/dbm_source.py. Deadly Boss Mods is all rights
reserved (DBM-Core/LICENSE).

Nothing here names its English: a locale text is named by its path (L.KEY: DBM-Core localization, CL.KEY: its
common words, G.KEY: DBM-GUI's; a table entry L.TABLE.entry), a literal by its hash Code.<hash>.
Slot letters (key_text.py), one per slot of the SHOWN form (dbm_source.py: `%%s` of a two-level template counts):
v a value (number, time, count), f a free name (a player, a profile, an addon or folder name: kept as it is),
n a game name (spell, NPC/boss, zone, item: U.Spell/U.Npc/U.Zone/U.Item; no route: the whole line stays English),
t another text of ours glued in, u a duration in English units (the line stays English).
Plurals are written in Ukrainian as {one|few|many} after a number slot: "%d {квест|квести|квестів}".

Stay English (lesson 14, hand-off "Stay English"): texts DBM sends to other players (yells, whispers, auto-replies),
the update reminder and news (lesson 43), words it compares with incoming chat (world buffs), bar ids and debug
output. UADD_DBM never writes DBM's locale tables, so a sent text stays English by itself; STAY_PATHS keeps such
texts out of our data too (no drift work, no Ukrainian that could reach a send path).
"""
import re

import key_text as K
from test_banned_words import BANNED

# ── Where texts show ────────────────────────────────────────────────────────────────────────────

# calls and fields whose string literal is drawn (dbm_source.py all lists every other place with its reason)
SHOWN_CALLS = {"SetText", "AddMsg", "AddLine", "AddDoubleLine", "SetFormattedText", "CreateText", "CreateButton",
               "CreateArea", "CreateCheckButton", "CreateBar", "NewAnnounce", "NewSpecialWarning", "NewTimer",
               "CreateDropdown", "CreateSlider", "CreateEditBox", "CreateLine", "CreateNewPanel", "Show", "Start",
               "AddWarning", "AddSpecialWarning", "CreateCategory", "CreateColorSelect"}
SHOWN_FIELDS = {"text=", "title=", "name=", "desc=", "tooltip=", "header=", "label="}

# locale paths (regex, whole path) that stay English, and why
STAY_PATHS = {
    r"L\.AUTO_YELL_ANNOUNCE_TEXT\..*": "yelled or said to other players (Yell.lua)",
    r"L\.AUTO_YELL_CUSTOM_.*": "yelled to other players (Yell.lua)",
    r"L\.WHISPER_.*": "whispered to other players (CombatDetection.lua)",
    r"L\.AUTO_RESPOND_WHISPER.*": "whispered to other players (DBM-Core.lua)",
    r"L\.STATUS_WHISPER.*": "whispered to other players (DBM-Core.lua)",
    r"L\.YOUR_VERSION_OUTDATED": "whispered to other players (Commands.lua)",
    r"L\.UPDATEREMINDER_.*": "update reminder (news, lesson 43)",
    r"L\.NEWS_UPDATE.*": "news (lesson 43)", r"L\.COPY_URL_DIALOG_NEWS": "news (lesson 43)",
    r"L\.WORLD_BUFFS\..*": "compared with incoming NPC yells (CombatDetection.lua)",
    r"L\.(DEADLY_BOSS_MODS|DBM)": "the addon's name", r"CL\.DEADLY_BOSS_MODS|CL\.DBM": "the addon's name",
    r"L\.(KEYSTONE_NAMES|MN_).*": "retail only (not loaded on Forever)",
    r"L\.CONSUMABLES_.*_IMBUES\..*": "game names compared with the player's weapon buffs (RaidChecks.lua)",
    r"L\.DEBUG_.*": "developer output", r"L\.TRANSCRIPTOR_.*": "developer logging lines",
    r"CL\..*_ICON": "a texture code, no words",
    r"L\.PIZZA_SYNC_INFO": "the player's timer text inside a link payload (UserTimers.lua); %1$s slots",
    r"L\.AUTO_YELL_OPTION_TEXT\..*": "",       # shown (options): kept; listed so the yell rule above is exact
}
STAY = {           # Code.<hash> -> why a literal stays English (read at each place, 2026-12-10)
    "Code.0daf402d": "a bar id (DBT.lua CreateBar; the drawn label is a locale text)", "Code.0daf402e": "a bar id",
    "Code.cadc5170": "an option key (DBM-GUI.lua CreateCheckButton's 4th argument)", "Code.7c8378d0": "an option key",
    "Code.0d1ca1d8": "an option key", "Code.aa2a203e": "an option key", "Code.22ef813e": "an option key",
    "Code.e61a1f69": "a locale key piece (DBM-GUI.lua L[prefix .. it])",
}
# (file, call or field) -> why its literals are left out
LIT_OUT = {
    ("DBM-Core/modules/objects/Sounds.lua", "text="): "names of sound files and voice packs (proper names)",
    ("DBM-GUI/modules/PanelPrototype.lua", "text="): "names of sound files (proper names)",
}
# developer lines (bug reports, debug switches, internal errors): no player reads them as UI
DEV = re.compile(r"report this bug|is being called on|\bDebug\b|^Error: |no timer/announce object|statTypes|"
                 r"Couldn't create|DefaultSkin|colorType arg|SetSortedIcon", re.I)
# locale keys read through a name built at run time (DBM-GUI.lua `L[prefix .. "Description"]`, Profile.lua)
DYNAMIC = (r"G\.GenericTrash.*Description",)

# ── Groups and batches (maps A and B) ───────────────────────────────────────────────────────────

# group -> area; the batch files cut each group into parts of at most MAX_BATCH
AREAS = {1: "A1 warnings, special warnings, timer bars: templates", 2: "A2 common words (CL)",
         3: "A3 chat lines: combat, loading, comms", 4: "A4 slash commands, pull/break/timers, version, minimap",
         5: "A5 info frame, range check, arrow, raid checks, text timers", 6: "A6 popups, notes, test mode, other",
         7: "B1 options: general and alerts", 8: "B2 options: chat, spoken alerts, timers",
         9: "B3 options: filters, frames, tools, sounds", 10: "B4 options window, boss pages, popups",
         11: "B5 boss option templates and categories"}
PATH_GROUPS = ((r"L\.AUTO_(ANNOUNCE|SPEC_WARN|TIMER)_TEXTS\..*|L\.(SEC_FMT|MIN_FMT|MIN|SEC|GENERIC_.*|MOVE_.*)", 1),
               (r"L\.AUTO_.*|L\.OPTION_.*", 11), (r"CL\..*", 2))
FILE_GROUPS = (
    (1, ("DBM-Core/modules/objects/Announce.lua", "DBM-Core/modules/objects/SpecialWarning.lua",
         "DBM-Core/modules/objects/Timer.lua", "DBM-Core/modules/objects/EnrageTimer.lua",
         "DBM-Core/modules/objects/StringUtils.lua", "DBM-StatusBarTimers/")),
    (3, ("DBM-Core/modules/CombatDetection.lua", "DBM-Core/modules/Loading.lua", "DBM-Core/modules/AddonComms.lua",
         "DBM-Core/DBM-Core.lua")),
    (4, ("DBM-Core/modules/Commands.lua", "DBM-Core/modules/UserTimers.lua", "DBM-Core/modules/MinimapButton.lua",
         "DBM-Core/modules/Hyperlinks.lua")),
    (5, ("DBM-Core/DBM-InfoFrame.lua", "DBM-Core/DBM-RangeCheck.lua", "DBM-Core/DBM-Arrow.lua",
         "DBM-Core/modules/gui/", "DBM-Core/DBM-TextTimers.lua")),
    (11, ("DBM-Core/modules/objects/BossModOptions.lua", "DBM-Core/modules/objects/Localization.lua")),
    (7, ("DBM-GUI/modules/options/general/", "DBM-GUI/modules/options/alerts/Alerts.lua",
         "DBM-GUI/modules/options/alerts/Announcements.lua", "DBM-GUI/modules/options/alerts/SpecialAnnouncements.lua")),
    (8, ("DBM-GUI/modules/options/alerts/ChatframeMessages.lua", "DBM-GUI/modules/options/alerts/SpokenAlerts.lua",
         "DBM-GUI/modules/options/timers/")),
    (9, ("DBM-GUI/modules/options/filters/", "DBM-GUI/modules/options/frames/", "DBM-GUI/modules/options/tools.lua",
         "DBM-GUI/modules/options/alerts/EventSounds.lua")),
    (10, ("DBM-GUI/",)),
)
OTHER = 6
MAX_BATCH = 150
BATCHES = []        # [(number, area)], filled by split() in place

# ── Slots ───────────────────────────────────────────────────────────────────────────────────────

PATHS = {}          # Code.<hash> -> its locale path (filled by dbm_source.source)
# slot letters by locale path (regex, whole path), one per slot of the shown form; a path not here takes the
# table rule of TABLE_SORTS, then SORTS by hash
SORTS_BY_PATH = {
    # timer bars (Timer.lua GetLocalizedTimerText: the spell, or a stage/adds count)
    r"L\.AUTO_TIMER_TEXTS\.(stagecount|intermissioncount|addscount)": "v", r"L\.AUTO_TIMER_TEXTS\.stagecountcycle": "vv",
    r"L\.AUTO_TIMER_TEXTS\..*": "nnnn",
    # warnings (Announce.lua setText: the spell first; >target< a player; (count) a number; prewarn: SEC_FMT text)
    r"L\.AUTO_ANNOUNCE_TEXTS\.(you|incoming|ends|fades|fadesoon|soon|bait|addsleft|cast|countdown)": "nv",
    r"L\.AUTO_ANNOUNCE_TEXTS\.(target|endtarget|moveto)": "nf", r"L\.AUTO_ANNOUNCE_TEXTS\.targetsource": "fnf",
    r"L\.AUTO_ANNOUNCE_TEXTS\.targetcount": "nvf", r"L\.AUTO_ANNOUNCE_TEXTS\.spellsource": "fn",
    r"L\.AUTO_ANNOUNCE_TEXTS\.(incomingcount|sooncount)": "nv", r"L\.AUTO_ANNOUNCE_TEXTS\.prewarn": "nt",
    r"L\.AUTO_ANNOUNCE_TEXTS\.(stage|prestage)": "v", r"L\.AUTO_ANNOUNCE_TEXTS\.stack": "nfv",
    # special warnings (SpecialWarning.lua setText): the spell first; interrupt: the caster (an NPC)
    r"L\.AUTO_SPEC_WARN_TEXTS\.(dispel|taunt|close|lookaway|reflect|link|moveawaytarget)": "nf",
    r"L\.AUTO_SPEC_WARN_TEXTS\.interrupt": "nn", r"L\.AUTO_SPEC_WARN_TEXTS\.interruptcount": "nnv",
    r"L\.AUTO_SPEC_WARN_TEXTS\.(youcount|youpos|soakpos|dodgecount|moveawaycount|soakcount|runcount|switchcount)": "nv",
    r"L\.AUTO_SPEC_WARN_TEXTS\.youposcount": "nvv", r"L\.AUTO_SPEC_WARN_TEXTS\.targetcount": "nvf",
    r"L\.AUTO_SPEC_WARN_TEXTS\.stack": "vn", r"L\.AUTO_SPEC_WARN_TEXTS\.dodgeloc": "nt",
    r"L\.AUTO_SPEC_WARN_TEXTS\.addscount": "v", r"L\.AUTO_SPEC_WARN_TEXTS\.addscustom": "t",
    r"L\.AUTO_SPEC_WARN_TEXTS\..*": "nnnn",
    r"L\.GENERIC_WARNING_BERSERK": "vt", r"L\.SEC_FMT|L\.MIN_FMT": "v",
    # chat lines (CombatDetection.lua): a boss (with its difficulty glued on: both or English), a difficulty
    # (a game word), a time built from our TIMER_FORMAT texts (t), a count
    r"L\.TIMER_RESPAWN|L\.(COMBAT|SCENARIO)_STARTED(_IN_PROGRESS)?": "n", r"L\.COMBAT_STATE_RECOVERED": "nt",
    r"L\.SCENARIO_ENDED_AT": "nt", r"L\.COMBAT_ENDED_AT": "ntt", r"L\.SCENARIO_ENDED_AT_LONG": "ntv",
    r"L\.COMBAT_ENDED_AT_LONG": "nttv", r"L\.(SCENARIO_COMPLETE|BOSS_DOWN)": "nt", r"L\.(SCENARIO_COMPLETE|BOSS_DOWN)_I": "nv",
    r"L\.(SCENARIO_COMPLETE|BOSS_DOWN)_NR": "nttv", r"L\.(SCENARIO_COMPLETE|BOSS_DOWN)_L": "ntttv",
    r"L\.VOICE_COUNT_MISSING": "vf", r"L\.LOAD_GUI_ERROR": "t", r"L\.(RAID|DUNGEON)_DIFFICULTY_CHANGED": "t",
    r"L\.LOOT_SPEC_REMINDER": "nn",
    # loading (Loading.lua): a mod package's name, a patch number, the game's error text
    r"L\.(MOD_AVAILABLE|LOAD_MOD_DISABLED|LOAD_MOD_VER_MISMATCH|LOAD_MOD_EXP_MISMATCH|LOAD_MOD_SUCCESS)": "f",
    r"L\.LOAD_MOD_TOC_MISMATCH": "fv", r"L\.LOAD_MOD_ERROR": "ft",
    r"L\.NOTE_SHARE_(SUCCESS|FAIL)|L\.NOTESHAREDHEADER": "fn", r"L\.NOTEHEADER": "n",
    r"L\.GUILD_COMBAT_STARTED": "nf", r"L\.GUILD_COMBAT_ENDED": "fnt", r"L\.GUILD_COMBAT_ENDED_AT": "fntt",
    r"L\.GUILD_BOSS_DOWN": "nft", r"L\.WORLDBOSS_ENGAGED": "nvf", r"L\.WORLDBOSS_DEFEATED": "nf",
    r"L\.WORLDBUFF_STARTED": "ntf",
    r"L\.VERSIONCHECK_ENTRY_NO_DBM|L\.PIZZA_CONFIRM_IGNORE": "f", r"L\.VERSIONCHECK_OUTDATED": "vf",
    # pull / break (UserTimers.lua): the pulled unit (an NPC), seconds, the sender; break: a time with a clock (t)
    r"L\.ANNOUNCE_PULL_TARGET": "nvf", r"L\.ANNOUNCE_PULL_NOW_TARGET": "n", r"L\.ANNOUNCE_PULL": "vf",
    r"L\.BREAK_START": "tf", r"L\.BREAK_MIN|L\.ANNOUNCE_BREAK_OVER": "v",
    r"L\.PROFILE_.*": "ff", r"L\.MPROFILE_.*": "fv",
    r"L\.DBM_INSTALL_REMINDER_EXPLAIN": "nft",
    r"L\.WEAKAURA_KEY": "v", r"L\.RENAME": "f",
    # options window (DBM-GUI): a spell, a boss, a voice pack or chat window or profile name, our tab names
    r"G\.ShowBerserkWarnings|G\.RenameSpellHeader": "n",
    r"G\.(ImportVoiceMissing|SelectChatFrameInfoIdle|SelectChatFrameInfoSelectNow|MissingVoicePack)": "f",
    r"G\.(VoiceOverrideUnavailable|ModProfileDeleteConfirm|BossModLoaded)": "f",
    r"G\.(ImportInstanceProfilePrompt|ModImportFailed|ModImportSuccess|Mod_AutoRelease|Mod_Enabled)": "n",
    r"G\.(ModAllResetConfirm|ModAllStatResetConfirm)": "n",
    r"G\.CurrentSeasonCoreProfileInfo": "ttt", r"G\.ImportProfileWrongTypeCore": "tt", r"G\.(ImportProfileWrongTypeInstance|ImportErrorOn|CurrentSeasonProfileInfo)": "t",
    # boss option templates (B5): $spell:%s is drawn as a spell link (n); a stage number; a unit; a threshold
    r"L\.AUTO_ANNOUNCE_OPTIONS\.(stage|prestage)": "v", r"L\.AUTO_AURASOUND_UNIT": "nf",
    r"L\.AUTO_INFO_FRAME_OPTION_TEXT3": "nv", r"L\.AUTO_RANGE_OPTION_TEXT(_SHORT)?|L\.AUTO_RRANGE_OPTION_TEXT(_SHORT)?": "vn",
    r"L\.AUTO_.*": "nnnn",
}
SORTS = {}          # Code.<hash> -> letters (literals)
# two-level templates: the first slot is the spell (n), a second-level %%s is a target (f) or a count (v)
TABLE_SORTS = {}
NOTES = {}          # key -> where it shows
BOX = set()         # keys in a fixed box
LONG = {}           # key -> its own letter limit
MAXLEN = 34
PLURAL = re.compile(r"\{([^{}|]*)\|([^{}|]*)\|([^{}|]*)\}")
NUMBER_BEFORE = re.compile(r"(?:%\d*(?:\.\d*)?[df]|%s)\s*$")     # a number slot right before a plural mark
MARKS = re.compile(r">(%%?[sd])<")
SPELL = re.compile(r"\$spell:(?:%s|\d+)")
DECIMAL = re.compile(r"(?<!%)%\.\d+f")


def shown(path, en):
    """The text as DBM draws it (dbm_source.py's head): two-level templates after their first format. A decimal slot
    (%.1f, a cast time) of a warning is keyed as %s: the module reads "2.5" as one value slot (UADD_DBM Words.lua Lead)."""
    s = SPELL.sub("%s", en)
    if path.startswith("L.AUTO_"):
        s = DECIMAL.sub("%s", s)
    if "%%" in s and re.search(r"%%[sd]", s) and path.startswith("L.AUTO_"):
        s = MARKS.sub(r"\1", s).replace("%%", "%")
    elif path.startswith("L.AUTO_"):
        s = MARKS.sub(r"\1", s)
    return s


def stay_why(path):
    for rx, why in STAY_PATHS.items():
        if why and re.fullmatch(rx, path):
            return why
    return ""


def group_of(file, path=""):
    for rx, g in PATH_GROUPS:
        if path and re.fullmatch(rx, path):
            return g
    return next((g for g, pre in FILE_GROUPS if file.startswith(pre)), OTHER)


def split(rows):
    """Rows (group in r[2], group order) with numbered batches: each group cut into equal parts of at most
    MAX_BATCH keys. Fills BATCHES in place."""
    out, n, groups = [], 0, {}
    BATCHES.clear()
    for r in rows:
        groups.setdefault(r[2], []).append(r)
    for g in sorted(groups):
        rs = groups[g]
        size = -(-len(rs) // -(-len(rs) // MAX_BATCH))
        for i in range(0, len(rs), size):
            n += 1
            BATCHES.append((n, AREAS.get(g, AREAS[OTHER])))
            out += [[*r[:2], n, *r[3:]] for r in rs[i:i + size]]
    return out


def note(key, file, ctx, path=""):
    where = NOTES.get(key) or (path + " " if path else "") + file + (f" ({ctx})" if ctx and not path else "")
    return where + (f"; box {LONG.get(key, MAXLEN)}" if key in BOX else "")


def keep(key, en, ctx="", kind="lit", file=""):
    """(kept, reason left out). kind "loc": a locale value (ctx its path); "lit": a literal (ctx its call)."""
    if kind == "loc" and stay_why(ctx):
        return False, "stays English: " + stay_why(ctx)
    if key in STAY:
        return False, "stays English: " + STAY[key]
    if kind == "lit" and ctx not in SHOWN_CALLS and ctx not in SHOWN_FIELDS:
        return False, f"not a shown place ({ctx or 'bare'})"
    if not en.strip():
        return False, "empty"
    plain = K.SPECIAL.sub("", en)
    if not K.LATIN_WORD.search(plain):
        return False, "no words"
    if kind == "lit":
        if en.startswith("|cff%") or re.fullmatch(r"[A-Za-z]{1,2}", plain.strip()):
            return False, "format piece"
        if re.fullmatch(r"[a-z_]+", en):
            return False, "machine word"
        if re.fullmatch(r"/\S+|\S*[:=]|\S+\.\S+|Interface\\.*|\w+_\w+", en) and not re.fullmatch(r"[A-Z][a-z]+:", en):
            return False, "command, path or key"
        if (file, ctx) in LIT_OUT:
            return False, LIT_OUT[file, ctx]
    if DEV.search(en):
        return False, "developer output"
    return True, ""


def slot_list(en):
    """Each slot of a shown text, in order: its printf letter."""
    return K.slots(en)


def sorts(key, en):
    """[letter or None] per slot: %d/%f and a |cff%s slot are v; a %s takes its path's or hash's letter."""
    path = PATHS.get(key, "")
    over = next((v for rx, v in SORTS_BY_PATH.items() if path and re.fullmatch(rx, path)), None)
    if over is None:
        over = SORTS.get(key)
    return K.sorts_from({key: over} if over else {}, key, en)


def check(key, en, ua):
    """What makes `ua` unfit as the Ukrainian of `en`."""
    plain, problems = PLURAL.sub("", ua), []
    for m in PLURAL.finditer(ua):
        if not NUMBER_BEFORE.search(ua[:m.start()]):
            problems.append("a plural {a|b|c} only after a number slot (%d)")
    if ("{" in plain or "}" in plain) and "{" not in en:
        problems.append("a stray brace (a plural has three forms: one|few|many)")
    problems += K.base_check(en, plain, sorts(key, en))
    if key in STAY:
        problems.append("not a shown text (STAY)")
    if en.count("|c") != ua.count("|c") or en.count("|r") != ua.count("|r"):
        problems.append("colour codes (|c...|r) differ in number")
    if re.match(r"\|c[0-9a-fA-F]{8}", en) and not ua.startswith(en[:10]):
        problems.append("the colour code at the start moved")
    if en.count("\n") != ua.count("\n"):
        problems.append("line breaks differ in number")
    for ch, why in (("—", "a long dash"), ("–", "a long dash"), ("·", "a middle dot"), ("•", "a bullet"),
                    ("«", "angle quotes"), ("»", "angle quotes")):
        if ch in ua and ch not in en:
            problems.append(f"no {why} (the Cyrillic font and the owner's rule)")
    for rx, (use, why) in BANNED.items():
        if re.search(rx, ua, re.I):
            problems.append(f"banned word: use {use} ({why})")
    limit = LONG.get(key, MAXLEN) if key in BOX else None
    if limit and len(plain.split("\n")[0]) > limit:
        problems.append(f"too long for its box: {len(plain.split(chr(10))[0])} > {limit}")
    return problems
