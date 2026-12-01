"""The module side of tools/drift_hooks.py: the names a UADD_* module relies on in its addon, from its Lua tokens.

module_targets(mod) -> (targets, writes). A target is (kind, name, shown, where):
- global:  hooksecurefunc("Func"), rawget(_G, "Name"), _G.Name, _G["Name"];
- method:  hooksecurefunc(obj, "Method");
- field:   rawget(obj, "field");
- prefix:  rawget(_G, "Name" .. n): a name the addon builds;
- module:  GetAddon("Name"), ImportModule("Name");
- free:    a free name (not local anywhere in the file, not Lua's), with "member" rows for its .x, :y, ["z"]
           after it (checked only when the free name is the addon's own global);
- alias:   the members of a local whose one-line value is GetAddon/ImportModule(..), rawget(_G, ..) or a plain
           name chain (where ends in "|<source>");
- listed:  in a file that hooks or reads globals through a variable, the identifier-like strings of its list
           tables ({ "AddonFrame", ... }), with a capital and 4+ letters.
writes: names the module itself sets on a table (rawset(t, "x", ..), t.x = .., t["x"] = ..): ours, not the addon's.
Comments are not read (tools/luatok.py). Names starting with UADD are ours and left out.
"""
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import luatok  # noqa: E402

REPO = HERE.parent
STR, NAME, SYM = luatok.STR, luatok.NAME, luatok.SYM
IDENT = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")

LUA = set("""and break do else elseif end false for function goto if in local nil not or repeat return then true
until while self _G _VERSION assert collectgarbage error getmetatable ipairs load loadstring next pairs pcall print
rawequal rawget rawlen rawset require select setmetatable tonumber tostring type unpack xpcall string table math
coroutine os io debug bit getfenv setfenv gcinfo date time strsplit strjoin strtrim strsub strlen strlower strupper
strfind strmatch strrep format gsub gmatch tinsert tremove wipe sort floor ceil abs max min random""".split())


def _sym(toks, i, s):
    return 0 <= i < len(toks) and toks[i][0] == SYM and toks[i][1] == s


def _assign(toks, j):
    """toks[j] is '=' and not the first half of '=='."""
    return _sym(toks, j, "=") and not _sym(toks, j + 1, "=")


def _locals(toks):
    """Names a file declares local anywhere (locals, function parameters, loop names): file-wide, on purpose."""
    out, n = set(), len(toks)
    for i, (k, v, _) in enumerate(toks):
        if k == NAME and v in ("local", "for"):
            j = i + 2 if i + 1 < n and toks[i + 1][1] == "function" else i + 1
            while j < n and toks[j][0] == NAME:
                out.add(toks[j][1])
                j += 3 if _sym(toks, j + 1, "<") else 0   # local x <const>
                if not _sym(toks, j + 1, ","):
                    break
                j += 2
        elif k == NAME and v == "function":
            j = i + 1
            while j < n and toks[j][1] != "(":
                j += 1
            j += 1
            while j < n and toks[j][1] != ")":
                if toks[j][0] == NAME:
                    out.add(toks[j][1])
                j += 1
    return out


def _arg_end(toks, j):
    """From toks[j] (inside a call's parentheses): the index of the next top-level ',' or ')'."""
    depth = 0
    while j < len(toks):
        v = toks[j][1] if toks[j][0] == SYM else None
        if v in ("(", "{", "["):
            depth += 1
        elif v in (")", "}", "]"):
            if depth == 0:
                return j
            depth -= 1
        elif v == "," and depth == 0:
            return j
        j += 1
    return j


def _chain(toks, a, b):
    """'a.b.c' when toks[a:b] is a plain name chain, else None."""
    parts = toks[a:b]
    if parts and len(parts) % 2 and all((k == NAME) if i % 2 == 0 else (v == ".")
                                        for i, (k, v, _) in enumerate(parts)):
        return "".join(v for _, v, _ in parts)
    return None


def _members(toks, j):
    """[(member, shown)] of a chain from toks[j]: .name, :name, ["name"]; the last one left out when assigned.
    shown is the chain up to that member (".db.kettle")."""
    got, n, path = [], len(toks), ""
    while j + 1 < n:
        if (_sym(toks, j, ".") or _sym(toks, j, ":")) and toks[j + 1][0] == NAME:
            path += toks[j][1] + toks[j + 1][1]
            got.append((toks[j + 1][1], path))
            j += 2
        elif _sym(toks, j, "[") and toks[j + 1][0] == STR and _sym(toks, j + 2, "]"):
            path += f'["{toks[j + 1][1]}"]'
            got.append((toks[j + 1][1], path))
            j += 3
        else:
            break
    if got and _assign(toks, j):
        got.pop()
    return [(m, s) for m, s in got if IDENT.fullmatch(m)]


def _alias_source(row):
    """What a local's one-line value names: 'GetAddon(X)', '_G.X', '=a.b', or None."""
    vals = [v for _, v, _ in row]
    for i, v in enumerate(vals):
        if v in ("GetAddon", "ImportModule") and i + 2 < len(row) and row[i + 2][0] == STR:
            return f"{v}({row[i + 2][1]})"
    if vals[:4] == ["rawget", "(", "_G", ","] and len(row) == 6 and row[4][0] == STR:
        return f"_G.{row[4][1]}"
    c = _chain(row, 0, len(row))
    return "=" + c if c else None


