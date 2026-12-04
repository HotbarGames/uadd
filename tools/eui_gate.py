"""EllesmereUI's Forever gates, read from its code (map B, local/new-addon/EllesmereUI-map-B.md): which files return at
once on WoW Forever and which lines run only off Forever. Used by tools/eui_reach.py. Names no English of the addon.
"""
import re

FOREVER_ID = re.compile(r"\b(?:_G\.)?(?:EllesmereUI|EUI)\.IS_FOREVER\b|\bIS_FOREVER\b|\b(?:_G\.)?EUI_CLIENT_FOREVER\b")
TOP_RET = re.compile(r"^if\s+(.+?)\s+then\s+return(?:\s+end)?\s*(?:--.*)?$")
MODNS = re.compile(r'_ModuleNS\["(\w+)"\]')
IF_LINE = re.compile(r"^(\s*)if\s+(.+?)\s+then\b(.*)$")
KEYWORDS = {"FOREVER", "True", "False", "not", "and", "or"}


def alias_names(src):
    """Names that hold the Forever flag in one file (IS_FOREVER and every `local X = ...IS_FOREVER`)."""
    names = {"IS_FOREVER"}
    for m in re.finditer(r"\blocal\s+(\w+)\s*=\s*(?:_G\.)?(?:EllesmereUI|EUI)\.IS_FOREVER\b", src):
        names.add(m.group(1))
    for m in re.finditer(r"\blocal\s+(\w+)\s*=\s*EUI_CLIENT_FOREVER\b", src):
        names.add(m.group(1))
    return names


def eval_cond(cond, aliases, forever):
    """True/False when `cond` only asks the Forever flag (and not/and/or/==), else None."""
    c = FOREVER_ID.sub("FOREVER", cond)
    for a in aliases:
        c = re.sub(r"\b" + re.escape(a) + r"\b", "FOREVER", c)
    c = re.sub(r"~=", "!=", c)
    c = re.sub(r"\btrue\b", "True", c)
    c = re.sub(r"\bfalse\b", "False", c)
    c = re.sub(r"\b(?:EllesmereUI|EUI)\b", "True", c)
    if "FOREVER" not in c or not re.fullmatch(r"[\sA-Za-z()=!]+", c):
        return None
    if set(re.findall(r"[A-Za-z_]+", c)) - KEYWORDS:
        return None
    try:
        return bool(eval(c, {"__builtins__": {}}, {"FOREVER": forever}))  # only names from KEYWORDS got here
    except Exception:
        return None


def file_gate(lines, aliases):
    """('skip'|'unknown'|'ok', why, line, deps): top-level early returns in the first 120 lines."""
    deps = []
    for i, ln in enumerate(lines[:120], 1):
        if ln.startswith("do return end"):
            return "skip", "retired", i, deps
        m = TOP_RET.match(ln)
        if not m:
            continue
        cond = m.group(1)
        r = eval_cond(cond, aliases, True)
        if r is True:
            return "skip", "early return on Forever", i, deps
        if r is None and ("FOREVER" in cond or any(a in cond for a in aliases)):
            return "unknown", "unparsed Forever condition", i, deps
        mm = MODNS.search(cond)
        if mm and cond.strip().startswith("not"):
            deps.append(mm.group(1))
    return "ok", "", 0, deps


def _block_end(lines, i, indent):
    """(else line, end line) of the `if` at lines[i], by indentation; end None when not found."""
    else_at = None
    for j in range(i + 1, len(lines)):
        lj = lines[j]
        if lj.startswith(indent) and not lj[len(indent):len(indent) + 1].isspace() and lj.strip():
            tok = lj.strip()
            if re.match(r"^(end\b|else\b|elseif\b)", tok):
                if tok.startswith("end"):
                    return else_at, j
                if else_at is None:
                    else_at = j
    return else_at, None


def hidden_lines(lines, aliases):
    """Set of 1-based line numbers that run only when NOT on Forever (approximate, by indentation)."""
    hid, n, i = set(), len(lines), 0
    alt = "|".join(map(re.escape, aliases))
    while i < n:
        m = IF_LINE.match(lines[i])
        if not m or not FOREVER_ID.search(m.group(2)) and not any(a in m.group(2) for a in aliases):
            i += 1
            continue
        indent, cond, rest = m.groups()
        v = eval_cond(cond, aliases, True)
        c0 = cond.strip()
        starts_not = re.match(r"^not\s+(?:_G\.)?(?:(?:EllesmereUI|EUI)\.)?(?:IS_FOREVER|EUI_CLIENT_FOREVER|" + alt
                              + r")\b(?!\s*(?:or|==|~=))", c0)
        if v is None:
            if not (starts_not and re.match(r"^not\s+\S+\s+and\b", c0)):
                i += 1
                continue
            v = False
        if re.search(r"\bend\s*(?:--.*)?$", rest) and "function" not in rest:      # one-line if ... end
            if v is False:
                hid.add(i + 1)
            i += 1
            continue
        else_at, end_at = _block_end(lines, i, indent)
        if end_at is None:
            i += 1
            continue
        if v is False:
            hid.update(k + 1 for k in range(i, (else_at if else_at is not None else end_at) + 1))
        elif else_at is not None:
            hid.update(k + 1 for k in range(else_at + 1, end_at))
        i += 1
    return hid
