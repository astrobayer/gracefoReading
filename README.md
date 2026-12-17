# gracefoReading — GRACE-FO Level-1B ASCII reading toolbox for MATLAB

Version 4.1.1 — 2026-12-12 — MIT license — requires MATLAB R2020b+
Developed by Matthias Weigelt with support of Anthropic Claude.

Reads any GRACE-FO Level-1B RL04 ASCII product (ACT1B/ACC1B, SCA1B,
KBR1B, LRI1B, GNV1B, THR1B, MAS1B, ...) into a common layout:

```matlab
setup_gracefoReading  % path + savepath + docs + data instructions (downloads nothing)
f = fullfile(fileparts(which('setup_gracefoReading')), 'tests', 'data', 'realdata', ...
    'ACT1B_2020-01-01_C_04.txt');   % a file committed with the toolbox (absolute path)
[time, obs, aux] = gracefoReading.readL1b(f);
% time : [N x 2]  integer MJD | seconds of day   (or datetime, on request)
% obs  : [N x M]  observation columns, names in aux.obsNames
% aux  : struct   flags, char columns, units, header, provenance
```

The reader is driven entirely by each file's own YAML header — no
per-product layouts are hard-coded. Validated against real PO.DAAC
RL04 files of 2020-01-01 (all seven products above). Files are named by
absolute path; days kept in a data folder as downloaded are found with
`gracefoReading.poolFiles` (below).

## Install

Three rules, the same in every astrobayer toolbox (`docs/DATA_POOL.md`, since 4.0.0):

1. **`setup_gracefoReading`** is the only setup. It puts the toolbox on the path and
   saves the path, registers the documentation and prints where each product comes
   from, in which format, and where it is expected. **It downloads nothing**, creates
   no folder and stores no data location.
2. **`runTest_gracefoReading`** is the only test entry point (`"fast"` or `"deep"`).
3. **Every function takes absolute paths.** Nothing looks a data folder up: no
   environment variable or preference is read by a function that works on data. A
   reader also takes a bare file name that `which` finds on the MATLAB path (4.1.0);
   any other relative path is refused (`gracefoReading:path:notAbsolute`).

```matlab
setup_gracefoReading                              % path (saved), docs, data instructions
setup_gracefoReading('DataPool', "E:\DATAPOOL")   % the same, with a report on that folder
setup_gracefoReading('Save', false)               % this session only, nothing written
```

```
Report for the data folder E:\DATAPOOL
  [ok]      GRACE-FO Level-1B RL04, one archive per day and set, as downloaded   E:\DATAPOOL\GRACEFO\L1B\RL04\2020\
  [missing] GRACE Level-1B RL02 (classic), one archive per day, as downloaded
            from    https://isdc-data.gfz.de/grace/Level-1B/JPL/INSTRUMENT/RL02/<yyyy>/
            file    grace_1B_<yyyy-mm-dd>_02.tar.gz
            format  gzip-compressed tar archive of ASCII files, kept as one file
            to      E:\DATAPOOL\GRACE\L1B\JPL\RL02\<yyyy>\
```

## Tests

```matlab
results = runTest_gracefoReading;   table(results)     % the fast tier
```

The fast tier reads only the files committed in `tests/data/realdata/`: whole small
products and excerpts of the large ones (`tests/data/realdata/README.md` lists each one's
source, licence, the original's SHA-256 and the cut; `tests/data/make_excerpts.m`
cuts them). It never reads a data folder or the network. The deep tier adds the tests
on the full published days (`tests/testRealDataFull.m`, tag `realdata`); they take the
days from the folder you name and are filtered, with the missing file named, when it
is absent:

```matlab
results = runTest_gracefoReading("deep", 'DataPool', "E:\DATAPOOL");
```

## Data

The readers read any file by its absolute path, wherever it lies. If you keep your data
below one folder in the layout the setup prints (the pool), `poolFiles` and
`findL1bFiles` find the files of a day or a range for you; the folder is always passed:

```matlab
pool = "E:\DATAPOOL";                 % or: pool = gracefoReading.dataPool();  (reads DATAPOOL)
f = gracefoReading.poolFiles("GRACEFO-L1B", "2020-01-01", ...
    'DataPool', pool, 'Pattern', "ACT1B_*_C_04.txt");
[t, acc, aux] = gracefoReading.readL1b(f);
files = gracefoReading.findL1bFiles(fullfile(pool, 'GRACEFO', 'L1B', 'RL04', '2020'), ...
    "KBR1B", 'DataPool', pool, 'DateRange', [datetime(2020,1,1) datetime(2020,1,7)]);
```

Every file stays as it was downloaded: nothing is unpacked or renamed, the readers open
the archives themselves. What they extract goes to `<pool>/cache/gracefoReading/` when
`DataPool` is given (below `tempdir` otherwise) and is safe to delete.
`gracefoReading.dataPool()` is an optional helper that returns the folder the
environment variable `DATAPOOL` names; no function calls it for you, and the preference
`astrobayer/dataPool` is not read since 4.0.0. gracefoReading documents the Level-1
archives, the ITSG kinematic orbits and the AEI LRI1B v54 months;
`docs/DATA_POOL.md` section 6 is the table the setup prints, and its section 6.4 lists
what changed in 4.0.0.

