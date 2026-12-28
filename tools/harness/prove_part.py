"""`--prove 1/2`: one part of a flow's cuts, for a prove too long for one run in the push (tools/test_prove.py PARTS).

Every cut is in exactly one part (tools/test_prove.py checks it), so all the parts together prove what `--prove` does.
Neighbours in the list go to different parts: the slow cuts of one step stand side by side."""
import re


def part(names, args):
    """The names of the part asked for in args ("2/3"); all of them when none is asked. ValueError on a part that is
    not there, so a typo never proves nothing."""
    names = list(names)
    asked = [a for a in args if "/" in a]
    if not asked:
        return names
    m = re.fullmatch(r"([1-9]\d*)/([1-9]\d*)", asked[0])
    if len(asked) > 1 or not m or int(m[1]) > int(m[2]) or int(m[2]) > len(names):
        raise ValueError(f"no such part: {' '.join(asked)} of {len(names)} cuts")
    return names[int(m[1]) - 1::int(m[2])]
