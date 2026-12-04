"""Fails when our Lua tests a text for a secret value only after it already used it (docs/LESSONS3.md lesson 35).

The client hands some texts over as "secret" values (a frame's GetText in combat, chat in an instance). Any compare
(==, ~=, <, >), length (#), join (..), method (:), index ([x], t[x]) or string call (find(x), sub(x), ...) on one
throws. So the test comes first: U.Plain(x), or issecretvalue(x), before any such use of x. EllesmereUI's walker
(UADD_EllesmereUI/Screen.lua, 1.4.1) read `t == "" or (issecretvalue and issecretvalue(t))`: the compare threw in
the owner's game (2026-12-04) and the module went off for the session.

It reads every .lua file a UADD*/*.toc loads. At each `issecretvalue(x)` and `U.Plain(x)` (any `.Plain(x)`), it looks
back through the same function, up to the last assignment of x, for such a use of x. A use inside a nested function
is not counted, nor a nil test (x == nil, x ~= nil: as `not x`), nor a module's own Plain (B.Plain). Each hit:
file:line of the use, and the line of the late test.

python3 -m unittest tools.test_secret_order; python3 tools/test_secret_order.py (every hit: file:line: what)
"""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import luatok  # noqa: E402
from hook_scan import function_defs  # noqa: E402
import test_no_editbox  # noqa: E402

STRING_FNS = {"sub", "find", "match", "gmatch", "gsub", "byte", "len", "lower", "upper", "format", "rep",
              "tonumber", "strsub", "strfind", "strmatch", "strlen", "strlower", "strupper"}
CORE = {"U", "UADD"}             # U.Plain / UADD.Plain; a module's own Plain (B.Plain, Engine's lookup) is no test
ALLOW = {}                       # (path, line of the use) -> why it cannot throw; none today


def _nil_test(toks, k):
    """x == nil, x ~= nil, nil == x: a nil test, as `not x` (values of two types compare without a look inside)."""
    return (_sym(toks, k + 2, "=") and toks[k + 3][1] == "nil") or (_sym(toks, k - 1, "=") and toks[k - 3][1] == "nil")


def _sym(toks, j, *values):
    return 0 <= j < len(toks) and toks[j][0] == luatok.SYM and toks[j][1] in values


def _use_at(toks, k):
    """toks[k] (x) is used here in a way a secret value throws on."""
    if _nil_test(toks, k):
        return False
    if _sym(toks, k + 1, ":", "[", "<", ">") or (_sym(toks, k + 1, "=", "~") and _sym(toks, k + 2, "=")):
        return True
    if _sym(toks, k + 1, ".") and _sym(toks, k + 2, "."):
        return True                                        # x .. y
    if _sym(toks, k - 1, "#", "[", "<", ">"):
        return True
    if _sym(toks, k - 1, "=") and _sym(toks, k - 2, "=", "~", "<", ">"):
        return True                                        # y == x, y ~= x, y <= x
    if _sym(toks, k - 1, ".") and _sym(toks, k - 2, "."):
        return True                                        # y .. x
    return _sym(toks, k - 1, "(") and toks[k - 2][0] == luatok.NAME and toks[k - 2][1] in STRING_FNS


def _assigned_at(toks, k):
    """toks[k] (x) is set here: x = ..., local a, x = ..., for x in / for x = ..."""
    if toks[k - 1][1] == "for":
        return True
    j = k + 1
    while j < len(toks) and (_sym(toks, j, ",") or toks[j][0] == luatok.NAME) and j < k + 10:
        if toks[j][1] in ("in", "and", "or", "not"):
            return toks[j][1] == "in"
        j += 1
    return _sym(toks, j, "=") and not _sym(toks, j + 1, "=")


def _tests(toks):
    """[(index of x, x)] for each issecretvalue(x) and .Plain(x)."""
    out = []
    for i, (kind, value, _) in enumerate(toks):
        if kind != luatok.NAME or not _sym(toks, i + 1, "(") or toks[i + 2][0] != luatok.NAME:
            continue
        if not (_sym(toks, i + 3, ")") or _sym(toks, i + 3, ",")):
            continue
        if value == "issecretvalue" or (value == "Plain" and _sym(toks, i - 1, ".") and toks[i - 2][1] in CORE):
            out.append((i + 2, toks[i + 2][1]))
    return out


