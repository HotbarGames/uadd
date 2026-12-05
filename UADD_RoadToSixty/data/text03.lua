-- Made by tools/make_rts_text.py build from Road to Sixty 1.23.1. Do not edit: change the review files
-- (local/rts/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of Road to Sixty's code). S: what each
-- slot of a template holds, in order: v value, f free (kept as it is), n game name, t our text.
local _, ns = ...
local T = ns.RTS or {}; ns.RTS = T
local S = ns.SORT or {}; ns.SORT = S
T["Code.6ce3228a"] = "вперше зустрінуті"
T["Code.f0b4f06a"] = "у групі"
T["Code.82d45a90"] = "проходження підземель і рейдів"
T["Code.6fe20ec6"] = "раніше теж немає"
T["Code.768f0e10"] = "так само, як раніше"
T["Code.369ba4e2"] = "удар в ближньому бою"
T["Code.3e8e05f0"] = "%s вам від %s"
S["Code.3e8e05f0"] = "tf"
T["Code.7c9ddb5f"] = "надіслано"
T["Code.1ebb3eb9"] = "обміняно"
T["Code.c043b570"] = "Нещодавно"
T["Code.f829a219"] = "Натисніть на обличчя, щоб побачити гравця"
T["Code.7fef76a3"] = "У цей проміжок нічого з іншими гравцями. Раніше:"
T["Code.af690adf"] = "Поки нічого з іншими гравцями."
T["Code.57fb3d6d"] = "Підземелля"
T["Code.78a831cd"] = "увесь час"
T["Code.4d84c8c3"] = "Ще немає підземель, рейдів чи полів бою."
T["Code.5975e307"] = "Разом"
T["Code.7c8c06ed"] = "Проходження"
T["Code.2badff55"] = "Нові рівні"
T["Code.838d1e30"] = "зустрінуті раз"
T["Code.666f220b"] = "у ваших групах"
T["Code.d26d22f4"] = "їхній %d, ваш %d"
S["Code.d26d22f4"] = "vv"
T["Code.0ab4f926"] = "на %d рів. вище за вас, коли ви зустрілись."
S["Code.0ab4f926"] = "v"
T["Code.0b3243fd"] = "рівень "
T["Code.facfab9e"] = "удар в ближньому бою, рівень %s"
S["Code.facfab9e"] = "v"
