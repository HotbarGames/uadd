"""What of EllesmereUI runs on WoW Forever, and the meeting-order groups of its files (map B, local/new-addon/
EllesmereUI-map-B.md). The generator tools/eui_source.py asks this file which files to read and which group a file
belongs to. Names no English of the addon: files, counts, hashes.

The suite is many folders next to each other (EllesmereUI, EllesmereUIOptions, ...), each with its own TOC.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import eui_gate as G  # noqa: E402
import luatok  # noqa: E402

PARENT = "EllesmereUI"
# Folders that never show on Forever (their TOC says standard only) or hold no code of ours.
NOT_SHOWN = {"EllesmereUIFriends", "EllesmereUIMythicTimer", "EllesmereUILocales"}
# Files of the parent that stay English whatever their keys (lesson 43: a release-notes popup, video guides, news).
# The SLC popup (10.2) is a once-per-account login announcement of a new module, like the Kick Tracker one: players
# read it before our update reaches them.
NEWS_FILES = {"EllesmereUI_Release10Popup.lua", "EllesmereUI_KickTrackerPopup.lua", "EllesmereUI_VideoGuides.lua",
              "EUI_WhatsNew_Options.lua", "EllesmereUI_SLCPopup.lua"}
# A news file that also holds a popup shown every time (lesson 78): only the Register("<id>", {...}) blocks named here
# are read; every other line of the file stays hidden, as news. The presets popup opens from the Profiles page and the
# Presets tab each time (plain Show, never a once-only fire).
SHOWN_BLOCKS = {"EllesmereUI_VideoGuides.lua": {"presets_website"}}

GROUPS = (["S1", "S2", "S3"] + [f"A{n:02d}" for n in range(1, 19)] + ["P1", "O0", "O1", "O2a", "O2b", "O2c", "O2d",
          "O2e", "O2f", "O3a", "O3b", "O4a", "O4b", "O4c", "O4d", "O4e", "O5a", "O5b", "O5c", "O5d", "O5e", "O5f",
          "O6", "XA", "XW", "XN"])
ORDER = {g: i for i, g in enumerate(GROUPS)}
FIRST_LANDING = [g for g in GROUPS if g[0] in "SA" or g == "P1"]
RUNTIME = {f"EllesmereUI{name}": f"A{n:02d}" for n, name in enumerate(
    ["UnitFrames", "RaidFrames", "ActionBars", "Bags", "Minimap", "DataBars", "QuestTracker", "Chat",
     "ForeverEssentials", "BlizzardSkin", "Nameplates", "ResourceBars", "QoL", "CooldownManager",
     "AuraBuffReminders", "Quickdraw", "DamageMeters", "GroupFinder"], 1)}
RUNTIME.update({"EllesmereUIFriends": "XN", "EllesmereUIMythicTimer": "XN"})
OPT_DIR = {"ActionBars_Options": "O2a", "Nameplates_Options": "O2b", "UnitFrames_Options": "O2c",
           "CooldownManager_Options": "O2d", "ResourceBars_Options": "O2e", "RaidFrames_Options": "O2f",
           "ClickToEdit_Parts": "O6"}
OPT_NAME = [
    (r"^EUI_ActionBars_Options", "O2a"), (r"^EUI_Nameplates_Options", "O2b"),
    (r"^EUI_UnitFrames_Options|^EUI_PlayerAuraBars", "O2c"), (r"^EUI_CooldownManager", "O2d"),
    (r"^EUI_ResourceBars", "O2e"), (r"^EUI_RaidFrames", "O2f"), (r"^EUI_DamageMeters", "O3a"),
    (r"^EUI_AuraBuffReminders", "O3b"), (r"^EUI_QoL|^EUI_UpgradeCalc", "O4a"),
    (r"^EUI_ForeverEssentials", "O4b"), (r"^EllesmereUIDataBars", "O4c"), (r"^EUI_Quickdraw", "O4d"),
    (r"^EUI_PartyMode", "O4e"), (r"^EUI_BlizzardSkin", "O5a"), (r"^EUI_Chat", "O5b"), (r"^EUI_Bags", "O5c"),
    (r"^EUI_QuestTracker", "O5d"), (r"^EUI_GroupFinder", "O5e"), (r"^EUI_Minimap", "O5f"),
    (r"^EUI_Friends|^EUI_MythicTimer|^EUI_SimpleLootCouncil", "XN"), (r"^EUI_WhatsNew", "XW"),
    (r"^EUI_ClickToEdit", "O6"),
    (r"^EllesmereUI_(FramePool|Widgets)|^EUI_Options_|^EllesmereUI_GlowOptions|^EllesmereUI_TalentConditionsPopup", "O0"),
    (r"^EUI__General|^EUI_Profiles|^EUI_Colors|^EUI_Fonts|^EUI_Textures|^EUI_Glows|^EUI_Gamepad|^EUI_NumberFormat"
     r"|^EUI_Style|^EUI_Appearance|^EUI_ResetUninstall", "O1"),
]
PARENT_O0 = re.compile(r"^(EllesmereUI_(Panel|GlobalSearch|Presets|Profiles|ProfileSync|SpecOverrides|Conditions|"
                       r"IconPicker|ClickToEdit|MenuFallbacks|Communities)|EUI_SpecOverrides_.*)\.lua$")
PARENT_S = [(r"EllesmereUI_(SetupWizard|FirstInstall|LayoutSets|StyleCards|StyleChoicePopup)", "S1"),
            (r"EllesmereUI_(Popups|Uninstall)\.lua$", "S2"), (r"EUI_UnlockMode", "S3")]


def group_of(folder, rel):
    """The meeting-order group of one file (rel = its path inside the folder, with /)."""
    base, top = rel.split("/")[-1], rel.split("/")[0]
    if folder == PARENT:
        if base in NEWS_FILES:
            return "XA"
        for pat, g in PARENT_S:
            if re.match(pat, base):
                return g
        return "O0" if PARENT_O0.match(base) else "P1"
    if folder == "EllesmereUIOptions":
        if top in OPT_DIR:
            return OPT_DIR[top]
        return next((g for pat, g in OPT_NAME if re.match(pat, base)), "O0")
    return RUNTIME.get(folder, "P1")


# The names a gate may give Forever by: its own game type and its family's (docs/LESSONS13.md lesson 94: the game
# loads BigWigs' files gated "mainline", not "classic" or "standard" ones).
GAMES = ("camelot", "mainline")


def toc_files(base, folder):
    """(loads on Forever, [.lua paths in TOC order]) of one folder. Per-file standard-only and locale tags are out."""
    d = Path(base) / folder
    toc = next((d / c for c in (folder + ".toc", folder + "_Camelot.toc") if (d / c).is_file()), None)
    if toc is None:
        return False, []
    hdr, files = {}, []
    for line in toc.read_text(encoding="utf-8-sig", errors="replace").split("\n"):
        line = line.strip()
        if line.startswith("##"):
            k, _, v = line[2:].partition(":")
            hdr[k.strip()] = v.strip()
        if not line or line.startswith("#"):
            continue
        tags = {a: [x.strip() for x in b.split(",")] for a, b in re.findall(r"\[(\w+) ([^\]]*)\]", line)}
        path = re.sub(r"\s*\[.*$", "", line).replace("\\", "/")
        if path.startswith("..") or not path.endswith(".lua") or "AllowLoadTextLocale" in tags:
            continue
        if "AllowLoadGameType" in tags and not any(g in tags["AllowLoadGameType"] for g in GAMES):
            continue
        if "ExcludeLoadGameType" in tags and any(g in tags["ExcludeLoadGameType"] for g in GAMES):
            continue
        if re.search(r"(?i)(^|/)libs?/", path):
            continue
        files.append(path)
    allow = hdr.get("AllowLoadGameType")
    return allow is None or any(g in [x.strip() for x in allow.split(",")] for g in GAMES), files


def folders(base):
    """The EllesmereUI* folders of `base` that show on Forever, the parent first."""
    names = sorted(p.name for p in Path(base).glob("EllesmereUI*") if p.is_dir() and p.name not in NOT_SHOWN)
    return sorted(names, key=lambda n: (n != PARENT, n))


def block_lines(text, ids):
    """Set of 1-based line numbers inside each Register("<id>", ...) call of `ids`, its own line to its closing ")"."""
    t, out = list(luatok.tokens(text)), set()
    for i in range(len(t) - 2):
        if t[i][1] == "Register" and t[i + 1][1] == "(" and t[i + 2][0] == luatok.STR and t[i + 2][1] in ids:
            depth, j = 0, i + 1
            while j < len(t):
                if t[j][0] == luatok.SYM and t[j][1] in "({[":
                    depth += 1
                elif t[j][0] == luatok.SYM and t[j][1] in ")}]":
                    depth -= 1
                    if depth == 0:
                        break
                j += 1
            if j < len(t):                       # an unclosed block shows nothing (fails closed: hidden)
                out.update(range(t[i][2], t[j][2] + 1))
    return out


def shown_files(base):
    """[(folder, rel, group, hidden lines)] of every file that really runs on Forever and may show texts."""
    out = []
    for f in folders(base):
        loads, files = toc_files(base, f)
        if not loads:
            continue
        for rel in files:
            path = Path(base) / f / rel
            if not path.is_file():
                continue
            g = group_of(f, rel)
            blocks = SHOWN_BLOCKS.get(rel.split("/")[-1]) if f == PARENT else None
            if (g in ("XN", "XW", "XA") and not blocks) or (f == "EllesmereUIOptions" and re.search(r"MythicTimer|Friends", rel)):
                continue
            text = luatok.read(path)
            lines = text.split("\n")
            al = G.alias_names(text)
            gate, _, _, deps = G.file_gate(lines, al)
            if gate == "skip" or any(x in ("EllesmereUIFriends", "EllesmereUIMythicTimer") for x in deps):
                continue
            hidden = G.hidden_lines(lines, al)
            if blocks:
                keep = block_lines(text, blocks)
                hidden = set(hidden) | {n for n in range(1, len(lines) + 1) if n not in keep}
            out.append((f, rel, g, hidden))
    return out


def catalog(base, code="ruRU"):
    """{English key: Russian} of the catalog file, read from the pin (never into a tracked file)."""
    path = Path(base) / "EllesmereUILocales" / f"{code}.lua"
    if not path.is_file():
        return {}
    t, out, i = list(luatok.tokens(luatok.read(path))), {}, 0
    while i + 5 < len(t):
        if t[i][1] == "L" and t[i + 1][1] == "[" and t[i + 2][0] == luatok.STR and t[i + 3][1] == "]" and t[i + 4][1] == "=":
            j, ru = i + 5, ""
            while j < len(t) and t[j][0] == luatok.STR:
                ru += t[j][1]
                j += 1
                if j + 1 < len(t) and t[j][1] == "." and t[j + 1][1] == ".":
                    j += 2
            out[t[i + 2][1]] = ru
            i = j
        else:
            i += 1
    return out


def calls(toks):
    """{token index: 'L' or 'Lf'} of the string literals passed straight into L(...) / Lf(...) (EllesmereUI.L,
    EUI.L, ns.L too; not x.L or x:L), whose literal is not glued on with .. (a piece, not a whole text)."""
    out = {}
    for i, (kind, _, _) in enumerate(toks):
        if kind != luatok.STR or i < 2 or toks[i - 1][1] != "(" or toks[i - 2][0] != luatok.NAME:
            continue
        name = toks[i - 2][1]
        if name not in ("L", "Lf"):
            continue
        before = toks[i - 3][1] if i >= 3 else ""
        if before == ":" or (before == "." and (i < 4 or toks[i - 4][1] not in ("EllesmereUI", "EUI", "ns"))):
            continue
        if before == "function":
            continue
        if i + 2 < len(toks) and toks[i + 1][1] == "." and toks[i + 2][1] == ".":
            continue
        out[i] = name
    return out
