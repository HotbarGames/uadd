-- Made by tools/make_bgt_text.py build from Baganator 874. Do not edit: change the review files
-- (local/bgt/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a
-- template holds, in order: v value, f free (kept as it is), n game name, t our text.
local _, ns = ...
local T = ns.BGT or {}; ns.BGT = T
local S = ns.SORT or {}; ns.SORT = S
