"""The chaos test's module builders, part 2 (chaos_mods.py imports them for its RECIPES): the modules whose flow
gives a game() or _game() builder that runs only when the addon (or its libraries) is installed. Each returns
the Client with the addon's windows shown, or None when the flow cannot run here."""


def _rs():
    import flow_rarescanner as F
    if not F.installed():
        return None
    c, _ = F._game([F.TARGET])
    return c


def _pawn():
    import flow_pawn_game as F
    if not F.installed():
        return None
    data, _ = F.test_data()
    c, M = F.game(data)
    if hasattr(M, "open"):
        M.open()
    return c


def _gm():
    import flow_gm as F
    if not F.installed():
        return None
    keys, data, _ = F.words()
    c, _ = F.game(keys, data)
    return c


def _scrap():
    import flow_scrap as F
    if not F.installed():
        return None
    c, M = F.game()
    for n in ("welcome 1", "settings", "window: items"):     # each made once; its window stays open
        M.open(n)
    return c


def _lm():
    import flow_litemount as F
    if not F.installed():
        return None
    c, M = F._game()
    M.showAdd()
    return c


def _sal():
    import flow_sal as F
    if not F.installed():
        return None
    c, M = F.game()
    M.show(True)
    return c


def _wtw():
    import flow_wtw as F
    if not (F.installed() and F.module_there()):
        return None
    import chaos_wtw_lang                   # its language list shaken first (Language.lua, lesson 101)
    bad = chaos_wtw_lang.shake()
    if bad:
        raise AssertionError(f"language list shake ({len(bad)}): " + "; ".join(bad))
    c, _ = F.game()
    return c


def _lt():
    import flow_lt as F
    if not (F.installed() and F.module_there()):
        return None
    c, _ = F.game()
    return c


def _dci():
    import flow_dci as F
    if not (F.installed() and F.module_there()):
        return None
    c, _ = F.game()
    return c


def _wql():
    import flow_wql as F
    if not (F.installed() and F.module_there()):
        return None
    c, _ = F.game()           # the /wql window open and an item's link popup shown
    return c


def _bs():                    # the sack window open (session label, tabs, options) and the send popup shown
    import flow_bs as F
    c, M = F.game() if F.installed() and F.module_there() else (None, None)
    return (M.popup(), c)[1] if M else None


def _gq():                    # its window, guide page and Orders rows shown (flow_gq.game)
    import flow_gq as F
    return F.game()[0] if F.installed() and F.module_there() else None


def _att():
    import flow_att_game as G
    if not G.libraries_there():
        return None
    c, _ = G.game()
    return c


def _rts():
    """Road to Sixty: the harness stand-in (tools/harness/rts/) with the module; its map, compare and news
    windows shown, so the module has changed texts (the news window stays English, lesson 43)."""
    import flow_rts as F
    if not F.module_there():
        return None
    c, M = F.game(True)
    S = M.stand()
    S.OpenMap()
    # A long journey (lesson 73 again, 2026-12-03): its map's path layer holds thousands of line regions, and past
    # about 8000 the client's list call throws "stack overflow" (wow_widgets.lua does too). Every walk counts first:
    # the walker swallows its error (no Lua error reaches the game), so its count is read here.
    c.lua.execute('local l = CreateFrame("Frame", nil, RoadToSixtyJourneyFrame) for _ = 1, 9000 do l:CreateLine() end '
                  'RoadToSixtyJourneyFrame:Hide() RoadToSixtyJourneyFrame:Show()')
    M.wait(0.2)
    faults = c.lua.eval('(function() local e = UADD_DB and UADD_DB.health and UADD_DB.health.errors '
                        'return type(e) == "table" and e.rts or 0 end)()')
    if faults:
        raise RuntimeError(f"a walk of its map over a layer of 9000 lines: {faults} errors ({c.lua.eval('UADD.lastError')})")
    S.OpenCompare()
    S.OpenNews()
    M.wait(0.5)
    return c

def _ls():
    import flow_ls as F
    return F.shown() if F.module_there() else None

ODD_DBM = '''
local H = HARNESS
local S = H.dbm.S
local long = string.rep("Plonk wobbly ", 24):sub(1, 300)
local odd = { "|cffff0000Plonk|r |T136116:0|t |Hspell:9001|h|r", "|", "||c12345678||r", "|cff", "|n|n|cFFFFFFFFZorp",
              "|Hspell:0|h|h", long, "|c" .. long .. "|r", "" }
for _, text in ipairs(odd) do
    pcall(S.Warn, text) pcall(S.Special, text) pcall(S.NewBar, "odd" .. #text, text) pcall(S.Say, text)
end
H.Secret(true)
pcall(S.Warn, "Plonk secret") pcall(S.NewBar, "oddsecret", "Plonk secret")
H.Secret(false)
H.step(0.2)
'''


