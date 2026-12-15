-- Made by tools/make_fcr_text.py build from FitCraft 1.5.41. Do not edit: change the review files
-- (local/fcr/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one text: a literal, a line glued with .., or an exercise name).
-- S: what each slot of a template holds, in order: v value, f free (kept as it is), n game name, t our text.
-- {one|few|many} after a number: its plural form (UADD/Plural.lua, U.Plural).
local _, ns = ...
local T = ns.FCR or {}; ns.FCR = T
local S = ns.SORT or {}; ns.SORT = S
