"""Reads OneForAll's texts for UADD_OneForAll: its L keys, its author prose in data, and the literals its code
shows without L. A thin config over tools/lua_literals.py.

OneForAll is GPL-3.0-or-later, so its English may be named here. Pools (OneForAll-design.md):
  L        every key of Locales/deDE.lua (the same set as frFR's), grouped by the file's section comments
  pets     Data/HunterPets.lua desc, effect, why, note: drawn through FLT.LNum, so each number is a %s (sort v)
  boss     Data/Dungeons/*.lua boss descriptions
  summary  Data/DungeonKeys.lua and Data/RaidAttunements.lua summaries
  enchant  Data/Enchants.lua src (where an enchant comes from)
  code     literals its code shows through a text call (SetText, AddLine, labels, ...) and not through L
  book     Data.lua note= (where a Library Book lies: its map pin's tooltip); a note with a game name stays English
Left out on purpose: quest notes (v1), game names in data (they come from UALL Forever and
ClassicUA), GuildGames.lua and ProfessionGuild.lua literals (their wire and parsing; only L there), Locales/.
Its news (lesson 43, tools/news_texts.py) stays English: every text of UI/WhatsNew.lua (the "Noteworthy changes"
window and its screenshot window) that no other file of it uses, and the keys of an old "Noteworthy changes ..."
section of its locale that no file uses any more. "Noteworthy changes" itself (the Settings button that opens the
window) and "Version" (also its main window) stay ours.
Derived rows (built from another row's Ukrainian, never reviewed): UPPER (a tile label it shows in capitals) and
COLON (SkillUpUI cuts a colon and adds a full stop).
`python3 tools/ofa_source.py all` prints every code literal and why it is left out; with no argument the rows.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import hashtext as H  # noqa: E402
import key_text as K  # noqa: E402
import lua_literals as LL  # noqa: E402
import news_texts as N  # noqa: E402
import ofa_rules as R  # noqa: E402

FOLDER, TOC = "OneForAll", "OneForAll.toc"
KEY_LINE = re.compile(r'^\s*\["((?:[^"\\]|\\.)*)"\]\s*=')
SECTION = re.compile(r"^\s*--\s*(\S.*?)\s*$")
TEXT_CTX = {"SetText", "AddLine", "AddDoubleLine", "Msg", "check", "check2", "hint", "headerCol", "button",
            "choice", "label=", "group", "row", "text=", "title=", "tip=", "desc="}
CODE_SKIP = {"GuildGames.lua", "ProfessionGuild.lua", "VersionCheck.lua", "QuestShare.lua"}   # wire, parsing
PROSE = [("pets", "Data/HunterPets.lua", {"desc=", "effect=", "why=", "note="}, True),
         ("boss", "Data/Dungeons/*.lua", {"description="}, False),
         ("summary", "Data/DungeonKeys.lua", {"summary="}, False),
         ("summary", "Data/RaidAttunements.lua", {"summary="}, False),
         ("enchant", "Data/Enchants.lua", {"src="}, False)]
BOOKS = "Data.lua"                               # FLT's Library Books: each book's note= (MapLandmarks.lua)
GAME_NAMES = re.compile(r"^[^—]+ — [^—]+$")      # "<NPC> — <zone>" labels: game names (UALL Forever, ClassicUA)
TILE = re.compile(r'\btile\(\s*\d+\s*,\s*L\["((?:[^"\\]|\\.)*)"\]')
COLON_KEYS = ["Trade supplies vendors sell these (in every big city):"]
DERIVED = {}       # derived English -> (base key, "upper" | "colon"); filled by source()


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def lua_unesc(s):
    return re.sub(r'\\(["\\nt])', lambda m: {"n": "\n", "t": "\t"}.get(m.group(1), m.group(1)), s)


def locale_keys(path):
    """[(english, section, line)] of one locale file, in file order."""
    out, section = [], "general"
    for i, line in enumerate(Path(path).read_text(encoding="utf-8", errors="replace").split("\n"), 1):
        m = KEY_LINE.match(line)
        if m:
            out.append((lua_unesc(m.group(1)), section, i))
            continue
        m = SECTION.match(line)
        if m and not line.strip().startswith("---"):
            section = m.group(1)[:60]
    return out


def lnum_key(text):
    """The key FLT.LNum looks up for `text`: % doubled, each number a %s (a trailing full stop kept outside)."""
    def one(m):
        s = m.group(0)
        return "%s." if s.endswith(".") else "%s"
    return re.sub(r"\d[\d.]*", one, text.replace("%", "%%"))


TEACHES = "; teaches "
TEACH_PART = re.compile(r"[A-Z][A-Za-z' ]*? \d+")


def teach_key(text):
    """(key text, sorts) of a data sentence that ends "; teaches <ability> <rank>[ and <ability> <rank>]." as
    UADD_OneForAll/Rares.lua (Teach) builds it from the shown line: the head as it is, each ability and its rank a
    slot (n, v). None for any other sentence (no teaches, a number or % or | in the head, more than 3 abilities)."""
    if text.count(TEACHES) != 1 or not text.endswith("."):
        return None
    head, tail = text[:-1].split(TEACHES)
    parts = tail.split(" and ")
    if not head or re.search(r"[\d%|]", head) or len(parts) > 3 or not all(TEACH_PART.fullmatch(p) for p in parts):
        return None
    return head + TEACHES + " and ".join(["%s %s"] * len(parts)) + ".", "nv" * len(parts)


NEWS_SECTION = re.compile(r"(?i)^noteworthy changes\b")


def lua_quoted(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t") + '"'


def news_texts(addon, keys=()):
    """The English that only its news shows: each literal of a news file (WhatsNew.lua) that no other code or data
    file has, and each of `keys` (an old news section's keys) that no file has."""
    news, rest = set(), []
    for p in sorted(addon.rglob("*.lua")):
        rel = p.relative_to(addon).as_posix()
        if rel.startswith("Locales/"):
            continue
        if N.is_news(rel):
            news.update(en for en, _, _, _ in LL.literals(p))
        else:
            rest.append(p.read_text(encoding="utf-8", errors="replace"))
    rest = "\n".join(rest)
    return {en for en in news | set(keys) if lua_quoted(en) not in rest}


def code_files(addon):
    for p in sorted(list(addon.glob("*.lua")) + list(addon.glob("UI/*.lua"))):
        if p.name not in CODE_SKIP:
            yield p


def source(addon):
    """(rows, why). rows: [key, English, batch, [(file, line)], note] in batch order; why: {reason: count}."""
    addon = Path(addon)
    if not (addon / TOC).is_file():
        return [], {}
    found, why, groups = {}, {}, []
    R.NUMBERED.clear()
    R.TEACH.clear()
    DERIVED.clear()

    def add(en, place, note, pool):
        kept, reason = R.keep(en, pool)
        if not kept:
            why[reason] = why.get(reason, 0) + 1
            return None
        key = "Code." + H.djb2(en)
        if key in found:
            found[key][3].append(place)
            return None
        found[key] = [key, en, 0, [place], note]
        return found[key]

    de = addon / "Locales" / "deDE.lua"
    sections = {}
    keys = locale_keys(de) if de.is_file() else []
    news = news_texts(addon, [en for en, section, _ in keys if NEWS_SECTION.match(section)])
    for en, section, line in keys:
        if en in news:
            why["news (What's New)"] = why.get("news (What's New)", 0) + 1
            continue
        if "LNum" in section and K.SLOT.search(en.replace("%%", "")):
            R.NUMBERED.add(en)                   # a data sentence drawn through FLT.LNum: each %s is a number
        r = add(en, ("Locales/deDE.lua", line), "L: " + section, "L")
        if r:
            sections.setdefault(section, []).append(r)
    for section, rows in sections.items():
        groups.append((section, "L", rows))

    for pool, pattern, fields, numbered in PROSE:
        rows = []
        for p in sorted(addon.glob(pattern)):
            for en, line, _, ctx in LL.literals(p):
                if ctx not in fields:
                    continue
                text = lnum_key(en) if numbered else en
                rel = p.relative_to(addon).as_posix()
                if numbered and K.SLOT.search(text.replace("%%", "")):
                    R.NUMBERED.add(text)         # also when the sentence is an L key already
                r = add(text, (rel, line), R.POOL_NOTE[pool], pool)
                if r:
                    rows.append(r)
                tk = numbered and teach_key(en)
                if tk:
                    R.TEACH[tk[0]] = tk[1]
                    r = add(tk[0], (rel, line), R.POOL_NOTE["teach"], pool)
                    if r:
                        rows.append(r)
        groups.append((pool, pool, rows))

    rows = []
    for p in code_files(addon):
        rel = p.relative_to(addon).as_posix()
        for en, line, left, ctx in LL.literals(p):
            if left:
                why[left.split(" ")[0]] = why.get(left.split(" ")[0], 0) + 1
                continue
            if ctx not in TEXT_CTX:
                why["not a text call"] = why.get("not a text call", 0) + 1
                continue
            if GAME_NAMES.match(en):
                why["game names"] = why.get("game names", 0) + 1
                continue
            if not re.match(r"[A-Za-z0-9|%(]", en):
                why["a glued piece"] = why.get("a glued piece", 0) + 1
                continue
            r = add(en, (rel, line), R.POOL_NOTE["code"] + f" ({ctx})", "code")
            if r:
                rows.append(r)
    for en in ("Close", "AM", "PM"):          # game globals CLOSE, TIMEMANAGER_AM/PM shown on its frames
        r = add(en, ("(game global)", 0), "a game global it shows on its own frames (never written)", "L")
        if r:
            rows.append(r)
    groups.append(("code literals", "code", rows))

    rows = []                                  # the Library Books' notes (last, so older batches keep their numbers)
    for p in sorted(addon.glob(BOOKS)):
        for en, line, _, ctx in LL.literals(p):
            r = ctx == "note=" and add(en, (p.relative_to(addon).as_posix(), line), R.POOL_NOTE["book"], "book")
            if r:
                rows.append(r)
    groups.append(("book", "book", rows))

    sk = addon / "UI" / "SkillUpUI.lua"
    if sk.is_file():
        for en in TILE.findall(sk.read_text(encoding="utf-8", errors="replace")):
            en = lua_unesc(en)
            DERIVED[UI_upper(en)] = ("Code." + H.djb2(en), "upper")
    for en in COLON_KEYS:
        DERIVED[en[:-1] + "."] = ("Code." + H.djb2(en), "colon")
    kept = [(area, pool, N.drop(rows)) for area, pool, rows in groups]     # code literals of WhatsNew.lua only
    gone = sum(len(g[2]) for g in groups) - sum(len(g[2]) for g in kept)
    if gone:
        why["news (What's New)"] = why.get("news (What's New)", 0) + gone
    return R.split(kept), why


def UI_upper(s):
    """OneForAll's UI.Upper (Widgets.lua): ASCII upper case and Latin-1 accents."""
    return "".join(c.upper() if ord(c) < 128 or "à" <= c <= "þ" else c for c in s)


if __name__ == "__main__":
    a = addon_dir(sys.argv[2] if len(sys.argv) > 2 else None)
    if len(sys.argv) > 1 and sys.argv[1] == "all":
        for p in code_files(a):
            for en, line, left, ctx in LL.literals(p):
                print(f"{p.name}:{line}\t{ctx or '-'}\t{left or 'kept?'}\t{en[:80]!r}")
    else:
        rows, why = source(a)
        for key, en, b, places, note in rows:
            print(f"{b:02d}\t{key}\t{places[0][0]}:{places[0][1]}\t{note}\t{en[:80]!r}")
        print(why)