def _dbm():
    """Deadly Boss Mods: warnings, bars and chat lines with |-codes, a 300-character text and a secret value."""
    import flow_dbm as F
    if not F.module_there():
        return None
    c = F.shown()
    c.lua.execute(ODD_DBM)
    return c


ODD_BW = '''
local H = HARNESS
local S = H.bw.S
local long = string.rep("Plonk wobbly ", 24):sub(1, 300)
local odd = { "|cffff0000Plonk|r |T136116:0|t |Hspell:9001|h|r", "|", "||c12345678||r", "|cff", "|n|n|cFFFFFFFFZorp",
              "|Hspell:0|h|h", long, "|c" .. long .. "|r", "" }
for _, text in ipairs(odd) do
    pcall(S.Message, text, false) pcall(S.Message, text, true) pcall(S.CustomBar, "Quix", text) pcall(S.Say, text)
    pcall(S.InfoShow, text) pcall(S.PrintIn, false, text) pcall(S.PrintIn, true, text) pcall(S.Popup, text)
end
H.Secret(true)
pcall(S.Message, "Plonk secret", true) pcall(S.CustomBar, "Quix", "Plonk secret")
H.Secret(false)
pcall(S.PullStart, 10, "Quix") pcall(S.PullStop, "Quix") pcall(S.BreakStart, 5) pcall(S.BreakStop)
H.bw.build() pcall(S.PullStart, 10, "Quix") pcall(S.BreakStart, 5)   -- ours shown again: messages, bars, info box
GameTooltip:ClearLines() GameTooltip:Hide()   -- the cases below fill GameTooltip with other code's lines
-- Its minimap button's tooltip as LibDBIcon has it (its own LibDBIconTooltip, filled once from BigWigs' code), left
-- shown: off must give its English back with no refill.
local tt, n = CreateFrame("GameTooltip", "LibDBIconTooltip", UIParent), 0
for i = 1, 4 do _G["LibDBIconTooltipTextLeft" .. i] = tt:CreateFontString("LibDBIconTooltipTextLeft" .. i, nil, "GameTooltipText") end
tt.NumLines = function() return n end
tt.AddLine = function(_, t) if n < 4 then n = n + 1 _G["LibDBIconTooltipTextLeft" .. n]:SetText(t) end end
tt.ClearLines = function(self) for i = 1, 4 do _G["LibDBIconTooltipTextLeft" .. i]:SetText(nil) end n = 0
    local f = self:GetScript("OnTooltipCleared") if f then f(self) end end
H.ns.UADD_BigWigs.Chat.Install()
CHAOS.As("BigWigs", function() tt:ClearLines() tt:AddLine("BigWigs") tt:AddLine(S.T.tipTitle) tt:AddLine(S.T.tipHint) tt:Show() end)
if H.bwLoad and H.bwLoad("BigWigs_Options") then                     -- the options window and a share window, ours
    H.bw.data() H.step(0.2) pcall(S.OpenOptions) H.step(0.4) pcall(S.SelectTab, "raid") pcall(S.OpenShare)
end
H.step(0.4)
'''


def _bw():
    """BigWigs: messages, bars, prints, say, info box and popup with odd texts (|-codes, 300 characters, a secret), then
    the pull and break bars, the options window and a tooltip."""
    import flow_bw as F
    if not F.module_there():
        return None
    c = F.shown()
    c.lua.execute(ODD_BW)
    return c

def _wfit():
    import flow_wfit as F
    return F.shown() if F.module_there() else None

def _fcr():
    from chaos_fcr import _fcr as recipe    # FitCraft's recipe lives in chaos_fcr.py (size budget)
    return recipe()

def _wff():
    from chaos_wff import _wff as recipe    # WoW Forever Fitness's recipe lives in chaos_wff.py (size budget)
    return recipe()

def _bgt():
    from chaos_bgt import _bgt as recipe    # Baganator's recipe lives in chaos_bgt.py (size budget)
    return recipe()

def _syn():
    from chaos_syn import _syn as recipe    # Syndicator's recipe lives in chaos_syn.py (size budget)
    return recipe()

def _bbf():
    import flow_bbf as F
    return F.shown() if F.module_there() else None