def _listed(toks):
    out, opened = [], []
    for i, (k, v, line) in enumerate(toks):
        if k == SYM and v in "({[":
            opened.append(v)
        elif k == SYM and v in ")}]" and opened:
            opened.pop()
        if k == STR and opened[-1:] == ["{"] and IDENT.fullmatch(v) and len(v) >= 4 and v != v.lower() \
                and v != v.upper() \
                and (_sym(toks, i - 1, "{") or _sym(toks, i - 1, ",")) \
                and (_sym(toks, i + 1, ",") or _sym(toks, i + 1, "}")):
            out.append((v, line))
    return out


def _writes(toks):
    out = set()
    for i, (k, v, _) in enumerate(toks):
        if k == NAME and v == "rawset" and _sym(toks, i + 1, "("):
            e = _arg_end(toks, i + 2)
            if _sym(toks, e, ",") and e + 1 < len(toks) and toks[e + 1][0] == STR:
                out.add(toks[e + 1][1])
        elif _sym(toks, i + 1, "=") and not _sym(toks, i + 2, "="):
            if k == NAME and _sym(toks, i - 1, "."):
                out.add(v)
            elif k == SYM and v == "]" and i >= 2 and toks[i - 1][0] == STR and _sym(toks, i - 2, "["):
                out.add(toks[i - 1][1])
    return out


def file_targets(toks, rel):
    """(targets, writes) of one tokenized file."""
    out, local, aliases, indirect, n = [], _locals(toks), {}, False, len(toks)

    def add(kind, name, shown, line):
        if IDENT.fullmatch(name) and not name.startswith("UADD"):
            out.append((kind, name, shown, f"{rel}:{line}"))

    for i, (k, v, line) in enumerate(toks):
        after_dot = _sym(toks, i - 1, ".") or _sym(toks, i - 1, ":")
        if k == NAME and v == "hooksecurefunc" and _sym(toks, i + 1, "("):
            if i + 2 < n and toks[i + 2][0] == STR and (_sym(toks, i + 3, ",") or _sym(toks, i + 3, ")")):
                add("global", toks[i + 2][1], toks[i + 2][1], line)
                continue
            e = _arg_end(toks, i + 2)
            if _sym(toks, e, ",") and e + 1 < n and toks[e + 1][0] == STR:
                add("method", toks[e + 1][1], f"{_chain(toks, i + 2, e) or '?'}:{toks[e + 1][1]}", line)
            elif e == i + 3 and toks[i + 2][0] == NAME:
                indirect = True   # hooksecurefunc(name, fn) or (obj, name, fn): the names come from a list
        elif k == NAME and v == "rawget" and _sym(toks, i + 1, "("):
            e = _arg_end(toks, i + 2)
            if not (_sym(toks, e, ",") and e + 1 < n):
                continue
            key, base = toks[e + 1], _chain(toks, i + 2, e)
            if base == "_G" and key[0] == STR:
                glued = _sym(toks, e + 2, ".") and _sym(toks, e + 3, ".")   # "Name" .. n (luatok: one-letter symbols)
                add("prefix" if glued else "global", key[1], key[1], line)
            elif base == "_G":
                indirect = True
            elif key[0] == STR:
                add("field", key[1], f"{base or '?'}.{key[1]}", line)
        elif k == NAME and v == "_G" and not after_dot:
            if _sym(toks, i + 1, ".") and i + 2 < n and toks[i + 2][0] == NAME:
                add("global", toks[i + 2][1], toks[i + 2][1], line)
            elif _sym(toks, i + 1, "[") and i + 3 < n and toks[i + 2][0] == STR and _sym(toks, i + 3, "]"):
                add("global", toks[i + 2][1], toks[i + 2][1], line)
            elif _sym(toks, i + 1, "["):
                indirect = True
        elif k == NAME and v in ("GetAddon", "ImportModule") and _sym(toks, i + 1, "(") and i + 2 < n \
                and toks[i + 2][0] == STR:
            add("module", toks[i + 2][1], f"{v}({toks[i + 2][1]})", line)
        if k == NAME and v == "local" and i + 3 < n and toks[i + 1][0] == NAME and _sym(toks, i + 2, "="):
            aliases[toks[i + 1][1]] = [t for t in toks[i + 3:i + 40] if t[2] == line]
        elif k == NAME and v not in local and v not in LUA and v != "function" and not v.startswith("UADD") \
                and not after_dot:
            if _assign(toks, i + 1) and (_sym(toks, i - 1, "{") or _sym(toks, i - 1, ",")):
                continue   # a table key: { name = ... }
            members = _members(toks, i + 1)
            if _assign(toks, i + 1) and not members:
                continue   # the module writes a global of its own (SLASH_*): not relied on
            out.append(("free", v, v, f"{rel}:{line}"))
            out += [("member", m, f"{v}{shown}", f"{rel}:{line}") for m, shown in members]
    for name, row in aliases.items():
        src = _alias_source(row)
        for i, (k, v, line) in enumerate(toks if src else ()):
            if k == NAME and v == name and not _sym(toks, i - 1, ".") and not _sym(toks, i - 1, ":"):
                out += [("alias", m, f"{name}{shown} ({src})", f"{rel}:{line}|{src}") for m, shown in _members(toks, i + 1)]
    if indirect:
        out += [("listed", v, v, f"{rel}:{line}") for v, line in _listed(toks)]
    return out, _writes(toks)


def module_targets(mod, root=REPO):
    """(targets, writes) over every Lua file of the module."""
    targets, writes = [], set()
    for path in sorted((Path(root) / mod).rglob("*.lua")):
        t, w = file_targets(list(luatok.tokens(luatok.read(path))), path.relative_to(root).as_posix())
        targets += t
        writes |= w
    return targets, writes
