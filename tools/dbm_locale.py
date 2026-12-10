"""Deadly Boss Mods's locale tables for tools/dbm_source.py: the values of its English (or Russian) locale files, read
from tokens as Lua builds them at load, and the locale reads of a code file. Nothing here names its English (all rights
reserved); paths look like `L.KEY`, `L.TABLE.entry`, `G.KEY` (DBM-GUI), `CL.KEY` (commonlocal)."""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import luatok  # noqa: E402

# locale files: (addon, English file, Russian file, table name in paths)
LOCALES = (("DBM-Core", "localization.en.lua", "localization.ru.lua", "L"),
           ("DBM-Core", "commonlocal.en.lua", "commonlocal.ru.lua", "CL"),
           ("DBM-GUI", "localization.en.lua", "localization.ru.lua", "G"))
GLOBALS = {"DBM_CORE_L": "L", "DBM_COMMON_L": "CL", "DBM_GUI_L": "G"}
OPEN, CLOSE = {"if", "function", "do", "repeat"}, {"end", "until"}


class _Expr:
    """Reads Lua values from tokens: strings joined with .., references to known paths, table constructors."""

    def __init__(self, t, table, values, locals_):
        self.t, self.table, self.values, self.locals = t, table, values, locals_

    def at(self, i):
        return self.t[i][:2] if 0 <= i < len(self.t) else (None, None)

    def ref(self, i):
        """(path or None, next index) of NAME(.NAME|[STR])* at i."""
        parts, j = [self.t[i][1]], i + 1
        while True:
            if self.at(j) == (luatok.SYM, ".") and self.at(j + 1)[0] == luatok.NAME:
                parts.append(self.t[j + 1][1])
                j += 2
            elif self.at(j) == (luatok.SYM, "[") and self.at(j + 1)[0] == luatok.STR and self.at(j + 2) == (luatok.SYM, "]"):
                parts.append(self.t[j + 1][1])
                j += 3
            else:
                return parts, j

    def resolve(self, parts):
        if len(parts) == 1 and parts[0] in self.locals:
            return self.locals[parts[0]]
        root = {"L": self.table, "CL": self.table}.get(parts[0]) if self.table else None
        root = GLOBALS.get(parts[0], root)
        if root is None:
            return None
        return self.values.get(".".join([root] + parts[1:]))

    def concat(self, i):
        """(string or None if built at run time, next index)."""
        out, ok = [], True
        while True:
            kind, val = self.at(i)
            if kind == luatok.STR:
                out.append(val)
                i += 1
            elif kind == luatok.NAME and val not in ("nil", "true", "false", "function"):
                parts, i = self.ref(i)
                v = self.resolve(parts)
                if self.at(i) in ((luatok.SYM, "("), (luatok.SYM, ":")) or not isinstance(v, str):
                    ok = False
                    i = self.skip_call(i)
                else:
                    out.append(v)
            else:
                ok = False
                i = self.skip_call(i) if kind == luatok.SYM and val == "(" else i + 1
            if self.at(i) == (luatok.SYM, ":"):          # ("..."):format(...)
                ok = False
                i = self.skip_call(i + 2)
            if self.at(i) == (luatok.SYM, ".") and self.at(i + 1) == (luatok.SYM, "."):
                i += 2
                continue
            return ("".join(out) if ok else None), i

    def skip_call(self, i):
        """Index after a call's or a parenthesis's arguments at i (or i when there are none)."""
        if self.at(i) != (luatok.SYM, "("):
            return i
        depth = 0
        while i < len(self.t):
            v = self.t[i][1] if self.t[i][0] == luatok.SYM else None
            depth += (v == "(") - (v == ")")
            i += 1
            if depth == 0:
                return i
        return i

    def table_ctor(self, i, path, out):
        """Fill out[path.KEY] for a constructor at i ("{"); returns the index after "}"."""
        i, n = i + 1, 0
        while i < len(self.t) and self.at(i) != (luatok.SYM, "}"):
            if self.at(i)[0] == luatok.NAME and self.at(i + 1) == (luatok.SYM, "=") and self.at(i + 2) != (luatok.SYM, "="):
                key, i = self.t[i][1], i + 2
            elif self.at(i) == (luatok.SYM, "[") and self.at(i + 1)[0] == luatok.STR and self.at(i + 3) == (luatok.SYM, "="):
                key, i = self.t[i + 1][1], i + 4
            else:
                n += 1
                key = str(n)
            if self.at(i) == (luatok.SYM, "{"):
                i = self.table_ctor(i, f"{path}.{key}", out)
            else:
                out[f"{path}.{key}"], i = self.concat(i)
            while self.at(i) in ((luatok.SYM, ","), (luatok.SYM, ";")):
                i += 1
        return i + 1


