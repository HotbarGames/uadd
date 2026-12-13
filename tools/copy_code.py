"""Code and paths for the copy guard (tools/copy_scan.py): pieces that are not prose.

Lua code kept in a string ("local found = false", "function() return true end": Details' custom displays) and
file paths ("World of Warcraft/_retail_/Interface") are not prose: anyone writes them. A piece is skipped only
when, without its paths (runs with two or more /) and, if it reads as code, without Lua keywords, fewer than
min_words words are left; a sentence around a path or a code word still counts (owner, 2026-12-08).
In code, names too are not words: a dotted name (unitFrame.healthBar) or a camelCase one (envTable), so
"function (self, unit, unitFrame, envTable)" and "x.y = Plater.CreateFlash (a.b, 2, 'white')" are code (Plater);
so is a /run or /script line and its API names ("/run SetCVar ('nameplateOtherTopInset', '0.065')", Plater).
Standard library only.
"""
import re

PATH_RUN = re.compile(r"[\w.:-]*/[\w.:-]*/[\w.:/-]*")
CODE_MARK = re.compile(r"\bfunction\s*\(|\blocal\s+[A-Za-z_]\w*\s*=|[=~]=|\(\)|\b[A-Za-z_]\w*\.[A-Za-z_]\w*\s*\(|(?:^|\s)/(?:run|script)\s")
LUA_WORD = re.compile(r"\b(?:and|break|do|else|elseif|end|false|for|function|if|in|local|nil|not|or|repeat|"
                      r"return|then|true|until|while)\b")
CODE_NAME = re.compile(r"\b[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)+\b|\b[A-Za-z][a-z]*[A-Z]\w*\b|(?<=/)(?:run|script)\b")


def code_or_path(piece, word, min_words):
    """Is this piece only Lua code or a file path? word: the words regex; min_words: words a text needs."""
    rest = PATH_RUN.sub(" ", piece)
    if CODE_MARK.search(piece):
        rest = LUA_WORD.sub(" ", CODE_NAME.sub(" ", rest))
    return rest != piece and sum(len(w) >= 2 for w in word.findall(rest)) < min_words
