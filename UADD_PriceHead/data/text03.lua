-- Made by tools/make_ph_text.py build from PriceHead 0.32.0. Do not edit: change the review files
-- (local/ph/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal, or of a line its code glues). S: what each
-- slot of a template holds, in order: v value, n item names, t our text.
local _, ns = ...
local T = ns.PH or {}; ns.PH = T
local S = ns.SORT or {}; ns.SORT = S
