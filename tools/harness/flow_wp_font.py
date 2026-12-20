"""Step 18 of flow_wp.py: ClassicUA's game font and Waypoint UI's real font code (docs/LESSONS16.md, "Lesson 104
again, Waypoint UI").

In the game (2026-12-20, ClassicUA on) the waypoint's quest title and its "140 yds" stayed English: Waypoint UI keeps
the file its "Game Font" had at its first run (its saved fontPath, Fonts\\FRIZQT__.TTF, listed again by
LibSharedMedia), while ClassicUA re-fonts GameFontNormal, so the module took that file for a font the player picked
and drew nothing. The stand-in's hand model ("nil: the game font") could not show it. Here the game font is the file
the installed ClassicUA's override gives GameFontNormal's base (render_oracle.classicua_override), and Waypoint UI's
font choice is its own pinned code (customFont.lua, enum.lua, Preload.lua's UpdateFonts), run at PLAYER_LOGIN
before UADD's handlers, as in the game. Mutant `gamefile` (flow_wp.lua CUTS) wants this step to fail.

Step 19: the saved font note (fontNote) means "refusing now": tools/health_dead.py reads it as a dead module, so it is
set on a refusal, gone at the next login with the game font, and set and said again on a later refusal (three
sessions, saved variables carried as on a /reload). Mutant `unnote` (never cleared) wants it to fail."""
import os
import re

import client_facts as CF
import make_wp_text
import render_oracle
from flow_wp_steps import QUESTS, put, t
from loader import lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
STEP = "18 ClassicUA's game font"
STEP19 = "19 the font note"
CLIENT_FILE = "Fonts\\FRIZQT__.TTF"     # the client's game font file: its "Game Font" before ClassicUA's override
NOTE = "не має українських літер"       # Fonts.lua Note: the chat line for a font the player picked


def real_code():
    """(customFont.lua, enum.lua, UpdateFonts' text) of the pinned Waypoint UI, and why not when missing."""
    base = make_wp_text.addon_dir()
    try:
        src = [(base / "packages" / "ui-font" / "src" / n).read_text(encoding="utf-8", errors="replace")
               for n in ("customFont.lua", "enum.lua")]
        pre = (base / "Preload.lua").read_text(encoding="utf-8", errors="replace")
    except OSError as e:
        return None, f"Waypoint UI has no {os.path.basename(str(e.filename))}"
    m = re.search(r"^( *)local function UpdateFonts\(\)\n.*?^\1end\n", pre, re.M | re.S)
    if not m:
        return None, "Waypoint UI's Preload.lua has no UpdateFonts"
    return src + [m.group(0)], ""


def cua_file():
    """The file ClassicUA's override gives GameFontNormal (through its base), or None."""
    return render_oracle.classicua_override().get(CF.GAME_FONT_BASE.get("GameFontNormal", ""))


def _start(game_fn, p, code, cua, cut=None, picked=False, saved=None):
    """A game with the real font code. picked: the player's saved choice is a font from its list (no Cyrillic);
    saved: {addon: saved variables' Lua source} from an earlier session's dump_saved (a /reload or a new login)."""
    def before(c, M):
        if saved:
            c.saved_text = saved
        c.lua.execute(read_text(os.path.join(HERE, "flow_wp_font.lua")))
        F = M.realFont
        F.gameFont(lua_str(cua))
        F.medium(lua_str("Friz Quadrata TT"), lua_str(CLIENT_FILE))   # LibSharedMedia's western default
        F.medium(lua_str("Zorp Sans"), M.CUSTOM)                       # a font of no Cyrillic, from its list
        F.save(lua_str("fontPath"), M.CUSTOM if picked else lua_str(CLIENT_FILE))   # the owner's WaypointUI.lua
        F.load(*[lua_str(x) for x in code])
    return game_fn(p, cut=cut, before=before)


def _ours(M, uk):
    return M.cyr(lua_str("footer")) and M.cyr(lua_str("pinpoint")) and t(M, "dist") == "140 ярдів" and \
        t(M, "info") == uk


