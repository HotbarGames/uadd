"""Reads one Lua file of BetterBlizzFrames for tools/bbf_source.py: its L reads with their place, strings and buttons."""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import luatok  # noqa: E402
import bbf_rules as R  # noqa: E402

STR, NAME, SYM = luatok.STR, luatok.NAME, luatok.SYM
OPEN, CLOSE = {"(": ")", "{": "}", "[": "]"}, {")", "}", "]"}
BLOCK, STATEMENT = {"function", "if", "do", "repeat"}, {"return", "then", "else", "local", "end", "do", "until"}
# calls that only shape a text: what it is comes from the call around them
SHAPES = {None, "and", "or", "not", "return", "in", "if", "elseif", "format", "gsub", "upper", "lower", "tostring", "tinsert", "insert", "concat", "ipairs", "pairs"}


def receiver(t, i):
    """The words before the call name at t[i]: `a.b` of `a.b:SetText`."""
    parts, j = [], i - 1
    while j > 0 and t[j][1] in (".", ":") and t[j - 1][0] == NAME:
        parts.insert(0, t[j - 1][1])
        j -= 2
    return ".".join(parts)


class Reader:
    """One file's L reads [(key or None, pattern or None, line, role, receiver, glued)], its strings, its buttons."""

    def __init__(self, path):
        text = luatok.read(path)
        self.t = list(luatok.tokens(text))
        self.widths = [(m.group(1), n, int(m.group(2))) for n, line in enumerate(text.split("\n"), 1)
                       for m in re.finditer(r"([\w.]+):Set(?:Size|Width)\((\d+)\b", line)]
        self.reads, self.strings, self.made, self.arial = [], [], {}, set()
        self.stack = [{"open": "", "call": None, "recv": "", "arg": 0, "field": None}]
        self.scan()

    def sym(self, i):
        return self.t[i][1] if 0 <= i < len(self.t) and self.t[i][0] != STR else None

    def glue(self, i, step):
        return self.sym(i) == "." and self.sym(i + step) == "."

    def is_locale(self, i):
        if self.t[i][:2] != (NAME, "L"):
            return False
        return self.sym(i - 1) not in (".", ":") or self.glue(i - 1, -1) or self.sym(i - 2) == "BBF"

    def scan(self):
        t, stack = self.t, self.stack
        for i, (kind, v, line) in enumerate(t):
            top = stack[-1]
            if kind == STR:
                if top["open"] == "{" and not (self.glue(i - 1, -1) or self.glue(i + 1, 1)):
                    self.strings.append((v, line))
            elif kind == NAME:
                if self.is_locale(i) and self.sym(i + 1) in ("[", ".") and not self.glue(i + 1, 1):
                    self.read(i, line)
                elif v in BLOCK:
                    top["field"] = None
                    stack.append({"open": "block", "call": None, "recv": "", "arg": 0, "field": None})
                elif v in ("end", "until") and top["open"] == "block":
                    stack.pop()
                    stack[-1]["field"] = None if stack[-1]["open"] == "block" else stack[-1]["field"]
                elif v in STATEMENT:
                    top["field"] = None
            elif v in OPEN:
                call = t[i - 1][1] if v == "(" and i and t[i - 1][0] == NAME else None
                recv = receiver(t, i - 1) if call else ""
                stack.append({"open": v, "call": call, "recv": recv, "arg": 0, "field": None})
                self.widget(i, call, line)
            elif v in CLOSE:
                if len(stack) > 1 and stack[-1]["open"] != "block":
                    stack.pop()
            elif v == ",":
                top["arg"], top["field"] = top["arg"] + 1, None if top["open"] != "block" else top["field"]
            elif v == "=" and self.sym(i - 1) not in ("=", "~", "<", ">") and self.sym(i + 1) != "=" and t[i - 1][0] == NAME:
                top["field"], top["at"] = t[i - 1][1], line

    def widget(self, i, call, line):
        t = self.t
        if call == "SetButtonFont":
            j = i + 1
            while self.sym(j) not in (")", ",", None):
                j += 1
            self.arial.add("".join(x[1] for x in t[i + 1:j]))
        elif call == "CreateFrame" and i > 2 and self.sym(i - 2) == "=" and t[i - 3][0] == NAME:
            whole = receiver(t, i - 3)
            name = (whole + "." if whole else "") + t[i - 3][1]
            self.made.setdefault(name, []).append((line, t[i + 1][1] == "Button"))

    def button(self, recv, line):
        """Letters that fit the button `recv` whose text is set at `line`, or None (no button, no fixed width)."""
        made = [m for m in self.made.get(recv, []) if m[0] <= line <= m[0] + 120]
        if not made or not made[-1][1]:
            return None
        size = [w for who, at, w in self.widths if who == recv and made[-1][0] <= at <= made[-1][0] + 60]
        if not size:
            return None
        px = R.PX_ARIAL if recv in self.arial else R.PX_OURS
        return int((size[0] - R.BUTTON_PAD) / px)

    def read(self, i, line):
        t = self.t
        if self.sym(i + 1) == ".":
            inner, end = [(STR, t[i + 2][1], line)], i + 3
        else:
            j, level = i + 1, 0
            while j < len(t):
                level += (self.sym(j) == "[") - (self.sym(j) == "]")
                if level == 0:
                    break
                j += 1
            inner, end = t[i + 2:j], j + 1
        key = pattern = None
        if len(inner) == 1 and inner[0][0] == STR:
            key = inner[0][1]
        elif any(a[1] == "." and b[1] == "." and a[0] == b[0] == SYM for a, b in zip(inner, inner[1:])):
            texts = [re.escape(x[1]) for x in inner if x[0] == STR]
            head, tail = inner[0][0] == STR, inner[-1][0] == STR
            pattern = re.compile(("" if head else r"\w+") + r"\w+".join(texts) + ("" if tail else r"\w+"))
        start = i - 2 if self.sym(i - 1) == "." and self.sym(i - 2) == "BBF" else i
        role, recv = self.role(line)
        if self.sym(start - 1) == "=" and self.sym(start - 2) in ("=", "~") or self.sym(end) in ("=", "~") and self.sym(end + 1) == "=":
            role = "compared"
        self.reads.append((key, pattern, line, role, recv, self.glue(start - 1, -1) or self.glue(end, 1)))

    def role(self, line):
        inside = False                                   # in a table: its fields or rows, else a plain assignment
        for f in reversed(self.stack):
            if f["open"] in ("", "block"):
                if not f["field"] or not inside and f["at"] != line:
                    return "text", ""
                return R.FIELDS.get(f["field"], ("row of " if inside else "text kept in ") + f["field"]), ""
            if f["open"] == "{" and f["field"]:
                return R.FIELDS.get(f["field"], "table field " + f["field"]), ""
            inside = inside or f["open"] == "{"
            if f["open"] == "(" and f["call"] == "SetText":
                return ("tooltip title" if "Tooltip" in f["recv"] else "text"), f["recv"]
            if f["open"] == "(" and f["call"] not in SHAPES:
                return R.ROLES.get(f["call"], {}).get(f["arg"], "text in " + f["call"]), f["recv"]
        return "text", ""
