# Memory of the tests (lesson 112)

- `UADD_SLOTS`: how many test processes work at once on this PC, all pools and all sessions together (default: the
  CPU count; `tools/slots.py`). A smaller number is slower and uses less memory; `0`: each pool's own limit only.

One game with Questie is about 120 MB of Lua. A job should hold one game at a time:
- build the next `Client` or bench only after the last one is let go (`c = None` before `c = Client(...)`: Python
  makes the new one first, so without it both are in memory); keep the answers, not the games;
- a function given to Lua must not hold the Lua state (`self.lua`, a closure with `lua` in it): Python cannot see
  that loop. The next `Client` frees games nothing else uses (`loader.sweep`), `loader.games()` counts those alive;
- keep big per-token or per-line data in arrays (`tools/scan_lua.py`), not in a tuple or set each.
`python3 -m unittest tools.test_harness_memory tools.test_slots` checks the first two and the limit.
