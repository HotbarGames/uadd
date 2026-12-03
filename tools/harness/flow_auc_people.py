"""UADD_Auctionator: people's names are never noted as missed (docs/LESSONS9.md, "Lesson 13 again").

The owner's /uadd missed list held the seller column's names, the bidder's and the info tab's credits (its author,
past author and translators lines). The module now knows them by the frame that shows them (People.lua), never by
their words (lesson 13): a cell of the otherSellers or bidder column (StringCell Init keeps `columnName`), the
seller list's tooltip (TooltipStringCell when the list does not fit), a frame with a `translators` field, and the
sub-headings at parentKey Author and PastAuthor. Auctionator's own English we have no word for, in a cell of another
column, in a heading beside the credits or in a tooltip over another cell, is still noted.

Run in game A of flow_auc.py. Alone, with each fix cut in memory (each must FAIL):
  python3 tools/harness/flow_auc_people.py --prove
All names and texts here are made up (no addon's English).
"""
import os
import re
import sys

import loader
from loader import txt

NAMES = ("Zorbleflux", "Quibbly(wobblecare)", "Wobblix, Gizmora Quand", "Zorpa Blixwick, Quandro", "Fizzlebang")
OWN = ("Wobbly gizmo sprocket", "Sprocket wobble note", "Gizmo sprocket hint")

SETUP = r'''
AucPeople = { missed = {} }
local P, S = AucPeople, AuctionatorStandIn
local real = UADD.Missed
UADD.Missed = function(key, text, ...)
    if key == "auctionator" then P.missed[#P.missed + 1] = text end
    return real(key, text, ...)
end
function P.Done() UADD.Missed = real end
function P.Show()
    local shop = AuctionatorShoppingFrame
    local info = CreateFrame("Frame", nil, shop)          -- the info tab's credits (Tabs/Auctionator/Frames/Main.xml)
    for key, name in pairs({ Author = "Zorbleflux", PastAuthor = "Quibbly(wobblecare)" }) do
        local h = CreateFrame("Frame", nil, info)         -- AuctionatorConfigurationSubHeadingFrame
        h.subHeadingText = name
        h.HeadingText = S.Text(h, nil, name)
        info[key] = h
    end
    local tr = CreateFrame("Frame", nil, info)            -- AuctionatorTranslatorTemplate
    tr.translators = "Wobblix, Gizmora Quand"
    tr.TranslatorsText = S.Text(tr, nil, tr.translators)
    info.deDE = tr
    S.Text(info, nil, "Wobbly gizmo sprocket")            -- its own English with no word of ours: a miss
    S.List("people", shop, { "otherSellers", "bidder", "note" })
    S.ShowResults("people", { { otherSellers = "Zorpa Blixwick, Quandro", bidder = "Fizzlebang",
                                note = "Sprocket wobble note" } })
    shop:Hide() shop:Show()                               -- the tab shows again: Screen.lua walks it
end
-- TooltipStringCell:OnEnter over cell i of the first row: its whole text, in white.
function P.Tip(i, text)
    GameTooltip:SetOwner(S.lists.people.rows[1].cells[i], "ANCHOR_RIGHT")
    GameTooltip:SetText("|cffffffff" .. text .. "|r")
    GameTooltip:Show()
    GameTooltip:Hide()
end
'''


def run(check, c, M):
    """Game A's check (flow_auc.py): names never noted, its own English still noted."""
    lua = c.lua
    lua.execute(SETUP)
    P = lua.globals().AucPeople
    try:
        P.Show()
        M.wait(0.2)
        P.Tip(1, NAMES[3])
        P.Tip(3, OWN[2])
        M.wait(0.1)
        got = {re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", txt(t)) for t in P.missed.values()}   # the tooltip's white
    finally:
        P.Done()
    names = [n for n in NAMES if n in got]
    own = [t for t in OWN if t not in got]
    check("people: sellers, bidder, credits and the sellers' tooltip never noted as missed; "
          "its own English beside them is", not names and not own,
          f"names noted={names} own English not noted={own}")


def _cut(cuts):
    """loader.read_text serving {name: text} for UADD_Auctionator's files."""
    plain = loader.read_text

    def read(path):
        p = path.replace("\\", "/")
        for name, text in cuts.items():
            if p.endswith("/UADD_Auctionator/" + name):
                return text.encode("utf-8").decode("latin-1")
        return plain(path)
    return plain, read


def _replace(name, old, new):
    import session
    with open(os.path.join(session.REPO, "UADD_Auctionator", name), encoding="utf-8") as f:
        text = f.read()
    assert text.count(old) == 1, (name, old, text.count(old))
    return text.replace(old, new)


def proofs():
    """(name, cuts): each fix taken out."""
    return [("cells", {"Rows.lua": _replace("Rows.lua", "g == item or people)", "g == item)")}),
            ("walk", {"Screen.lua": _replace("Screen.lua", "ns.Texts.Hook(g, nil, nil, ns.People(f, parent))",
                                             "ns.Texts.Hook(g)")}),
            ("tooltip", {"Tooltip.lua": _replace("Tooltip.lua", "if not quiet then UADD.Missed", "if true then UADD.Missed")}),
            ("columns", {"People.lua": _replace("People.lua", "otherSellers = true, bidder = true", "")}),
            ("translators", {"People.lua": _replace("People.lua", 'if rawget(f, "translators") ~= nil then return true end',
                                                    "")}),
            ("authors", {"People.lua": _replace("People.lua", 'rawget(parent, "Author") == f or rawget(parent, "PastAuthor") == f',
                                                "false")})]


def alone(cuts=None):
    """One game A with the stand-in (flow_auc._game): this check only. Returns [(name, ok, detail)]."""
    import flow_auc
    plain = None
    if cuts:
        plain, loader.read_text = _cut(cuts)
    out = []
    try:
        c, M = flow_auc._game([flow_auc.STAND_IN, flow_auc._addon("UADD"), flow_auc._addon(flow_auc.MODULE)])
        M.ah(True)
        M.wait(1.0)
        M.results(4)
        run(lambda n, ok, d="": out.append((n, bool(ok), str(d))), c, M)
        errs = c.errors()
        out.append(("people: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3])))
    finally:
        if plain:
            loader.read_text = plain
    return out


if __name__ == "__main__":
    if "--prove" in sys.argv:
        bad = 0
        for name, cuts in proofs():
            failed = [n for n, ok, _ in alone(cuts) if not ok and n.startswith("people: sellers")]
            print(("proof ok  " if failed else "PROOF BAD ") + name)
            bad += not failed
        sys.exit(1 if bad else 0)
    res = alone()
    for n, ok, d in res:
        print(("ok    " if ok else "FAIL  ") + n + (f"  [{d}]" if d else ""))
    sys.exit(0 if all(ok for _, ok, _ in res) else 1)
