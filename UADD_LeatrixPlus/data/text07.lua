-- Made by tools/make_lp_text.py build from Leatrix Plus 1.60.41. Do not edit: change the review files
-- (local/lp/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a
-- template holds, in order: v value, f free (kept as it is), n game name, t our text.
local _, ns = ...
local T = ns.LP or {}; ns.LP = T
local S = ns.SORT or {}; ns.SORT = S
