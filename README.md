# gracefoReading — GRACE-FO Level-1B ASCII reading toolbox for MATLAB

Version 1.7.0 — 2026-11-29 — MIT license — requires MATLAB R2020b+
Developed with Claude Sonnet 5 (Anthropic).

Reads any GRACE-FO Level-1B RL04 ASCII product (ACT1B/ACC1B, SCA1B,
KBR1B, LRI1B, GNV1B, THR1B, MAS1B, ...) into a common layout:

```matlab
setupGraceFOReading                 % path + savepath + docs + test data + reference days
[time, obs, aux] = gracefoReading.readL1b('ACT1B_2020-01-01_C_04.txt');
% time : [N x 2]  integer MJD | seconds of day   (or datetime, on request)
% obs  : [N x M]  observation columns, names in aux.obsNames
% aux  : struct   flags, char columns, units, header, provenance
```

The reader is driven entirely by each file's own YAML header — no
per-product layouts are hard-coded. Validated against real PO.DAAC
RL04 files of 2020-01-01 (all seven products above).

## Features

- Split time tags (`time_intg`+`time_frac`) with **unit-aware**
  fractional scaling (microseconds in real THR1B/MAS1B files)
- Bit-string flags (`qualflg`, `prod_flag`) preserved as raw bit
  patterns **and** decoded logical bit matrices
- `prod_flag` variable-length records (MAS1B): absent values → NaN
- `'TimeRange'`, `'TimeFormat'` (`"mjd"`/`"datetime"`),
  `'ApplyQualityFlags'` options
- Strict row-integrity check with exact line numbers; gzip input
- `'TimeFormat'` `"gpsns"`: exact int64 GPS-nanosecond time (lossless
  handoff to int64-nanosecond pipelines); `'QualityBitMask'` for
  selective flag filtering; `'CacheDir'` for content-hashed parse
  caching (re-reads load instead of parse)
- `gracefoReading.readL1bMulti` — safe multi-file concatenation with
  cross-file monotonicity check
- `gracefoReading.findL1bFiles` — archive search by product/date/
  satellite with missing-day report; `gracefoReading.findGaps` —
  gap/segment analysis
- `gracefoReading.verifyDataPool` — checks a local data pool against
  the checksums its sources published (the MD5 lists of the L1B day
  archives, SHA-256 manifests recorded beside the data), reporting per
  file OK / MISMATCH / MISSING / UNLISTED with the manifest that made
  the claim
- `gracefoReading.decodeQualFlags` — flag meanings from the file's own header
- `gracefoReading.checkQuaternionNorm` — SCA1B sanity check
- `gracefoReading.writeGroopsInstrument` / `readGroopsInstrument` —
  GROOPS ASCII export and import
- **Classic GRACE (2002–2017)**: auto-detected key-value headers, and
  the header's own `FILE FORMAT` record decides the variant.
  **Binary** `.dat` products (ACC1B, SCA1B, GNV1B, KBR1B, THR1B,
  MAS1B, MAG1B, AHK1B) are read from layouts *measured* on real files
  and each checked against a physical quantity it must reproduce —
  release 02 for all eight, and release 03 for the two products RL03
  publishes — these do not warn. AHK1B's `prod_flag` is four bytes
  and its conditional columns carry five different types; both come
  from the layout, never from the first column seen. The **ASCII**
  variant no longer warns either: its column order and rendering are
  *measured* against the producer's own converter, and they are not
  simply the binary order — MAG1B prints `GRACE_id` before `time_ref`,
  and AHK1B writes `status` as a bit string. `'ColumnNames'` overrides
  the layout, and *that* still warns, because those names are the
  caller's claim about the file
