"""UADD_Mastercraft: a camping object's name alone (UALL Forever has it as a spell only) and Mastercraft's line
on a player's tooltip ("Mastercraft" and professions with skills, lesson 56). Called from flow_mc_missed.steps, so
these mutants run there too. (2.3.1 dropped the blueprint line with its "reported where it drops" texts: its cases
are gone.) Every name here is made up."""
from loader import lua_str, txt

CAMP, CAMP_UK, NO_CAMP = "Wobbly Hearth Kit", "Хиткий набір вогнища", "Blorpy Hearth Kit"
# name -> (file, the fix, what it was before, the step that must fail then)
MUTANTS = {
    "camp spell": ("Words.lua", '{ "Zone", "Npc", "Item", "Spell" }, { "Item", "Spell" }',
                   '{ "Zone", "Npc", "Item" }, { "Item", "Spell" }', "a camping object's name"),
    "player line": ("Glue.lua", "function(s) return NetTip(s) or Recipe(s) or Owner(s) or Tag(s) end",
                    "function(s) return Recipe(s) or Owner(s) or Tag(s) end", "tooltip: its player line"),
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


def run(check, F, C, en, E, fill, ours, same, tip):
    for i, (line, uk) in enumerate(NET):
        tip(f"its player line {i + 1}: each profession the glossary's word, its skill kept", line, uk)
    for i, line in enumerate(NET_EN):
        tip(f"its player line, an unknown or odd part {i + 1}: whole English", line, "")
    C.names(lua_str(CAMP), lua_str(CAMP_UK), lua_str("Spell"))
    ours("a camping object's name (UALL Forever: a spell only)", CAMP, CAMP_UK)
    same("a camping object's name no source has", NO_CAMP)
