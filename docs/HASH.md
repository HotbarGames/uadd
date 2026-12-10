# UADD/Hash.lua: texts by hash

Finding another addon's English on screen without keeping its English. Most addons we translate are
All Rights Reserved, so our data may not hold their texts. It holds a hash of each English text (djb2,
32 bits: the same as `tools/hashtext.py`) and our Ukrainian.

- `UADD.Hash(s)`: 8 hex digits (`"00001505"` for `""`). UADD_DungeonJournal's prose keys are these too.
- `UADD.TextIndex(data)`: an index over a table that `tools/hashtext.py` writes:
  - `data.exact = { ["<bytes>:<hash>"] = Ukrainian }`: `"14:1f2e3d4c"`, the length comes first.
  - `data.templates = { { id = .., len = { .. }, hash = { .. }, kinds = { .. }, uk = { .. } }, .. }`.

  A template is an English text with slots (`%s`, `%d`, `%.1f`, `%02x`, `%1$s`, `##NAME##`, `[KEY:..]`).
  Of its English only the literal pieces around the slots are kept, each as its length and hash: a
  template with N slots has N + 1 pieces (some may be empty). `kinds[i]` says what slot i may hold.
  `uk` is our Ukrainian as pieces: a string is text, a number k is slot k's value (any order).
- `index:Exact(s)` -> Ukrainian or nil. A length no text has is never hashed.
- `index:Match(s [, after])` -> id, captures, rank: the template `s` was filled in from, and what each
  slot holds. When several fit, the one with the most literal bytes wins (rank 1 is the best; a tie goes
  to the earlier one in `data.templates`), like the modules' "longest English first". `after`: only
  templates ranked below that one (the next best, when Fill said no).
- `index:Fill(id, captures [, fn])` -> Ukrainian or nil. `fn(k, value, template)` may return a new value
  for slot k (a translated `%s`), nil to keep it, or false: this template does not fit.
- `index:Text(s [, fn])` -> Exact, else the best Match whose Fill works (then also its id).

Slot kinds: `s` any text, `l` one line, `d` a whole number ("-1,234"), `f` a number with a point too,
`x` hex digits, `x2` two hex digits (a colour byte), `t` a `|T..|t` picture (DialogueUI's `[KEY:..]`).

A secret string (`UADD.Plain` says no) gives nil everywhere.

## Speed

These run in SetText and tooltip hooks, where one line passes the indexes of many modules in turn.

- Match hashes the text once, keeping the hash of every prefix. The next Match of the same text, by any
  index, keeps them too. The hash of the text's last L bytes is kept the same way, and needs no 64-bit
  multiply.
- It tries only the templates whose first piece (or last piece, for a template that starts with a slot)
  has a length and hash the text has.
- A middle piece is looked for at each place it could start. Its hash is rolled on from the place
  before (a few sums, no 64-bit multiply), and the full check runs only where the hash fits.
- The last text hashed and its hash are kept, for `Exact` and `UADD.Hash` of the same text. Its prefix
  hashes are kept on the way, so `Exact` then `Match` of one text walk it once.
- Key pieces (`UADD/HashKeys.lua`, lesson 84). Each template with a middle piece keeps one of them as its
  key: of 3 bytes or more when it has one, of the length most middle pieces share. For a text, the hashes
  of all its windows of that length are made once, for every index. A template whose key hash is not
  among them is never tried. This is the compare Try makes itself, so the answers stay the same. It cut
  the cold tooltip in the load bench from about 906k steps to 646k.
- A miss makes no tables and no strings; a hit makes one table and a string per slot. The key pieces'
  tables are used again for each text; one that has seen 4096 new windows is dropped.
