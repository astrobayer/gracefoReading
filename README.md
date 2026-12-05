# gracefoReading — GRACE-FO Level-1B ASCII reading toolbox for MATLAB

Version 3.1.0 — 2026-12-05 — MIT license — requires MATLAB R2020b+
Developed by Matthias Weigelt with support of Anthropic Claude.

Reads any GRACE-FO Level-1B RL04 ASCII product (ACT1B/ACC1B, SCA1B,
KBR1B, LRI1B, GNV1B, THR1B, MAS1B, ...) into a common layout:

```matlab
setupGraceFOReading   % path + savepath + docs + data-pool report (downloads nothing)
f = fullfile(fileparts(which('setupGraceFOReading')), 'tests', 'realdata', ...
    'ACT1B_2020-01-01_C_04.txt');   % a file committed with the toolbox
[time, obs, aux] = gracefoReading.readL1b(f);
% time : [N x 2]  integer MJD | seconds of day   (or datetime, on request)
% obs  : [N x M]  observation columns, names in aux.obsNames
% aux  : struct   flags, char columns, units, header, provenance
```

The reader is driven entirely by each file's own YAML header — no
per-product layouts are hard-coded. Validated against real PO.DAAC
RL04 files of 2020-01-01 (all seven products above). Days in the data
pool are read with `gracefoReading.poolFiles` (below).

## Features

- Split time tags (`time_intg`+`time_frac`) with **unit-aware**
  fractional scaling (microseconds in real THR1B/MAS1B files)
- Bit-string flags (`qualflg`, `prod_flag`) preserved as raw bit
  patterns **and** decoded logical bit matrices
- `prod_flag` variable-length records (MAS1B): absent values → NaN
- `'TimeRange'`, `'TimeFormat'` (`"mjd"`/`"datetime"`/`"gpsns"`),
  `'ApplyQualityFlags'` options
- Strict row-integrity check with exact line numbers; gzip input
- `'TimeFormat'` `"gpsns"`: exact int64 GPS-nanosecond time (lossless
  handoff to int64-nanosecond pipelines); `'QualityBitMask'` for
  selective flag filtering; `'CacheDir'` for content-hashed parse
  caching (re-reads load instead of parse)
- `gracefoReading.readL1bMulti` — safe multi-file concatenation with
  cross-file monotonicity check
- `gracefoReading.findL1bFiles` — archive search by product/date/
  satellite with missing-day report, in loose files or in a folder of
  the archives as downloaded; `gracefoReading.findGaps` —
  gap/segment analysis
- `gracefoReading.poolFiles` — the files of a day of a product, taken
  from its archives in the pool as downloaded (GRACE-FO Level-1B and
  Level-1A, GRACE Level-1B, AEI LRI1B v54); extracts into the pool's
  cache on first use and reuses it
- `gracefoReading.verifyDataPool` — checks a local data pool against
  the checksums its sources published (the checksum list inside each
  Level-1 archive, SHA-256 manifests recorded beside the data),
  reporting per file OK / MISMATCH / MISSING / UNLISTED with the
  manifest that made the claim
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
- `gracefoReading.downloadL1b` / `downloadL1a` / `downloadItsg` — download the GRACE-FO
  Level-1 archives (ISDC) and the ITSG orbit products (TU Graz) into the pool, all or
  only what is new or changed

## Installation and the data pool

`setupGraceFOReading` does the whole installation (the astrobayer data-pool
convention, `docs/DATA_POOL.md`): it puts the toolbox on the path and saves it,
registers the documentation, and checks the data pool. **It downloads nothing**:
you download the data and place them in the pool (since 2.3.0 `downloadL1b` and
`downloadL1a` do that for the GRACE-FO Level-1 archives, below). For every product the
toolbox reads it prints `[ok]` when it is there, and for each missing one where to
download it, which files and the folder below the pool where they go, as they are:
nothing is unpacked or renamed (2.2.0); the readers open the archives themselves.
Without a pool it prints how to set `DATAPOOL`. Missing data never make it fail.

```matlab
setupGraceFOReading('DataPool', "E:\DATAPOOL")   % first time: name the pool once
setupGraceFOReading('Save', false)                % this session only
```

```
Data (pool E:\DATAPOOL)
  [ok]      GRACE-FO Level-1B RL04, one archive per day and set, as downloaded   E:\DATAPOOL\GRACEFO\L1B\RL04\2020\
  [missing] GRACE Level-1B RL02 (classic), one archive per day, as downloaded
            from  https://isdc-data.gfz.de/grace/Level-1B/JPL/INSTRUMENT/RL02/<yyyy>/
            file  grace_1B_<yyyy-mm-dd>_02.tar.gz
            to    E:\DATAPOOL\GRACE\L1B\JPL\RL02\<yyyy>\
```