def locale(path, table):
    """{path: value} of one locale file: top-level `L.KEY = ...` (L or CL), `L.KEY.sub = ...`, tables of them, and
    `local x = "..."` helpers. A value built at run time is None. Assignments inside if/function blocks (the
    1 April names, the locale gate) are left out; the last top-level assignment wins, as in Lua."""
    p = Path(path)
    if not p.is_file():
        return {}
    t = list(luatok.tokens(luatok.read(p)))
    values, locals_ = {}, {}
    e = _Expr(t, table, values, locals_)
    i, depth = 0, 0
    while i < len(t):
        kind, val, _ = t[i]
        if kind == luatok.NAME and val in OPEN:
            depth += 1
        elif kind == luatok.NAME and val in CLOSE:
            depth -= 1
        if depth or kind != luatok.NAME:
            i += 1
            continue
        if val == "local" and e.at(i + 1)[0] == luatok.NAME and e.at(i + 2) == (luatok.SYM, "="):
            v, j = e.concat(i + 3)
            locals_[t[i + 1][1]] = v
            i = j
            continue
        if val in ("L", "CL") and e.at(i + 1) in ((luatok.SYM, "."), (luatok.SYM, "[")):
            parts, j = e.ref(i)
            if e.at(j) == (luatok.SYM, "=") and e.at(j + 1) != (luatok.SYM, "="):
                key = ".".join([table] + parts[1:])
                if e.at(j + 1) == (luatok.SYM, "{"):
                    for k in [k for k in values if k.startswith(key + ".")]:
                        del values[k]
                    j = e.table_ctor(j + 1, key, values)
                else:
                    values[key], j = e.concat(j + 1)       # a table copied whole (L.X = L.Y): _table_copies
                i = j
                continue
        i += 1
    return values


def _table_copies(path, table, values):
    """`L.X = L.Y` where Y is a table: X's entries are Y's (read by tokens again; rare)."""
    t = list(luatok.tokens(luatok.read(path)))
    for i in range(len(t) - 6):
        if (t[i][:2] in ((luatok.NAME, "L"), (luatok.NAME, "CL")) and t[i + 1][1] == "." and t[i + 3][1] == "="
                and t[i + 4][1] in ("L", "CL") and t[i + 5][1] == "." and t[i + 6][0] == luatok.NAME
                and (i + 7 >= len(t) or t[i + 7][1] not in (".", "[", "(", ":"))):
            src, dst = f"{table}.{t[i + 6][1]}", f"{table}.{t[i + 2][1]}"
            for k, v in list(values.items()):
                if k.startswith(src + "."):
                    values.setdefault(dst + k[len(src):], v)


def locales(addon, ru=False):
    """{path: value} of all three English (or Russian) locale files."""
    root, out = Path(addon).parent, {}
    for name, en_file, ru_file, table in LOCALES:
        p = root / name / (ru_file if ru else en_file)
        vals = locale(p, table)
        if p.is_file():
            _table_copies(p, table, vals)
        out.update(vals)
    return out


ALIAS = re.compile(r"^\s*local\s+([A-Za-z_][\w\s,]*?)\s*=\s*([A-Za-z_][\w\s,.]*?)\s*(?:--.*)?$", re.M)


def aliases(text):
    """{local name: table} of `local L, CL = DBM_GUI_L, DBM_CORE_L` lines (and the globals themselves)."""
    out = dict(GLOBALS)
    for m in ALIAS.finditer(text):
        names = [x.strip() for x in m.group(1).split(",")]
        vals = [x.strip() for x in m.group(2).split(",")]
        for n, v in zip(names, vals):
            if v in GLOBALS:
                out[n] = GLOBALS[v]
    return out


def uses(path):
    """[(table.KEY, line)] of each locale read in one file (L.KEY, L["KEY"], DBM_CORE_L.KEY)."""
    text = luatok.read(path)
    names = aliases(text)
    t = list(luatok.tokens(text))
    out = []
    for i in range(len(t) - 2):
        if t[i][0] != luatok.NAME or t[i][1] not in names or (i and t[i - 1][1] == "."):
            continue
        if t[i + 1][1] == "." and t[i + 2][0] == luatok.NAME:
            out.append((f"{names[t[i][1]]}.{t[i + 2][1]}", t[i + 2][2]))
        elif t[i + 1][1] == "[" and t[i + 2][0] == luatok.STR and i + 3 < len(t) and t[i + 3][1] == "]":
            out.append((f"{names[t[i][1]]}.{t[i + 2][1]}", t[i + 2][2]))
    return out