- `gracefoReading.readEventList` — the official TN-01 sequence-of-events
  and TN-01a spacecraft-events lists as an event table with provenance
  (line number, source, and the operators' text kept verbatim)
- `gracefoReading.version` — programmatic version checks

## Installation and the data pool

`setupGraceFOReading` does the whole installation (the astrobayer data-pool
convention, `docs/DATA_POOL.md`): it puts the toolbox on the path and saves it,
registers the documentation, and checks the data pool. **It downloads nothing**
(2.0.0): you download the data and place them in the pool. For every product the
toolbox reads it prints `[ok]` when it is there, and for each missing one where to
download it, which files, what to do with them and the folder below the pool where
they go. Without a pool it prints how to set `DATAPOOL`. Missing data never make it
fail.

```matlab
setupGraceFOReading('DataPool', "E:\DATAPOOL")   % first time: name the pool once
setupGraceFOReading('Save', false)                % this session only
```

```
Data (pool E:\DATAPOOL)
  [ok]      GRACE-FO Level-1B RL04, one day per folder   E:\DATAPOOL\GRACEFO\L1B\RL04\
  [missing] AEI alternative LRI1B v52, one month per folder
            from  https://data.uni-hannover.de/dataset/aei-lri1b-v52
            file  AEI-LRI1B_v52_<yyyy>_q<n>.zip
            then  unzip, unpack the month's AEI-LRI1B_v52_<yyyy-mm>.tgz into the month folder, delete both archives
            to    E:\DATAPOOL\GRACEFO\LRI1B\AEI_v52\<yyyy-mm>\
```

The pool is the `DataPool` argument, else the environment variable `DATAPOOL`, else
the preference `astrobayer/dataPool` (written by any astrobayer setup given
`DataPool`); `READING_DATA_POOL` is read through 2.0.0, with a warning
(`gracefoReading.dataPool`). gracefoReading documents the Level-1 day folders, the
ITSG kinematic orbits and the AEI LRI1B v52 months; `docs/DATA_POOL.md` section 6
is the table the setup prints. The download functions of 1.x (`fetchL1b`,
`fetchKinematicOrbit`, `fetchAeiLri1b`) and the setup options `TestData`, `Fetch`
and `Downloader` were removed in 2.0.0.

## Verify the installation

```matlab
addpath('ci'); results = runCI();   table(results)     % the fast tier
```

The fast tier reads only the files committed in `tests/realdata/`: whole small
products and excerpts of the large ones (`tests/realdata/README.md` lists each one's
source, licence, the original's SHA-256 and the cut; `tests/data/make_excerpts.m`
cuts them). It never reads the pool or the network. The full published days are
read by the realdata tier, `tests/testRealDataFull.m` (tag `realdata`), from the
pool, and skip what is absent:

```matlab
results = runCI('Tier', "realdata", 'Coverage', false);
```

## Documentation

- `doc gracefoReading.readL1b` — MATLAB-style HTML reference pages
  (also directly in `html/`)
- `doc/gracefoReading_UserManual.pdf` — full manual
- Both are generated from **one** source, `docsrc/functionSpecs.json`
  (`python3 docsrc/generate_docs.py`), and cross-checked against the
  code by `tests/testDocConsistency.m`.
- HTML pages live in `html/` at the toolbox root (referenced by
  `info.xml` for the doc browser).

## Layout

```
setupGraceFOReading.m    installation: path + savepath, docs, test data, reference days (docs/DATA_POOL.md)
                         (tests/ stays off the path)
ci/runCI.m               CI entry point: all suites + JUnit/coverage reports
docs/CI_SETUP.md         runner setup, licensing, troubleshooting
docs/DATA_POOL.md        the data-pool convention and this toolbox's products
doc/                     gracefoReading_Guide.pdf (user guide + API reference)
+gracefoReading/         namespace package (public API + internal helpers)
html/                    generated HTML documentation
tests/                   matlab.unittest suites (+ realdata/, python_reference/)
examples/                demoGracefoReading.m (executable tour)
docsrc/                  documentation single source + generator
buildfile.m              buildtool tasks: test / docs / check / release
.github/workflows/       CI: MATLAB suites on Linux + Windows
```

Distribution is via zip / git (no .mltbx by design — see HANDOVER.md).