Read a day from the pool's archives, and find a range of days:

```matlab
f = gracefoReading.poolFiles("GRACEFO-L1B", "2020-01-01", 'Pattern', "ACT1B_*_C_04.txt");
[t, acc, aux] = gracefoReading.readL1b(f);
files = gracefoReading.findL1bFiles(fullfile(gracefoReading.dataPool(), ...
    'GRACEFO', 'L1B', 'RL04', '2020'), "KBR1B", ...
    'DateRange', [datetime(2020,1,1) datetime(2020,1,7)]);
```

The pool is the `DataPool` argument, else the environment variable `DATAPOOL`, else
the preference `astrobayer/dataPool` (written by any astrobayer setup given
`DataPool`; `gracefoReading.dataPool`). The old name `READING_DATA_POOL` is not
read since 2.1.0. gracefoReading documents the Level-1 archives, the
ITSG kinematic orbits and the AEI LRI1B v54 months; `docs/DATA_POOL.md` section 6
is the table the setup prints. What the readers extract goes to
`<pool>/cache/gracefoReading/` and is safe to delete. Unpacked day folders of the
layout before 2.2.0 are not read: keep (or download again) the archives. The
download functions of 1.x (`fetchL1b`, `fetchKinematicOrbit`, `fetchAeiLri1b`) and
the setup options `TestData`, `Fetch` and `Downloader` were removed in 2.0.0; since
2.3.0 `downloadL1b` and `downloadL1a` download the GRACE-FO Level-1 archives (below).

### Downloading the GRACE-FO Level-1 archives (2.3.0)

ISDC serves the archives over HTTPS as well as FTP. Two functions download them from
`https://isdc-data.gfz.de/grace-fo/Level-1<A|B>/JPL/INSTRUMENT/RL04/<yyyy>/` into the
pool, exactly where `poolFiles` reads them; no setup calls them.

```matlab
% what is new or changed in January 2020, without downloading
r = gracefoReading.downloadL1b('DateRange', ["2020-01-01" "2020-01-31"], 'DryRun', true);

% bring the pool up to date (only new or changed archives) - run again at any time
gracefoReading.downloadL1b('DateRange', ["2020-01-01" "2020-12-31"]);

% the whole Level-1A release, every archive downloaded again
gracefoReading.downloadL1a('Mode', "all");
```

`Mode="update"` (default) compares the pool with the server's index (size and time)
and fetches only archives that are new or changed; `Mode="all"` fetches every
archive of the range again. `Sets` selects sets (`noLRI`, `LRI`, `ACX`, `ACX2`).
Every file is checked (length, gzip signature) before it replaces anything in the
pool.

### Downloading the ITSG orbit products (3.1.0)

`gracefoReading.downloadItsg` does the same for the TU Graz daily products, from
`https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/<sat>/<product>/<yyyy>/`
into `<pool>/ITSG/operational/<sat>/<product>/<yyyy>/`, where `findItsgFiles` and
`readItsgProductMulti` read them.

```matlab
% kinematic orbits of GRACE-FO 1 and 2 for January 2020: first look, then fetch
r = gracefoReading.downloadItsg('DateRange', ["2020-01-01" "2020-01-31"], 'DryRun', true);
gracefoReading.downloadItsg('DateRange', ["2020-01-01" "2020-01-31"]);

% one satellite, orbit with covariance and the reduced-dynamic orbit
gracefoReading.downloadItsg('Satellites', "GRACEFO-1", 'DateRange', "2020-01-01", ...
    'Products', ["kinematicOrbit", "covariance", "reducedDynamicOrbit"]);
```

Products: `kinematicOrbit` (default), `covariance`, `reducedDynamicOrbit`, `attitude`,
`nonConservativeForces`. TU Graz publishes no checksums: each file is checked for its
length and gzip signature.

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
- `doc/gracefoReading_Guide.pdf` — user guide and API reference
- Both are generated from **one** source, `docsrc/functionSpecs.json`
  (`python3 docsrc/generate_docs.py`), and cross-checked against the
  code by `tests/testDocConsistency.m`.
- HTML pages live in `html/` at the toolbox root (referenced by
  `info.xml` for the doc browser).

## Layout

```
setupGraceFOReading.m    installation: path + savepath, docs, data-pool report (docs/DATA_POOL.md)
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
.github/workflows/       CI (ci.yml): help audit + docs sync on ubuntu-latest; MATLAB
                         suite on the self-hosted local runner (fast tier on pull requests)
```

Distribution is via zip / git (no .mltbx by design — see HANDOVER.md).
