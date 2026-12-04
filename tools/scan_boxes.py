"""Finder for tools/scan_addon.py, kind "boxes": the places in an addon that have put boxes instead of letters before.

Each is a pattern, not a proof: the line is where to look and what to cover with a box case in the module's flow
(tools/new_module.py seeds one TODO line per risk found). Tags name the risk and never carry the addon's English:
a marks' code points, a function's name, a number.

Risks (RISKS): menu, setfont, fontcopy, mark, input, long, cut. Test: python3 -m unittest tools.test_scan_addon.
"""
import re

from scan_lua import STR

RISKS = {
    "menu": "dropdown, menu and LibQTip texts (the game's menu fonts, a library's tooltip fonts)",
    "setfont": "SetFont / SetFontObject called after load: it can put the addon's own Latin font over ours",
    "fontcopy": "a font copied from a game object (SetFont(X:GetFont())): a Latin file the game may not have Cyrillic in",
    "mark": "joiner marks in its strings (a mark our font lacks draws a box)",
    "input": "EditBox, MessageFrame, SimpleHTML: their own font handling",
    "long": "a long or multi-line literal in a text setter (wraps, clips, the font height shifts)",
    "cut": "text cut by string.sub (a cut inside a UTF-8 letter leaves a broken byte)",
}
MARKS = "·•×‹›─−ʼ"   # · • × ‹ › ─ − ʼ
LONG = 80
MENU = re.compile(r"\b(?:L?UIDropDownMenu_\w+|LibUIDropDownMenu\w*|LibDropDownMenu\w*|MenuUtil\.\w+|Menu\.ModifyMenu"
                  r"|LibQTip(?:-\d[\d.]*)?|UIDropDownMenuTemplate|EasyMenu)")
SETFONT = re.compile(r"[:.](SetFont|SetFontObject)\s*\(")
FONTCOPY = re.compile(r"[:.]SetFont\s*\([^)\n]*[:.]GetFont\s*\(|[A-Za-z_][\w.]*\s*,\s*[A-Za-z_]\w*\s*(?:,\s*\w+\s*)?=\s*"
                      r"[\w.]+:GetFont\s*\(")
INPUT = re.compile(r"CreateFrame\s*\(\s*[\"'](EditBox|MessageFrame|ScrollingMessageFrame|SimpleHTML)[\"']"
                   r"|\bInputBoxTemplate\b|\bChatFrameEditBoxTemplate\b")
XML_INPUT = re.compile(r"<(EditBox|SimpleHTML|ScrollingMessageFrame|MessageFrame)\b|inherits=\"[^\"]*(?:UIDropDownMenuTemplate)")
CUT = re.compile(r"\b(?:strsub|string\.sub)\s*\(\s*(?:text|name|title|label|msg|message|desc\w*|line|str\w*)\b"
                 r"|\b(?:text|name|title|label|msg|message|desc\w*|line|str\w*)\s*:\s*sub\s*\("
                 r"|\bstrsub\s*\([^)\n]*\)\s*\)?[^\n]*SetText|:sub\s*\([^)\n]*\)[^\n]*:SetText\s*\(")
SETTER_STR = re.compile(r"[:.](?:SetText|AddLine|SetFormattedText|AddDoubleLine)\s*\(\s*(\"(?:[^\"\\\n]|\\.)*\"|'(?:[^'\\\n]|\\.)*')")


def _lines(lf):
    return lf.bare.split("\n")


def find_box_risks(lf, rel, ctx):
    """ctx.add("boxes", rel, line, "<risk>: <what>") for each risk pattern in one Lua file."""
    for n, s in enumerate(_lines(lf), 1):
        m = MENU.search(s)
        if m:
            ctx.add("boxes", rel, n, "menu: " + m.group().split("-")[0])
        if FONTCOPY.search(s):
            ctx.add("boxes", rel, n, "fontcopy: SetFont with GetFont")
        elif SETFONT.search(s) and s[:1] in (" ", "\t"):          # indented: inside a function, so after load
            ctx.add("boxes", rel, n, "setfont: %s in a function" % SETFONT.search(s).group(1))
        if CUT.search(s):
            ctx.add("boxes", rel, n, "cut: string.sub on text")
    code = lf.code.split("\n")
    for n, s in enumerate(code, 1):
        m = INPUT.search(s)             # the frame kind is a string: read the code with its strings
        if m:
            ctx.add("boxes", rel, n, "input: " + (m.group(1) or m.group().strip()))
        for m in SETTER_STR.finditer(s):
            lit = m.group(1)[1:-1]
            if len(lit.encode("utf-8")) >= LONG or "\\n" in lit:
                ctx.add("boxes", rel, n, "long: %s in a setter" % ("multi-line" if "\\n" in lit else "%d bytes" % len(lit.encode("utf-8"))))
    for i, t in enumerate(lf.toks):
        if t.kind == STR and any(c in t.val for c in MARKS):
            found = sorted({"U+%04X" % ord(c) for c in t.val if c in MARKS})
            ctx.add("boxes", rel, lf.line(i), "mark: " + " ".join(found))


def find_xml(ctx, rels, read):
    """The same for the addon's XML files (frames declared there): input boxes and dropdown templates."""
    for rel in rels:
        if not rel.lower().endswith(".xml"):
            continue
        text = re.sub(r"<!--.*?-->", lambda m: re.sub(r"[^\n]", " ", m.group()), read(rel), flags=re.S)
        for n, s in enumerate(text.split("\n"), 1):
            m = XML_INPUT.search(s)
            if m:
                ctx.add("boxes", rel, n, ("menu: UIDropDownMenuTemplate" if "UIDropDown" in m.group() else
                                          "input: " + m.group(1)))


def counts(rows):
    """{risk: count} of ctx.found rows (kind, rel, line, tag) of the kind boxes."""
    out = {}
    for _, _, _, tag in rows:
        out[tag.split(":", 1)[0]] = out.get(tag.split(":", 1)[0], 0) + 1
    return out
