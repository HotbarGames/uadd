-- Made by tools/make_mc_text.py build from Mastercraft 2.4.9. Do not edit: change the review files
-- (local/mastercraft/NN.txt) and build again. No English here: only hashes of it (UADD/Hash.lua) and
-- our Ukrainian. sort: what each slot holds, v value, f free name, n game name, t our text, b blank.
local _, ns = ...
local G = UADD and UADD.Glossary and UADD.Glossary.Text or function() return nil end
local M = ns.MC or { exact = {}, templates = {} }
ns.MC = M
local E, T = M.exact, M.templates
T[#T + 1] = { id = "9:79a5f43b", len = { 7, 0 }, hash = { "56db0292", "00001505" }, kinds = { "d" }, uk = { "Стежити x", 1 }, sort = { "v" } }
T[#T + 1] = { id = "9:861536d4", len = { 0, 7 }, hash = { "00001505", "a029535c" }, kinds = { "s" }, uk = { 1, " вимкнено" }, sort = { "f" } }
T[#T + 1] = { id = "9:861537a4", len = { 0, 7 }, hash = { "00001505", "a029542c" }, kinds = { "s" }, uk = { 1, " увімкнено." }, sort = { "f" } }
T[#T + 1] = { id = "9:94b48e0c", len = { 7, 0 }, hash = { "9e9443d4", "00001505" }, kinds = { "s" }, uk = { "Готово: ", 1 }, sort = { "n" } }
T[#T + 1] = { id = "9:9bcbe438", len = { 6, 1 }, hash = { "1bebf044", "0002b5d0" }, kinds = { "d" }, uk = { "навичка ", 1, "+" }, sort = { "v" } }
T[#T + 1] = { id = "9:a04c3191", len = { 0, 7 }, hash = { "00001505", "923bc748" }, kinds = { "d" }, uk = { "Виробів: ", 1 }, sort = { "v" } }
T[#T + 1] = { id = "9:ad4a4e6c", len = { 0, 7 }, hash = { "00001505", "c75e6af4" }, kinds = { "s" }, uk = { 1, ": готово" }, sort = { "n" } }
T[#T + 1] = { id = "9:b2047aca", len = { 7, 0 }, hash = { "71789961", "00001505" }, kinds = { "d" }, uk = { "ваших: ", 1 }, sort = { "v" } }
T[#T + 1] = { id = "9:bc07cb33", len = { 0, 7 }, hash = { "00001505", "adf760ea" }, kinds = { "d" }, uk = { 1, " у мережі" }, sort = { "v" } }
T[#T + 1] = { id = "9:bc4a396a", len = { 0, 7 }, hash = { "00001505", "ae39cf21" }, kinds = { "d" }, uk = { 1, " помаранчевих" }, sort = { "v" } }
T[#T + 1] = { id = "9:c4003172", len = { 4, 1, 0 }, hash = { "7c9a4c73", "0002b5d2", "00001505" }, kinds = { "d", "d" }, uk = { "рів. ", 1, "-", 2 }, sort = { "v", "v" } }
T[#T + 1] = { id = "9:ce6ea5ea", len = { 1, 6 }, hash = { "0002b623", "57ae01a3" }, kinds = { "d" }, uk = { "~", 1, " {прихильність|прихильності|прихильностей}" }, sort = { "v" } }
T[#T + 1] = { id = "9:d2b891ea", len = { 0, 7 }, hash = { "00001505", "c4a827a1" }, kinds = { "d" }, uk = { 1, " жовтих" }, sort = { "v" } }
T[#T + 1] = { id = "9:f30f8372", len = { 7, 0 }, hash = { "26c6a7ba", "00001505" }, kinds = { "s" }, uk = { "Де: ", 1 }, sort = { "n" } }
T[#T + 1] = { id = "9:f465b4e7", len = { 0, 7 }, hash = { "00001505", "0e79d16f" }, kinds = { "s" }, uk = { 1, " - сумки" }, sort = { "n" } }
T[#T + 1] = { id = "9:f465b5c6", len = { 0, 7 }, hash = { "00001505", "0e79d24e" }, kinds = { "s" }, uk = { 1, " - банк" }, sort = { "n" } }
T[#T + 1] = { id = "9:f63f2a06", len = { 7, 0 }, hash = { "6af3994e", "00001505" }, kinds = { "s" }, uk = { "Потребує: ", 1 }, sort = { "t" } }
T[#T + 1] = { id = "9:f9138dca", len = { 0, 7 }, hash = { "00001505", "1327aa52" }, kinds = { "s" }, uk = { 1, " / год" }, sort = { "v" } }
T[#T + 1] = { id = "9:f99cf07d", len = { 6, 1 }, hash = { "c081e377", "0002b5d3" }, kinds = { "s" }, uk = { "Вивчіть ", 1, "." }, sort = { "n" } }
