"""The `## Key: value` fields of a .toc, read from the file when asked for.

QuestieDB keeps its database in them: 134,753 fields, 18 MB. As a dict that was 50 MB in every process that starts a
game with Questie, and a game asks for a few hundred of them. Here a field costs 16 bytes: its name's hash and its
place in the file, which stays on disk (a memory map: the processes share its pages, and the system may drop them).

Test: python3 -m unittest tools.test_harness_memory
"""
import array
import bisect
import copy
import mmap

BOM = b"\xef\xbb\xbf"


class Fields:
    """.get(key, default), .get_any_case(key) (the client's GetAddOnMetadata ignores case) and .files, the TOC's
    list of files. Text is latin-1, as in loader.py. A field written twice keeps the last value, as in a dict.
    .own_copy(): the same file with fields of its own to set, `f[key] = value`, that no other copy sees."""

    def __init__(self, path):
        self.files, self.set, found = [], {}, []
        with open(path, "rb") as f:
            for at, line in _lines(f):
                if line.startswith(b"##"):
                    key, sep, _ = line[2:].partition(b":")
                    if sep:
                        found.append((_hash(key.decode("latin-1").strip()), at))
                elif line and not line.startswith(b"#"):
                    self.files.append(line.decode("latin-1").strip())
            f.seek(0, 2)
            self.map = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ) if f.tell() else b""
        found.sort()
        self.hashes = array.array("q", [h for h, _ in found])
        self.places = array.array("q", [at for _, at in found])

    def own_copy(self):
        c = copy.copy(self)
        c.set = {}
        return c

    def __setitem__(self, key, value):
        self.set[key] = value

    def _find(self, key, same):
        for k, v in self.set.items():
            if same(k):
                return v
        h, best = _hash(key), None
        i = bisect.bisect_left(self.hashes, h)
        while i < len(self.hashes) and self.hashes[i] == h:      # in file order: the last one that fits wins
            end = self.map.find(b"\n", self.places[i])
            line = self.map[self.places[i]:end if end >= 0 else len(self.map)]
            name, _, value = line[2:].decode("latin-1").partition(":")
            if same(name.strip()):
                best = value.strip()
            i += 1
        return best

    def get(self, key, default=None):
        v = self._find(key, lambda name: name == key)
        return default if v is None else v

    def get_any_case(self, key):
        return self._find(key, lambda name: name.lower() == key.lower())


def _hash(key):
    return hash(key.lower())


def _lines(f):
    """(place of its first byte, the line without its end) of each line; the BOM is not part of the first."""
    at = 0
    for raw in f:
        skip = len(BOM) if at == 0 and raw.startswith(BOM) else 0
        yield at + skip, raw[skip:].rstrip(b"\r\n \t")
        at += len(raw)
