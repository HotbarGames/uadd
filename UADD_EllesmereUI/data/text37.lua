-- Made by tools/make_eui_text.py build from EllesmereUI 10.0.8. Do not edit: change the review files
-- (local/eui/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a
-- template holds, in order: v value, f free (kept as it is), n game name, t our text.
local _, ns = ...
local T = ns.EUI or {}; ns.EUI = T
local S = ns.SORT or {}; ns.SORT = S
