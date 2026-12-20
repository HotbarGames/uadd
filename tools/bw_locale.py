"""BigWigs's locale tables for tools/bw_source.py: the values of its English (or Russian) locale files, read from
tokens as Lua builds them at load (tools/dbm_locale.py's reader), and the locale reads of a code file. Nothing here
names its English (all rights reserved); paths look like `L.key` (locale "BigWigs", Locales/enUS.lua),
`L.table.entry` and `CL.key` (locale "BigWigs: Common", Locales/enUS_common.lua)."""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import luatok  # noqa: E402
from dbm_locale import locale  # noqa: E402

# (English file, Russian file, table name in paths), inside BigWigs/Locales
LOCALES = (("enUS.lua", "ruRU.lua", "L"), ("enUS_common.lua", "ruRU_common.lua", "CL"))
# GetLocale("<name>") -> table name in paths (other locales: boss and encounter names, game names, not ours)
NAMED = {"BigWigs": "L", "BigWigs: Common": "CL"}


def locales(loader, ru=False):
    """{path: value} of both English (or Russian) locale files of the BigWigs folder `loader`."""
    out = {}
    for en_file, ru_file, table in LOCALES:
        out.update(locale(Path(loader) / "Locales" / (ru_file if ru else en_file), table))
    return out


def uses(path, own_l=False):
    """[(table.key, line)] of each locale read in one file: L.key, L["key"], CL.key and GetLocale("BigWigs").key.
    own_l: the file's `L` is its own boss-module locale (BigWigs_Forever), so only CL and GetLocale reads count."""
    t = list(luatok.tokens(luatok.read(path)))
    names = {"CL": "CL"} if own_l else {"L": "L", "CL": "CL"}
    at = lambda j: t[j][:2] if 0 <= j < len(t) else (None, None)  # noqa: E731
    out = []
    for i in range(len(t)):
        kind, val, _ = t[i]
        table, j = None, i + 1
        # `x.L` and `x:L` are a field; `"\n" .. L.key` is a concatenation (luatok gives `..` as two "." tokens): a
        # read of L glued after a piece, missed until 2026-12-20 (its Slash Commands block and GitHub line English)
        concat = at(i - 1) == (luatok.SYM, ".") and at(i - 2) == (luatok.SYM, ".")
        if kind == luatok.NAME and val in names and (concat or at(i - 1) not in ((luatok.SYM, "."), (luatok.SYM, ":"))):
            table = names[val]
        elif (kind == luatok.NAME and val == "GetLocale" and at(i + 1) == (luatok.SYM, "(")
              and at(i + 2)[0] == luatok.STR and at(i + 3) == (luatok.SYM, ")")):
            table, j = NAMED.get(t[i + 2][1]), i + 4
        if not table:
            continue
        if at(j) == (luatok.SYM, ".") and at(j + 1)[0] == luatok.NAME:
            out.append((f"{table}.{t[j + 1][1]}", t[j + 1][2]))
        elif at(j) == (luatok.SYM, "[") and at(j + 1)[0] == luatok.STR and at(j + 2) == (luatok.SYM, "]"):
            out.append((f"{table}.{t[j + 1][1]}", t[j + 1][2]))
    return out
