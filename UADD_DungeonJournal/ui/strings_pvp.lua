-- UADD: Ukrainian for the rest of the PvP page and one dungeon note of ForeverDungeonJournal 2.1.7
-- (Systems/PvP*.lua) and one Razorfen Downs note. Same rules as ui/strings.lua; tools/test_dj_strings.py checks it.
-- The other 2.1.7 texts are in ui/strings_systems.lua. Merged into ns.uiStrings.
-- Left English on purpose: PVP_LEGACY_TEXT (its %s is a quest title that comes in English, so the line
-- would be half English), RFD_KILL_MALCIN (the whole line is an NPC's name; it needs an NPC route, not a
-- written name, docs/LESSONS.md lesson 9).
-- "Premier" is UALL Forever's «Добірні» (its Premier items); «Очки спадщини» is ours (2026-11-29, glossary).
-- Not here: keys the journal never shows in our language (PVP_STANDING_NOW, PVP_ARENA_TEXT, PVP_Q_INSIGNIA).
-- Names that stand in plain text come from ClassicUA (UALL Forever where it has no word).
local _, ns = ...
local S = {
    -- Dungeon notes
    RFD_MALCIN_PLACES = "Він може бути в різних місцях цієї місцевості",

    -- The PvP page
    PVP_NONE_YET = "Для вашого рівня ще немає поля бою: перше відкривається на 10 рівні.\nУвімкніть у налаштуваннях «Показувати всі поля бою», щоб побачити всі.",
    PVP_HONOR_TITLE = "Честь і ранги",
    PVP_CHOOSE_ONE = "Виберіть одну нагороду за завдання 58 рівня",
    PVP_FROM_QUEST = "За завдання зі статусом «Возвеличений»",
    PVP_HONOR_META = "Добірне спорядження і нагороди за ранги",
    PVP_PREMIER = "Добірне спорядження",
    PVP_LEGACY = "Очки спадщини",
    PVP_FIELD_TEXT = "Віззік Пилошип в Пристроблях, рівень 60. Перші три тижні дають по 300 Честі й 500 очок рангу; тижні 4, 7 і 10 ще й по 1 очку спадщини. Пропущені тижні лишаються відкритими, щоб надолужити.",
    PVP_HONOR = "Честь",
    PVP_COST = "%s Честі + %d %s",
    PVP_COST_HONOR = "%s Честі",
    PVP_PREMIER_TEXT = "Рідкісні речі 55 рівня за Честь і відзнаки полів бою; ранг ПвП не потрібен. На 60 рівні відповідна печатка перетворює річ на епічну версію (праворуч).",
    PVP_SEAL_LINE = "Ранг %d: %s + %s Честі",
    PVP_UPGRADE_WITH = "Створюється з %s і рідкісної речі.",
    PVP_MARKS = "Відзнаки честі",
    PVP_MARKS_TEXT = "Перемога на полі бою дає 3 відзнаки, поразка — 1. Відзнаки йдуть на частину спорядження за Честь і здаються в ПвП-завданнях; одне з них забирає по 3 відзнаки з кожного з чотирьох полів бою.",
}
if ns then
    local all = ns.uiStrings or {}
    for k, v in pairs(S) do all[k] = v end
    ns.uiStrings = all
end
return S
