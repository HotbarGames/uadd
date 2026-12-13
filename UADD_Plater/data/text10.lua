-- Made by tools/make_pl_text.py build from Plater Plater-v664-Forever. Do not edit: change the review files
-- (local/pl/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a
-- template holds, in order: v value, f free (kept as it is), n game name, t our text.
local _, ns = ...
local T = ns.PL or {}; ns.PL = T
local S = ns.SORT or {}; ns.SORT = S
