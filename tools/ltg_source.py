"""Reads Last Target's English for UADD_LastTarget, by the addon's own keys (Locales/enUS.lua: `LT.texts.enUS = { key =
"English", ... }`), and our Ukrainian by the same keys (UADD_LastTarget/data/texts.lua). Last Target is ours and MIT.

`python3 tools/ltg_source.py` prints each key with both texts.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import lua_literals as LL  # noqa: E402
import luatok  # noqa: E402

FOLDER, TOC = "LastTarget", "LastTarget.toc"
LOCALE = "Locales/enUS.lua"
OURS = HERE.parent / "UADD_LastTarget" / "data" / "texts.lua"
SLOT = re.compile(r"%s")


def addon_dir(arg=None):
    return LL.addon_dir(arg, FOLDER)


def version(addon):
    return LL.toc_version(addon, TOC)


def table(path, head):
    """{key: text} of the one table that starts with `head` (its tokens); a value that is not one plain string is an
    error, so that no text is ever dropped unseen."""
    toks, out = list(luatok.tokens(luatok.read(Path(path)))), {}
    words = [t[1] for t in toks]
    at = next((i for i in range(len(toks)) if words[i:i + len(head)] == head), None)
    if at is None:
        raise ValueError(f"{Path(path).name}: no table {' '.join(head)}")
    i = at + len(head)
    while words[i] != "}":
        key, eq, value, end = toks[i:i + 4]
        if key[0] != luatok.NAME or eq[1] != "=" or value[0] != luatok.STR or end[1] not in (",", "}"):
            raise ValueError(f"{Path(path).name}: {key[1]}: not `key = \"text\",`")
        if key[1] in out:
            raise ValueError(f"{Path(path).name}: {key[1]} is there twice")
        out[key[1]] = value[1]
        i += 3 if end[1] == "}" else 4
    return out


def english(addon):
    return table(Path(addon) / LOCALE, ["LT", ".", "texts", ".", "enUS", "=", "{"])


def ours(path=OURS):
    return table(path, ["ns", ".", "TEXTS", "=", "{"])


def slots(text):
    return len(SLOT.findall(text))


def problems(en, uk):
    """[(key, what is wrong)]: a key only one side has, a %s count that differs, another mark, an empty text."""
    bad = [(k, "no Ukrainian") for k in en if k not in uk] + [(k, "not a key of the addon") for k in uk if k not in en]
    for k in sorted(set(en) & set(uk)):
        if slots(en[k]) != slots(uk[k]):
            bad.append((k, f"%s: {slots(en[k])} in English, {slots(uk[k])} in ours"))
        if "%" in SLOT.sub("", uk[k]) or "|" in uk[k]:
            bad.append((k, "a % or | that is not %s"))
        if not uk[k].strip():
            bad.append((k, "empty"))
    return bad


if __name__ == "__main__":
    e, u = english(addon_dir(sys.argv[1] if len(sys.argv) > 1 else None)), ours()
    for k in e:
        print(k, repr(e[k]), "->", repr(u.get(k)))
    print(problems(e, u) or "all keys match")
