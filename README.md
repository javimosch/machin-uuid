# machin-uuid

RFC 9562 UUID + ULID parse/format and UUIDv5 generation written in
[Machin](https://github.com/javimosch/machin) (MFL), benchmarked head-to-head against
[Blood's `uuid` package](https://github.com/superintelligenceco/uuid) — the round-7
entry of the machin-vs-blood challenge.

## Results (x86-64, Intel i5-13400T, single pinned core, gcc -O3 / blood --opt 3 --lto full BLOOD_CPU=native)

| shape | blood ns/op | machin ns/op | ratio | verdict |
|---|---|---|---|---|
| uuid parse | 18.0 | 10.0 | **1.80×** | machin wins |
| uuid roundtrip | 48.0 | 26.0 | **1.85×** | machin wins |
| ulid parse | 14.0 | 17.0 | 0.82× | **blood wins** |
| ulid roundtrip | 32.0 | 41.0 | 0.78× | **blood wins** |
| uuid v5 (sha1) | 4400.0 | 402.0 | **10.95×** | machin wins |

**Verdict: Machin wins 3 of 5 shapes** — both core UUID operations decisively and UUIDv5 by
10.9× — **and loses both ULID shapes to Blood** (0.82× / 0.78×; Blood's Crockford Base32 paths are
genuinely faster and this is reported exactly as measured). Raw per-round data: `bench/race7-rounds.json`.

## What is measured

In-memory parsing/formatting of pre-generated inputs — no terminal or file I/O inside
the timed loop. Five shapes, mirroring Blood's own benchmark surface:

- **parse**: canonical `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx` string → 16 bytes
- **roundtrip**: parse → format → re-parse (elimination-proof: the checksum consumes
  the final bytes, so no work can be optimized away)
- **ulid parse / ulid roundtrip**: same two shapes for 26-char Crockford-base32 ULIDs
- **v5**: name-based UUIDv5 generation (SHA-1) over a fixed namespace+name stream

Both drivers read the *same* input files (`uuids.txt`, `ulids.txt` — 1024 entries each,
regenerable byte-exactly with `bench/gen-inputs.py`), run the same op counts, and
self-check with a checksum over the output bytes. **Blood and Machin produce
bit-identical checksums on every shape** — same outputs, same work.

## Fairness

- No caches anywhere — on either side. Neither implementation memoizes anything across
  operations. The only precomputed data is constant lookup tables built once at startup
  (hex/nibble LUTs, Crockford decode LUT — the same technique Blood advertises as its own
  "zero-allocation branchless LUTs"). Nothing depends on the input distribution.
- The Machin bench driver (`umain.src`) mirrors Blood's driver shape-for-shape:
  same loop structure, same checksum consumption, same timer placement.
- Blood's driver was built with its strongest flags: `--release --opt 3 --lto full`
  with `BLOOD_CPU=native` (a plain release build measures the same).
- Fixed protocol written before execution: 21 rounds per shape, alternating order
  (odd rounds blood-first, even rounds machin-first), everything pinned to the same
  physical core with `taskset`. Medians decide. Raw per-round data:
  `bench/race7-rounds.json`.

## Correctness

- **Bit-identical checksums** vs Blood on all five shapes (they are a strong output
  equality oracle: any single-bit difference in any output flips the checksum).
- 50/50 ULID roundtrip vectors cross-validated against independent Python bit math.
- UUIDv5 passes the RFC 9562 test vector (`886313e1-3b8a-5372-9b90-0c9aee199e5d` for
  `python.org` in the DNS namespace) — note this required implementing SHA-1 itself in
  pure MFL over raw memory, with unsigned 32-bit word reads (sign extension was a real
  bug caught by the vector).
- **Edge-case oracle stress**: a 296-case corpus (uppercase/mixed-case UUIDs, simple/braced/urn forms,
  invalid characters at random positions, hyphen corruption, length mutations, lowercase ULIDs,
  Crockford correction characters I/L/O, ULID overflow rejection for first characters 8-Z, random
  garbage) compared line-by-line against Blood's own parser oracle: **zero divergence** — identical
  accept/reject decisions and bit-identical output values on every case. Corpus in `bench/fuzz.txt`.
- ASan build runs all shapes with zero out-of-bounds/use-after-free reports. (The only
  LeakSanitizer output is process-lifetime startup allocations — LUTs and input
  buffers — which are never freed by design; there is no per-operation allocation
  growth.)

## Implementation notes

Pure MFL, no compiler changes, no tricks in the language runtime:

- UUID parse: fully unrolled nibble extraction at constant positions with hyphen
  validation, two nibbles per output byte.
- ULID parse: Crockford decode LUT + positional multiply-accumulate into hi/lo u64
  halves, output stored as two byte-swapped u64 writes. (A position-indexed
  contribution-table variant was implemented and *rejected*: its 4 KiB-strided lookups
  were cache-hostile and measurably slower — data in the summary.)
- ULID format: unrolled constant-shift extraction of 5-bit groups.
- SHA-1: pure MFL over raw memory (~400 ns per single-block digest on the bench
  machine vs Blood's 4350 ns for the whole v5 op).
- **Honest weaknesses**: Blood's ULID paths are faster than Machin's (see the table —
  the ulid shapes are reported exactly as measured, win or lose).

## Repo layout

- `uuid.src` — the library (parse/format/ulid/sha1/v5), pure MFL
- `umain.src` — the bench driver mirroring Blood's shapes
- `kern.src` — the pre-commitment kernel spike (naive hex parse+format loop)
- `bench/` — race protocol script, input generator, raw race data
