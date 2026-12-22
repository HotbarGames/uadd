"""scan_addon.py kind "picker": an addon's own language picker (lesson 101: «Українська» goes in it).

A picker shows as a list of several languages in a few lines (a table of locale codes, "deDE" or "de", as values
or as keys) and a saved language (`db.language = ...`, `settings.lang = ...`) or a GetLocale of its own. A test of
the game's locale (`GetLocale() == "deDE"`) is not a list. Prints codes and field names only, never the addon's words.
"""
import re

WINDOW = 8          # lines a list may span
LEAST = 4           # languages in one window
TWO = "de|en|es|fr|it|ko|kr|pt|br|ru|zh|cn|tw|pl|el|uk|ja|nl|sv|tr|cs|hu"
FOUR = r"(?:deDE|enUS|enGB|esES|esMX|frFR|itIT|koKR|ptBR|ptPT|ruRU|zhCN|zhTW|plPL|ukUA)"
# A code as a value (not a test, not a key of a word table: `["deDE"] = "Wort"` is a translation, not a list) ...
QUOTED = re.compile(r"(==|~=)?\s*[\"'](%s|(?i:%s))[\"'](?!\s*\]\s*=)" % (FOUR, TWO))
# ... or a code keying a table of its own (`de = { code = ... }`).
KEYED = re.compile(r"(?:^|[{,;])\s*(?:\[\s*[\"'])?(%s|%s)(?:[\"']\s*\])?\s*=\s*\{" % (FOUR, TWO))
SAVED = re.compile(r"\b([\w.]+)\.(lang|language|locale|uiLocale|uiLanguage)\s*=(?!=)\s*([\w.\[\]]+)")
OWN_LOCALE = re.compile(r"\bGetLocale\s*=(?!=)|function\s+(?:[\w.:]+[.:])?GetLocale\s*\(")


def _codes(line):
    """The languages one line names as list entries (2 letters, lower case)."""
    out = {m.group(2)[:2].lower() for m in QUOTED.finditer(line) if not m.group(1)}
    return out | {m.group(1)[:2].lower() for m in KEYED.finditer(line)}


def find_pickers(rel, text, ctx):
    """Adds ("picker", rel, line, tag) findings for one Lua file's text."""
    lines = text.splitlines()
    none = frozenset()                     # one for all lines without a code: a set each is 216 bytes a line
    per = [_codes(x) or none for x in lines]
    lists, i = [], 0                       # [(first line, languages)]
    while i < len(lines):
        seen = set().union(*per[i:i + WINDOW]) if per[i] else set()
        if len(seen) >= LEAST:
            end = i
            while (end + 1 < len(lines) and per[end + 1]) or (end + 2 < len(lines) and per[end + 2]):
                end += 1
            lists.append((i + 1, set().union(*per[i:end + 1])))
            i = end + 1
            continue
        i += 1
    if lists:                              # one line per file: the longest list, and how many there are
        n, seen = max(lists, key=lambda x: len(x[1]))
        more = " (+%d more lists)" % (len(lists) - 1) if len(lists) > 1 else ""
        ctx.add("picker", rel, n, "locale list: %d languages%s%s (a language picker? lesson 101)"
                % (len(seen), " with uk" if "uk" in seen else "", more))
    for n, line in enumerate(lines, 1):
        m = SAVED.search(line)
        if m and not m.group(3).startswith(("nil", "false", "true")):
            ctx.add("picker", rel, n, "language saved: %s.%s" % (m.group(1).split(".")[-1], m.group(2)))
        if OWN_LOCALE.search(line):
            ctx.add("picker", rel, n, "GetLocale of its own")
