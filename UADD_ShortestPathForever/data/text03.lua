-- Made by tools/make_spf_text.py build from Shortest Path Forever 1.62.0. Do not edit: change the review files
-- (local/spf/review_NN.txt) and build again. Only hashes and our Ukrainian.
-- T: key = Ukrainian (Code.<hash>: UADD.Hash of one string literal of its code). S: what each slot of a
-- template holds, in order: v value, f free (kept as it is), n game name, t our text.
local _, ns = ...
local T = ns.SPF or {}; ns.SPF = T
local S = ns.SORT or {}; ns.SORT = S
T["Code.4ccb1894"] = "Впорядковує зупинки за орієнтовним часом дороги. Порядок можна змінити."
T["Code.83ea4fa7"] = "Додати точку з карти"
T["Code.005975aa"] = "Вгору"
T["Code.7c84413d"] = "Вниз"
T["Code.ce876053"] = "Прибрати"
T["Code.0cf85d6c"] = "Очистити"
T["Code.0cf88a3b"] = "Закрити"
T["Code.980378d6"] = "Подорож не вдалося почати."
T["Code.15df9200"] = "Зупинка %d з %d."
S["Code.15df9200"] = "vv"
T["Code.b3929a10"] = "Ваш порядок"
T["Code.e362050b"] = "Порядок за орієнтовним часом дороги"
T["Code.41eccc89"] = "немає зони з назвою %s."
S["Code.41eccc89"] = "f"
T["Code.ad350b26"] = "немає карти %s."
S["Code.ad350b26"] = "f"
T["Code.27de2db6"] = "/way [зона] x y [назва], де x і y від 0 до 100."
T["Code.166f08e9"] = "/way reset all, away, <зона> або not <зона>"
T["Code.c656105b"] = "Точка FojjiCore"
T["Code.5a6679f0"] = "Поставлено через /way FojjiCore."
T["Code.0b8826f8"] = "Угорі"
T["Code.a9edb65a"] = "Унизу"
T["Code.f36dd7d7"] = "західний підйомник"
T["Code.7ffa253f"] = "північний підйомник"
T["Code.11a69241"] = "східний підйомник"
T["Code.58f47987"] = "південний підйомник"
T["Code.32abbaec"] = "%s, підйомник"
S["Code.32abbaec"] = "n"
T["Code.d4c71b79"] = "західний підйомник на риштуванні"
T["Code.d2332bb0"] = "Рівень 3"
T["Code.d2332baf"] = "Рівень 2"
T["Code.cbd12d23"] = "східний підйомник на риштуванні"