def hits_in_text(path, text):
    """[(path, line, what)]: a use of x before its secret test, in the same function."""
    toks = list(luatok.tokens(text))
    defs = sorted((d[2], d[3]) for d in function_defs(toks).values())
    found = []
    for at, x in _tests(toks):
        inner = [(a, b) for a, b in defs if a <= at < b]
        start = max(inner)[0] if inner else 0
        nested = [(a, b) for a, b in defs if start < a and b <= at]
        for k in range(at - 1, start - 1, -1):
            if toks[k][0] != luatok.NAME or toks[k][1] != x:
                continue
            if _sym(toks, k - 1, ":") or (_sym(toks, k - 1, ".") and not _sym(toks, k - 2, ".")):
                continue                                   # a field (a.x, a:x), not x; `.. x` is x
            if any(a <= k < b for a, b in nested):
                continue
            if _assigned_at(toks, k):
                break
            if _use_at(toks, k) and (path, toks[k][2]) not in ALLOW:
                found.append((path, toks[k][2], f"{x} used before its secret test on line {toks[at][2]}"))
    return sorted(set(found))


def scan():
    found = []
    for path in test_no_editbox.files():
        full = os.path.join(REPO, path)
        if os.path.isfile(full):
            with open(full, encoding="utf-8", errors="replace") as f:
                found += hits_in_text(path, f.read())
    return found


OLD_SCREEN = ('local function Text(fs, mode, E)\n'
              '    local ok, t = pcall(fs.GetText, fs)\n'
              '    if not ok or type(t) ~= "string" or t == "" or (issecretvalue and issecretvalue(t)) then return end\n'
              'end\n')


class SecretOrder(unittest.TestCase):
    def test_no_use_before_the_secret_test(self):
        found = scan()
        self.assertEqual(found, [], "\n".join(f"{p}:{n}: {w} (lesson 35)" for p, n, w in found))

    def test_reads_the_modules_and_the_core(self):
        fs = set(test_no_editbox.files())
        self.assertLessEqual({"UADD/Core.lua", "UADD_EllesmereUI/Screen.lua", "UADD_EllesmereUI/Engine.lua"}, fs)

    def test_catches_the_owners_line(self):
        """The 1.4.1 walker line that threw in the game (Screen.lua:62)."""
        self.assertEqual([n for _, n, _ in hits_in_text("UADD_X/Screen.lua", OLD_SCREEN)], [3])

    def test_catches_each_shape(self):
        src = ('local function A(s)\n'
               '    if type(s) ~= "string" or s == "" then return end\n'                          # 2: ==
               '    if issecretvalue and issecretvalue(s) then return end\n'
               'end\n'
               'local function B(s)\n'
               '    if #s > 400 or s:find("x") then return end\n'                                 # 6: # and :
               '    if issecretvalue(s) then return end\n'
               'end\n'
               'function C(s) local k = memo[s] if U.Plain(s) then return k end end\n'           # 9: t[s]
               'function D(s) local a = "x" .. s return U.Plain(s) end\n'                        # 10: ..
               'function E(s) if find(s, "%a") and not issecretvalue(s) then end end\n'          # 11: find(s)
               'function F(s) if s ~= "" and not (issecretvalue and issecretvalue(s)) then end end\n'  # 12: ~=
               'function G(s) local t = U.Plain(s) if not t or t == "" then return end end\n'    # fine
               'function H(s) if type(s) ~= "string" or issecretvalue(s) then return end return s == "" end\n'
               'function I(s) s = f() if U.Plain(s) then end end\n'                              # set first
               'function J(s) local g = function() return s == "" end if issecretvalue(s) then end end\n'
               'function K(s) local n = #s s = g() if issecretvalue(s) then end end\n'           # set between
               'function L(s) if not s then return end local z = x.s == 1 if U.Plain(s) then end end\n'
               'function M(s) if s ~= nil and nil == s and #s > 3 and B.Plain(s) then end end\n'  # own Plain
               'function N(s) if s == nil or s == "" or UADD.Plain(s) then end end\n')           # 20: ==
        self.assertEqual([n for _, n, _ in hits_in_text("UADD_X/Words.lua", src)], [2, 6, 9, 10, 11, 12, 20])


if __name__ == "__main__":
    for p, n, w in scan():
        print(f"{p}:{n}: {w}")
