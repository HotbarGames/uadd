"""Moves a rules file's line ranges to a new version of the addon's Lua (lesson 111: ranges hold for one version only).

  python3 tools/remap_lines.py tools/ls_rules.py OLD.lua NEW.lua            show what moves
  python3 tools/remap_lines.py tools/ls_rules.py OLD.lua NEW.lua --write    write it into the rules file

It reads the rules file's tuples that start with two numbers, "(first, last, ...", and moves both numbers
by a diff of the two Lua files. A range whose first or last line itself changed is listed as CHECK (its nearest kept
line is used): look at those by hand, then set the rules' PIN. OLD is the pin (local/addons-pinned/), NEW the installed
addon, so run it before pin_addons.py. Only line numbers are printed, never the addon's text.
"""
import difflib
import re
import sys
from pathlib import Path

RANGE = re.compile(r"((?:^|\),)[ \t]*(?:[A-Z]+ = \[)?\()(\d+), (\d+)(, )", re.M)   # every tuple of a line, not only its first
OPEN_END = 90000        # a last line above this means "to the end of the file"


def mapping(old, new):
    """{old line: new line} for the lines both versions have, 1-based."""
    out = {}
    for a, b, size in difflib.SequenceMatcher(None, old, new, autojunk=False).get_matching_blocks():
        out.update({a + i + 1: b + i + 1 for i in range(size)})
    return out


def move(line, lines, step):
    """The new number of an old line and whether it was kept; a changed line takes its nearest kept neighbour."""
    if line in lines:
        return lines[line], True
    for off in range(1, 400):
        near = lines.get(line + step * off)
        if near is not None:
            return max(1, near - step * off), False
    return line, False


def remap(text, lines):
    """The rules text with moved ranges, and the ranges to look at by hand."""
    check, moved = [], 0

    def one(m):
        nonlocal moved
        first, last = int(m[2]), int(m[3])
        a, kept_a = move(first, lines, 1)
        b, kept_b = (last, True) if last > OPEN_END else move(last, lines, -1)
        if first == last:
            b, kept_b = a, kept_a
        if not (kept_a and kept_b) or b < a:
            check.append((first, last, a, b))
        moved += (a, b) != (first, last)
        return f"{m[1]}{a}, {b}{m[4]}"

    return RANGE.sub(one, text), check, moved


def main(argv):
    names = [a for a in argv if not a.startswith("--")]
    if len(names) != 3:
        print(__doc__)
        return 2
    rules, old, new = map(Path, names)
    read = lambda p: p.read_text(encoding="utf-8", errors="replace").splitlines()
    text = rules.read_text(encoding="utf-8")
    out, check, moved = remap(text, mapping(read(old), read(new)))
    print(f"{rules.name}: {len(RANGE.findall(text))} ranges, {moved} moved, {len(check)} to look at")
    for first, last, a, b in check:
        print(f"  CHECK {first}-{last} -> {a}-{b}")
    if "--write" in argv:
        rules.write_text(out, encoding="utf-8")
        print("written; now set PIN")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
