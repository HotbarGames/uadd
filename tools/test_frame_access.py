"""Fails when our Lua indexes a parent or a tooltip's owner it never asked it may read (docs/LESSONS17.md, "Lesson 98
again", 2026-12-28).

The client keeps some frames from addons: type() says "table", yet any index or call on one throws. Such a frame comes
as the answer of GetParent, GetOwner or GetMouseFocus. UADD_TellMeWhen read `f.GetParent` of one after a type test only,
five times, and was off for the session (UADD 1.6.4). So ask first: U.ParentOf(f), U.OwnerOf(tip) (a readable answer or
nil), or U.CanRead(x) before x's first index (UADD/Access.lua).

It reads every .lua file a UADD*/*.toc loads. In one function it follows each name set from GetParent / GetOwner /
GetMouseFocus (called, or through pcall), and each name set from such a name; a use is x.y, x:y, x[y], rawget(x, ..),
pairs(x). A function that asks CanRead(x) for that name anywhere is fine, and so is one written inside pcall( ... ).
It cannot see a frame that comes in as an argument: the game check for those is tools/harness/chaos_blocked.py.

python3 -m unittest tools.test_frame_access; python3 tools/test_frame_access.py (every hit: file:line: what)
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

GIVES = {"GetParent", "GetOwner", "GetMouseFocus"}
READS = {"rawget", "rawset", "pairs", "ipairs", "next"}
STOP = {"if", "while", "return", "then", "do", "local", "end", "else", "elseif", "until", "repeat"}
ALLOW = {                        # (path, name of the function) -> why its throw is caught and not counted
    ("UADD/ButtonFont.lua", "OwnButton"): "U.LabelButton runs it under pcall: a throw is no button",
    ("UADD/SpfDots.lua", "Under"): "its one caller runs it under pcall: a throw is not theirs",
    ("UADD/OwnFontNew.lua", "Waits"): "F is the core's WalkFrames, no frame; it reads the parent under pcall",
}
# A folder ("UADD_X/") whose hits its own session still fixes; its line goes with the last hit.
WAITING = ()


def _sym(toks, j, *values):
    return 0 <= j < len(toks) and toks[j][0] == luatok.SYM and toks[j][1] in values


def _target(toks, k, start):
    """The last name of the assignment whose right side holds toks[k], or None."""
    line = toks[k][2]
    for j in range(k - 1, start, -1):
        if toks[j][2] != line or (toks[j][0] == luatok.NAME and toks[j][1] in STOP):
            return None
        if _sym(toks, j, "=") and not _sym(toks, j - 1, "=", "~", "<", ">") and not _sym(toks, j + 1, "="):
            return toks[j - 1][1] if toks[j - 1][0] == luatok.NAME and not _sym(toks, j - 2, ".") else None
    return None


def _is_var(toks, k):
    """toks[k] is a name of its own, not a field (a.x, a:x)."""
    return toks[k][0] == luatok.NAME and not _sym(toks, k - 1, ":") and (
        not _sym(toks, k - 1, ".") or _sym(toks, k - 2, "."))


def _read(toks, k):
    if _sym(toks, k + 1, ":", "[") or (_sym(toks, k + 1, ".") and not _sym(toks, k + 2, ".")):
        return True
    return _sym(toks, k - 1, "(") and toks[k - 2][1] in READS


def hits_in_text(path, text):
    """[(path, line, what)]: a frame the game gave, read in a function that never asked CanRead about it."""
    toks = list(luatok.tokens(text))
    defs = [(at, d[0], d[2], d[3]) for at, d in function_defs(toks).items()]
    found = []
    for at, name, a, b in defs:
        if (_sym(toks, at - 1, "(") and toks[at - 2][1] == "pcall") or (path, name) in ALLOW:
            continue
        inner = [(c, d) for _, _, c, d in defs if a < c and d <= b]
        body = [k for k in range(a, b) if not any(c <= k < d for c, d in inner)]
        asked = {toks[k + 2][1] for k in body if toks[k][1] == "CanRead" and _sym(toks, k + 1, "(")}
        given = {}
        for k in body:                                    # the names the game's answer goes into, and on
            if toks[k][0] != luatok.NAME or toks[k][1] in asked:
                continue
            if toks[k][1] in GIVES or (toks[k][1] in given and _is_var(toks, k) and not _read(toks, k)
                                       and not _sym(toks, k - 1, "(")):
                x = _target(toks, k, a)
                if x and x not in given:
                    given[x] = toks[k][2]
        for x in given:
            if x in asked:
                continue
            use = next((k for k in body if toks[k][1] == x and toks[k][2] >= given[x] and _is_var(toks, k)
                        and _read(toks, k) and _target(toks, k, a) != x), None)
            if use is None:                                # a climb reads it at the loop's top, before it goes up
                use = next((k for k in body if toks[k][1] == x and _is_var(toks, k) and _read(toks, k)), None)
            if use is not None:
                found.append((path, toks[use][2], f"{x} (line {given[x]}) is read, never asked with U.CanRead"))
    return sorted(set(found))


def scan():
    found = []
    for path in test_no_editbox.files():
        full = os.path.join(REPO, path)
        if os.path.isfile(full):
            with open(full, encoding="utf-8", errors="replace") as f:
                found += hits_in_text(path, f.read())
    return found


OLD_CLIMB = ('local function Under(f)\n'
             '    for _ = 1, 10 do\n'
             '        if type(f) ~= "table" or type(f.GetParent) ~= "function" then break end\n'
             '        local ok, p = pcall(f.GetParent, f)\n'
             '        if not ok then break end\n'
             '        f = p\n'
             '    end\n'
             'end\n')


class FrameAccess(unittest.TestCase):
    def test_asked_before_the_first_index(self):
        found = [h for h in scan() if not h[0].startswith(WAITING)]
        self.assertEqual(found, [], "\n".join(f"{p}:{n}: {w} (lesson 98 again)" for p, n, w in found))

    def test_the_waiting_ones_still_wait(self):
        """A module with no hit left leaves WAITING, so it is watched from then on."""
        paths = {p.split("/")[0] + "/" for p, _, _ in scan()}
        for mod in WAITING:
            self.assertIn(mod, paths, f"{mod} has no hit left: take it out of WAITING")

    def test_catches_the_owners_climb(self):
        """TellMeWhen's climb of UADD 1.6.4, off for the session in the owner's game (Fonts.lua:138)."""
        self.assertEqual([n for _, n, _ in hits_in_text("UADD_X/Fonts.lua", OLD_CLIMB)], [3])

    def test_each_shape(self):
        src = ('local function A(fs) local p = fs:GetParent() return p.Icon end\n'                    # 1
               'local function B(fs) local ok, p = pcall(fs.GetParent, fs) return ok and rawget(p, "x") end\n'   # 2
               'local function C(tip) local o = tip:GetOwner() if o then return o:GetName() end end\n'           # 3
               'local function D(fs) local p = fs:GetParent() return U.CanRead(p) and p.Icon end\n'   # asked
               'local function E(fs) local p = U.ParentOf(fs) return p and p.Icon end\n'              # the helper
               'local function F(fs) return pcall(function() local p = fs:GetParent() return p.x end) end\n'     # pcall
               'local function G(fs) local p = fs:GetParent() return p == UIParent or known[p] end\n'  # by reference
               'local function H(x, fs) local p = fs:GetParent() return x.p end\n')                    # a field p
        self.assertEqual([n for _, n, _ in hits_in_text("UADD_X/Words.lua", src)], [1, 2, 3])


if __name__ == "__main__":
    for p, n, w in scan():
        print(f"{p}:{n}: {w}")
