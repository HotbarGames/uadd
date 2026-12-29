"""flow_ofa.py's checks that the pinned OneForAll code still builds what its steps feed (lesson 60): step 13's BiS
rows (QoL.lua) and step 29's labels on game frames (MapButton.lua, QoLExtras.lua)."""
import os

from loader import read_text

# Step 13 feeds its BiS rows in these shapes (lesson 60: from the pinned code): QoL.BisLines, 6.7.1.
BIS_SHAPES = ('L["BiS"] .. "  " .. FLT.DOT .. "  " .. label', 'string.format(L["%s - all specs"], cname)',
              '(L[e[2]] .. " " .. cname)', 'names[e[1]] or e[1]')


def bis_shapes(check):
    name = "13 its BiS rows are built as the flow feeds them (the pinned QoL.lua)"
    try:
        import ofa_source
        path = os.path.join(ofa_source.addon_dir(), "QoL.lua")
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: OneForAll not found ({type(e).__name__})")
    if not os.path.isfile(path):
        return check(name, None, "SKIP: OneForAll is not installed (no QoL.lua)")
    code = read_text(path)
    missing = [s for s in BIS_SHAPES if s not in code]
    check(name, not missing, f"not in QoL.lua any more: {missing}")


# Step 31's buttons are the pinned GoldButton itself, not a copy of it: a stand-in once had a field the real one lacks,
# so our fix ran only there (2026-12-28). Its plate, its colours and its pictures are left out.
GOLD_LUA = """
local ASSET_ROOT, MapIcon = "", nil
local FLT = { SetTex = function() end, Desat = function() end, TextC = function(...) return ... end,
    NewFS = function(p, ...) return p:CreateFontString(...) end }
local function Plate() return {} end
%s
HARNESS.ofaGold = GoldButton
"""


def gold_code():
    """The pinned UI/Widgets.lua GoldButton as Lua that sets HARNESS.ofaGold; "" when the addon is not there."""
    try:
        import ofa_source
        code = read_text(os.path.join(ofa_source.addon_dir(), "UI", "Widgets.lua"))
    except Exception:  # noqa: BLE001
        return ""
    a = code.find("local function GoldButton(")
    z = code.find("\nend\n", a)
    return GOLD_LUA % code[a:z + 4] if a >= 0 and z > a else ""


# Step 29 builds its labels on game frames in these shapes (lesson 60: from the pinned code; Born.lua).
BORN_SHAPES = {
    "UI/MapButton.lua": ('local parent = WorldMapFrame.ScrollContainer or WorldMapFrame',
                         'local f = CreateFrame("Frame", nil, parent); f:SetSize(1, 1)',
                         'zoneText:SetText(string.format(L["Level %s"], rangeText(lo, hi)))',
                         'return lo == hi and tostring(lo) or (lo .. " - " .. hi)'),
    "QoLExtras.lua": ('label = CreateFrame("Frame", nil, UIParent); label:SetSize(200, 16)',
                      'self.text:SetText(string.format(L["%d left - %d:%02d"], leftN or 0, math.floor(left / 60), '
                      'math.floor(left % 60)))'),
}


def born_shapes(check):
    name = "29 its labels on game frames are built as the flow builds them (the pinned MapButton.lua, QoLExtras.lua)"
    try:
        import ofa_source
        root = ofa_source.addon_dir()
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: OneForAll not found ({type(e).__name__})")
    missing = []
    for f, shapes in BORN_SHAPES.items():
        path = os.path.join(root, *f.split("/"))
        if not os.path.isfile(path):
            return check(name, None, f"SKIP: OneForAll is not installed (no {f})")
        code = read_text(path)
        missing += [f"{f}: {s}" for s in shapes if s not in code]
    check(name, not missing, f"not in the addon any more: {missing}")