### Downloading the GRACE-FO Level-1 archives

ISDC serves the archives over HTTPS as well as FTP. Two functions download them from
`https://isdc-data.gfz.de/grace-fo/Level-1<A|B>/JPL/INSTRUMENT/RL04/<yyyy>/` into the
folder you name, exactly where `poolFiles` reads them. They run only when you call
them; `DataPool`, the absolute folder to fill, is required.

```matlab
pool = "E:\DATAPOOL";
% what is new or changed in January 2020, without downloading
r = gracefoReading.downloadL1b('DataPool', pool, ...
    'DateRange', ["2020-01-01" "2020-01-31"], 'DryRun', true);

% bring the folder up to date (only new or changed archives) - run again at any time
gracefoReading.downloadL1b('DataPool', pool, 'DateRange', ["2020-01-01" "2020-12-31"]);

% the whole Level-1A release, every archive downloaded again
gracefoReading.downloadL1a('DataPool', pool, 'Mode', "all");
```

`Mode="update"` (default) compares the folder with the server's index (size and time)
and fetches only archives that are new or changed; `Mode="all"` fetches every
archive of the range again. `Sets` selects sets (`noLRI`, `LRI`, `ACX`, `ACX2`).
Every file is checked (length, gzip signature) before it replaces anything.

### Downloading the ITSG orbit products

`gracefoReading.downloadItsg` does the same for the TU Graz daily products, from
`https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/<sat>/<product>/<yyyy>/`
into `<pool>/ITSG/operational/<sat>/<product>/<yyyy>/`, where `findItsgFiles` and
`readItsgProductMulti` read them.

```matlab
% kinematic orbits of GRACE-FO 1 and 2 for January 2020: first look, then fetch
r = gracefoReading.downloadItsg('DataPool', pool, ...
    'DateRange', ["2020-01-01" "2020-01-31"], 'DryRun', true);
gracefoReading.downloadItsg('DataPool', pool, 'DateRange', ["2020-01-01" "2020-01-31"]);

% one satellite, orbit with covariance and the reduced-dynamic orbit
gracefoReading.downloadItsg('DataPool', pool, 'Satellites', "GRACEFO-1", ...
    'DateRange', "2020-01-01", ...
    'Products', ["kinematicOrbit", "covariance", "reducedDynamicOrbit"]);
```

Products: `kinematicOrbit` (default), `covariance`, `reducedDynamicOrbit`, `attitude`,
`nonConservativeForces`. TU Graz publishes no checksums: each file is checked for its
length and gzip signature.

## Layout

The layout every astrobayer toolbox shares (ci-admin `docs/REPO_LAYOUT.md`):

```
+gracefoReading/          the code: public API, +internal/ helpers
                          private/optionsEngine.m: the common options engine, carried
                          word for word by every astrobayer toolbox (never edited here)
setup_gracefoReading.m    the one setup: path + savepath, docs, data instructions
runTest_gracefoReading.m  the one test entry point: tiers "fast" / "deep"
README.md  CHANGELOG.md  HANDOVER.md  CLAUDE.md  LICENSE  THIRD_PARTY_NOTICES.md  info.xml
buildfile.m               buildtool tasks: test / audit / docs / check / guide / release
docs/                     gracefoReading_Guide.pdf, DATA_POOL.md, CI_SETUP.md
  src/                    functionSpecs.json, the documentation single source
html/                     generated HTML reference (Help browser, through info.xml)
tests/                    matlab.unittest suites (tests/ stays off the path)
  data/                   committed data: realdata/ (Level-1B files and excerpts), isdc/, itsg/
  oracles/                independent Python references
examples/                 demoGracefoReading.m (executable tour)
tools/                    documentation generators, help audit, source gate, CI helpers
.github/workflows/        CI: the gates and the MATLAB suite on the self-hosted runner
```

## Documentation

- `doc gracefoReading.readL1b` — MATLAB-style HTML reference pages
  (also directly in `html/`)
- `docs/gracefoReading_Guide.pdf` — user guide and API reference
- Both are generated from **one** source, `docs/src/functionSpecs.json`
  (`python3 tools/generate_docs.py`), and cross-checked against the
  code by `tests/testDocConsistency.m`.
- HTML pages live in `html/` at the toolbox root (referenced by
  `info.xml` for the doc browser).

## Licence

MIT (`LICENSE`). Third-party material and its terms: `THIRD_PARTY_NOTICES.md`.
Distribution is via zip / git (no .mltbx by design — see HANDOVER.md).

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
- `gracefoReading.readL1bDay` — every Level-1B product of one day and
  satellite (C, D, or Y for the pair's products) from the day's archives,
  kept as ONE `.mat` file per day and satellite
  (`<OutDir>/<yyyy>/gracefoL1b_<satellite>_<yyyy-mm-dd>.mat`, one variable per
  product); a later call loads the file instead of reading the archives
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
  Level-1 archives (ISDC) and the ITSG orbit products (TU Graz) into the folder you
  name, all or only what is new or changed; they run only when you call them
