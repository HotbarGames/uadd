-- Made by tools/make_spf_text.py build from Shortest Path Forever 1.51.5. Do not edit: change the review files
-- (local/spf/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a
-- template holds, in order: v value, f free (kept as it is), n game name, t our text.
local _, ns = ...
local T = ns.SPF or {}; ns.SPF = T
local S = ns.SORT or {}; ns.SORT = S
