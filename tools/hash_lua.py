"""UADD/Hash.lua as the game loads it, for tests that load it in a bare Lua: HashTwins.lua first (the TOC order,
docs/LESSONS13.md lesson 92). Without it the Lua hashes a twin text ("No", "ON") by plain djb2 while
tools/hashtext.py keys it by U.HashAlt, and a parity test passes only while no case is a twin.

    import hash_lua
    hash_lua.load(lua)                  # HashTwins.lua, then Hash.lua
    hash_lua.load(lua, hash_src=src)    # the same with a changed Hash.lua (a mutant)

tools/test_hashtext.py checks that FILES keeps the TOC order and that every tool that names Hash.lua in its code
loads HashTwins.lua too (this helper, or "HashTwins.lua" before it in a file list).
"""
from pathlib import Path

CORE = Path(__file__).resolve().parent.parent / "UADD"
FILES = ("HashTwins.lua", "Hash.lua")       # UADD/UADD.toc order


def chunks(hash_src=None):
    """[(name, bytes)] in load order; hash_src (str or bytes) stands in for Hash.lua."""
    out = []
    for name in FILES:
        src = (CORE / name).read_bytes()
        if name == "Hash.lua" and hash_src is not None:
            src = hash_src.encode("utf-8") if isinstance(hash_src, str) else hash_src
        out.append((name, src))
    return out


def load(lua, hash_src=None):
    """Run the hash files in a lupa runtime (any encoding: the source goes in as bytes)."""
    for _name, src in chunks(hash_src):
        lua.execute(src)
