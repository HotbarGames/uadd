-- Made by tools/make_wff_text.py build from WoW Forever Fitness 1.3.0. Do not edit: change the review files
-- (local/wff/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a
-- template holds, in order: v value, f free (kept as it is), n game name, t our text.
local _, ns = ...
local T = ns.WFF or {}; ns.WFF = T
local S = ns.SORT or {}; ns.SORT = S