def steps(check, c, M, cua):
    F = M.realFont
    z = "Zibble's Last Crumb"
    for en, uk in QUESTS.items():
        M.quest(lua_str(en), lua_str(uk))
    M.track(93001, lua_str(z))
    check(f"{STEP}: its real code keeps its saved file; the game font is ClassicUA's",
          txt(F.saved["fontPath"]) == CLIENT_FILE and txt(M.gamePath()).lower() == cua.lower(),
          (txt(F.saved["fontPath"]), txt(M.gamePath())))
    a = (put(M, "dist", "140 yds"), put(M, "info", z))
    notes = [x for x in txt(M.lastChat(30)).split(" | ") if NOTE in x]
    ok = _ours(M, QUESTS[z]) and not notes
    check(f"{STEP}: its own fonts get our Cyrillic file, the distance and the quest's title ours, no font note",
          ok, (a, M.cyr(lua_str("footer")), txt(M.font(lua_str("footer"))[0]), notes[:1]))
    F.again()
    check(f"{STEP}: its fonts set again after ours: still ours", _ours(M, QUESTS[z]), (t(M, "dist"), t(M, "info")))
    F.save(lua_str("fontPath"), M.CUSTOM)
    F.again()
    held = (t(M, "dist"), t(M, "info"), M.cyr(lua_str("footer")))
    check(f"{STEP}: a font the player picks from its list keeps the English (Fonts.lua Note)",
          held == ("140 yds", z, False), held)
    F.save(lua_str("fontPath"), lua_str(CLIENT_FILE))
    F.again()
    check(f"{STEP}: the game's file picked again: ours again", _ours(M, QUESTS[z]), (t(M, "dist"), t(M, "info")))
    M.uadd(lua_str("waypointui off"))
    off = (t(M, "dist"), t(M, "info"), txt(M.font(lua_str("footer"))[0]))
    check(f"{STEP}: off: the English and its own saved file back", off == ("140 yds", z, CLIENT_FILE), off)
    M.uadd(lua_str("waypointui on"))
    check(f"{STEP}: on again: ours", _ours(M, QUESTS[z]), (t(M, "dist"), t(M, "info")))
    errs = c.errors()
    check(f"{STEP}: no Lua errors", not errs, "; ".join(m[:160] for _, m, _ in errs[:3]))


def _note(c):
    """The saved font note (UADD_DB.modules.waypointui.fontNote) as it stands now, or None."""
    db = c.lua.globals().UADD_DB
    m = db and db.modules and db.modules.waypointui
    v = m and m.fontNote
    return txt(v) if v else None


def _chat_notes(M):
    return len([x for x in txt(M.lastChat(30)).split(" | ") if NOTE in x])


def relog(check, game_fn, p, code, cua, cut=None):
    """Step 19: the saved font note means "refusing now" (tools/health_dead.py reads it as a dead module): set on a
    refusal, gone at the next login with the game font, set and said again on a later refusal."""
    c, M = _start(game_fn, p, code, cua, cut=cut, picked=True)
    custom = txt(M.CUSTOM).lower()
    first = (_note(c), _chat_notes(M))
    check(f"{STEP19}: a font the player picked: the note saved, said once in chat", first == (custom, 1), first)
    saved = c.dump_saved()
    c, M = _start(game_fn, p, code, cua, cut=cut, saved=saved)
    put(M, "dist", "140 yds")
    back = (_note(c), _chat_notes(M), t(M, "dist"))
    check(f"{STEP19}: the next login with the game font: ours, the note gone", back == (None, 0, "140 ярдів"), back)
    F = M.realFont
    F.save(lua_str("fontPath"), M.CUSTOM)
    F.again()
    again = (_note(c), _chat_notes(M))
    check(f"{STEP19}: a later pick of that font: the note saved and said again", again == (custom, 1), again)
    gone = c.dump_saved()
    c, M = _start(game_fn, p, code, cua, cut=cut, saved=gone)
    check(f"{STEP19}: the game font again at the login after it: the note gone", _note(c) is None, _note(c))
    errs = c.errors()
    check(f"{STEP19}: no Lua errors", not errs, "; ".join(m[:160] for _, m, _ in errs[:3]))
    return M


def run(check, p, game_fn):
    code, why = real_code()
    cua = cua_file()
    if not code or not cua:
        return check(f"{STEP} (skipped: {why or 'ClassicUA is not installed'})", True, "")
    c, M = _start(game_fn, p, code, cua)
    steps(check, c, M, cua)
    out = []
    c, M = _start(game_fn, p, code, cua, cut="gamefile")
    steps(lambda name, ok, detail="": out.append(ok), c, M, cua)
    check("mutant gamefile (the module without that fix, in memory only): step 18 fails",
          M.wasCut and not all(out), "cut not found" if not M.wasCut else "it passed" if all(out) else "")
    relog(check, game_fn, p, code, cua)
    out = []
    M = relog(lambda name, ok, detail="": out.append(ok), game_fn, p, code, cua, cut="unnote")
    check("mutant unnote (the module without that fix, in memory only): step 19 fails",
          M.wasCut and not all(out), "cut not found" if not M.wasCut else "it passed" if all(out) else "")
