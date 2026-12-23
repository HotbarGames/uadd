-- Made by tools/make_bw_text.py build from BigWigs v432.1. Do not edit: change the review files
-- (local/bw/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of the text as BigWigs draws it, a value of its locale tables).
-- S: what each slot of a template holds, in order: v value, f free (kept as it is), n game name, t our text.
local _, ns = ...
local T = ns.BW or {}; ns.BW = T
local S = ns.SORT or {}; ns.SORT = S
