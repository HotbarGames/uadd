-- Made by tools/make_alf_text.py build from AtlasLoot Forever v1.7.4. Do not edit: change the review files
-- (local/alf/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of the English as shown: an AL key or a literal text of the code).
-- S: what each slot of a template holds, in order: v value, f free (kept as it is), t our text.
local _, ns = ...
local T = ns.ALF or {}; ns.ALF = T
local S = ns.SORT or {}; ns.SORT = S
