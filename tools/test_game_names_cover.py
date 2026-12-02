"""Every module that shows game names has a reader in tools/test_game_names.py (docs/LESSONS8.md, lesson 9 again).

test_game_names.py reads only the modules in MODULES (tools/game_names_src.py). A new module whose data held game
names of our own (Shortest Path Forever, batches 02-04) was never read: only the review caught them. So each module
in SHOWS (tools/test_uall_routes.py: modules that show game names) must be in MODULES, or in OLD.

python3 -m unittest tools.test_game_names_cover
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from game_names_src import MODULES  # noqa: E402
from test_uall_routes import SHOWS  # noqa: E402

# Modules in SHOWS that had no reader when this check came (2026-12-03). Take one out when its reader is added to
# MODULES; no new names go in: a new module that shows game names gets a reader.
OLD = frozenset({
    "UADD_Auctionator", "UADD_Bagnon", "UADD_DeleteCheapestItem", "UADD_GearQuestForever", "UADD_LeatrixMaps",
    "UADD_LootTriage", "UADD_OneForAll", "UADD_OpenMap", "UADD_Pawn", "UADD_RareScanner", "UADD_RoadToSixty",
    "UADD_Scrap", "UADD_WaypointUI", "UADD_WhatTheWhisper",
})


def unread(shows, modules, old=OLD):
    """Modules that show game names (`shows`) but that no reader in `modules` reads and `old` does not excuse."""
    return sorted(set(shows) - set(modules) - set(old))


class Coverage(unittest.TestCase):

    def test_every_shows_module_is_read(self):
        self.assertEqual(unread(SHOWS, MODULES), [], "these show game names but test_game_names reads none of "
                                                     "their data: add a reader to MODULES in tools/game_names_src.py")

    def test_old_only_shrinks(self):
        self.assertEqual(sorted(OLD & set(MODULES)), [], "has a reader now: take it out of OLD")
        self.assertEqual(sorted(OLD - set(SHOWS)), [], "not in SHOWS: take it out of OLD")

    def test_a_module_without_reader_fails(self):
        self.assertEqual(unread(set(SHOWS) | {"UADD_New"}, MODULES), ["UADD_New"])


if __name__ == "__main__":
    unittest.main()
