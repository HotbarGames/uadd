-- Made by tools/make_lm_text.py build from Leatrix Maps 1.60.39. Do not edit: change the review files
-- (local/lm/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a
-- template holds, in order: v value, f free (kept as it is), n game name, t our text.
local _, ns = ...
local T = ns.LM or {}; ns.LM = T
local S = ns.SORT or {}; ns.SORT = S
