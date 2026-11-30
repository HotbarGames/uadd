"""UADD_Mastercraft: a camping object's blueprint line on the Codex's Recipes page (2026-11-29 missed log), in each
form that page draws it (Mastercraft 2.1.3 Tabs/ProfExtra.lua): the recipe's tooltip, its row with the skill after
it, the details window in its kind's colour (lesson 50). And a camping object's name alone: UALL Forever has it as
a spell only. Its line on a player's tooltip ("Mastercraft" and professions with skills, lesson 56). Called from flow_mc_missed.steps, so these mutants run there too. The label and the where-text come
from the installed addon by key (flow_mc_sources); every name here is made up."""
import functools

from loader import lua_str, txt

REPORT = "29:b1d7669f"
CAMP, CAMP_UK, NO_CAMP = "Wobbly Hearth Kit", "Хиткий набір вогнища", "Blorpy Hearth Kit"
KIND = "|cffd9a066"                       # the colour of a recipe's kind around the line (made up)
# name -> (file, the fix, what it was before, the step that must fail then)
MUTANTS = {
    "blueprint gate": ("Tooltip.lua", 'if part ~= "" and part ~= s and Maybe(part, d + 1) then return true end', "",
                       "tooltip: a blueprint line"),
    "outer colour": ("Words.lua", 'if t then return c .. t .. "|r" end', "", "a blueprint line in its kind's colour"),
    "camp spell": ("Words.lua", '{ "Zone", "Npc", "Item", "Spell" }, { "Item", "Spell" }',
                   '{ "Zone", "Npc", "Item" }, { "Item", "Spell" }', "a camping object's name"),
    "player line": ("Glue.lua", "function(s) return NetTip(s) or Owner(s) end", "Owner", "tooltip: its player line"),
    "player line gate": ("Tooltip.lua", "if d == 0 and s:sub(1, #NET) == NET then return true end", "",
                         "tooltip: its player line"),
}
# Its line on a player's tooltip (lesson 56): its name, then "<profession> <skill>" parts after its dot. The
# professions are the glossary's words (prof.tailoring, prof.alchemy, prof.first_aid); ours joins with « — ».
DOT = " · "
NET = (("Mastercraft" + DOT + "Tailoring 205" + DOT + "Alchemy 150", "Mastercraft — Кравецтво 205 — Алхімія 150"),
       ("Mastercraft" + DOT + "First Aid 300", "Mastercraft — Перша допомога 300"))
NET_EN = ("Mastercraft" + DOT + "Tailoring 205" + DOT + "Blorping 150", "Mastercraft" + DOT + "Tailoring 205" + DOT,
          "Mastercraft" + DOT + "Tailoring", "Mastercraft" + DOT + "tailoring 205", "Wobblecraft" + DOT + "Tailoring 205")


@functools.lru_cache(maxsize=2)
def _label(addon):
    import flow_mc_sources
    return flow_mc_sources.code_label(addon, flow_mc_sources.BP_LABEL)


def run(check, F, C, en, E, fill, ours, same, tip):
    import flow_mc_missed as X
    import flow_mc_sources as S
    for i, (line, uk) in enumerate(NET):
        tip(f"its player line {i + 1}: each profession the glossary's word, its skill kept", line, uk)
    for i, line in enumerate(NET_EN):
        tip(f"its player line, an unknown or odd part {i + 1}: whole English", line, "")
    label = _label(F.addon_dir())
    check("missed: the blueprint label and where-text read from the installed Mastercraft", bool(label) and REPORT in en,
          label)
    if not label or REPORT not in en:
        return
    head = f"{S.BP_WHITE}{label}|r  {S.BP_GREY}-|r  "
    line = head + en[REPORT] % f"{X.NPC}, {X.ZONE}"
    uk = (f"{S.BP_WHITE}{txt(C.want(lua_str(S.BP_LABEL)))}|r  {S.BP_GREY}-|r  "
          + txt(C.fill(lua_str(REPORT), lua_str(f"{X.NPC_UK}, {X.ZONE_UK}"))))
    unknown = head + en[REPORT] % f"{X.NO_NPC}, {X.ZONE}"
    tip("a blueprint line (the Codex's recipe tooltip)", line, uk)
    tip("a blueprint line with an NPC the sources lack", unknown, "")
    ours("a blueprint line in its kind's colour (the details window)", f"{KIND}{line}|r", f"{KIND}{uk}|r")
    same("a blueprint line in its kind's colour, an NPC the sources lack", f"{KIND}{unknown}|r")
    skill = f"  {X.GREY}{E['skill'] % 90}|r"
    ours("a blueprint line and its skill (the recipe's row)", line + skill, uk + f"  {X.GREY}{fill('skill', '90')}|r")
    same("a blueprint line and its skill, an NPC the sources lack", unknown + skill)
    C.names(lua_str(CAMP), lua_str(CAMP_UK), lua_str("Spell"))
    ours("a camping object's name (UALL Forever: a spell only)", CAMP, CAMP_UK)
    same("a camping object's name no source has", NO_CAMP)
