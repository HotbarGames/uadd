-- Made by tools/make_dbm_text.py build from Deadly Boss Mods 12.1.26. Do not edit: change the review files
-- (local/dbm/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of the text as DBM draws it; $spell:%s and >%s< read as %s).
-- S: what each slot of a template holds, in order: v value, f free (kept as it is), n game name, t our text.
local _, ns = ...
local T = ns.DBM or {}; ns.DBM = T
local S = ns.SORT or {}; ns.SORT = S
