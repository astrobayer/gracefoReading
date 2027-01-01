# Setup, tests and data: the same in every toolbox

Approved 2026-11-28; sections 3 to 5 revised 2026-11-30 after the rollout of
`PLAN_USER_DATA_LEAN_CI.md` (no toolbox setup downloads; the user provides the data);
sections 2 to 5 revised 2026-12-01 (every file stays as it was downloaded: no
unpacking, no renaming, no sorting); sections 1, 4 and 5 revised 2026-12-11 (one
`setup_<reponame>.m`, one `runTest_<reponame>.m`, and every function takes the absolute
path of its data: nothing looks a data folder up). This text is `docs/DATA_POOL.md` in
every toolbox repository, the same in each, followed by that toolbox's own product
table (section 6).

## 1. One root, named by the caller

All data of all toolboxes can live below one folder, the **pool**: each product is
stored once, in one folder, whichever toolbox documents it or reads it (sections 2
and 3). The pool is a layout, not a place the code knows:

- **Every function takes absolute paths.** A function that reads, lists, verifies or
  downloads data is given the absolute path of the folder it works on, and for a file
  either its absolute path or a bare file name that MATLAB finds on its path (`which`,
  the current folder included). Anything else - a name with a folder part, a folder
  named relative - is refused with an error (`<toolbox>:path:notAbsolute`), not
  resolved against the current folder.
- **No function looks a data folder up.** No environment variable and no preference is
  read by a function that works on data, and no setup stores a data location. A
  function that needs the pool root (one that composes file names from the layout of
  section 3, or a download function) takes it as `DataPool`, which is required.
- **One optional helper per toolbox**, `<toolbox>.dataPool()`, returns the absolute
  pool root for those who keep one: the `DataPool` argument if given, otherwise the
  environment variable **`DATAPOOL`**, otherwise an error that says how to set it. You
  call it yourself and pass the result on:
  `f = gracefoReading.poolFiles(product, day, DataPool=gracefoReading.dataPool())`.
- **Tests and CI** are the only other reader of `DATAPOOL`: `runTest_<reponame>` hands
  the folder of its `DataPool` option (or the variable) to the tests, which build
  absolute paths from it (section 5).

The preference `astrobayer/dataPool`, which setups wrote through 2026-12-10, is neither
written nor read. `READING_DATA_POOL`, `ORBITINTEGRATION_DATAPOOL`, `REF_DATA_POOL`,
`GEOMAP_DATA_POOL`, the hard-coded `E:\DATAPOOL` and the per-toolbox preferences
(`referenceSystem/dataFolder`, `shAnalysis/dataFolder`, `geoMap/DataFolder`) are not
read either.

To keep one pool on a machine, set a system environment variable once (Windows:
`setx DATAPOOL E:\DATAPOOL`, then restart MATLAB) and use the helper.

## 2. One folder per product, files as downloaded

A product folder is named after the **product**, never after a toolbox. Below it, the
folders are those of the upstream server, so that a download (by hand, `wget -r`, or a
toolbox's `downloadData`) lands where the readers look:

    <pool>/<Mission or source>/<Product>/<Release>/<yyyy>/

**Every file stays exactly as it was downloaded.** Nothing is unpacked, renamed or
sorted into sub-folders:

- upstream file names are kept unchanged;
- compressed files (`.gz`) stay compressed;
- archives (`.tgz`, `.tar.gz`, `.zip`) are kept as they are, in the folder they were
  downloaded to.

The readers open `.gz` files and archives themselves. What they extract from an archive
goes to `<pool>/cache/<toolbox>/<path of the archive below the pool>/` when the caller
named the pool (`DataPool`), is reused while the archive is unchanged, and is safe to
delete; without `DataPool`, or where the pool is not writable, it goes below `tempdir`
instead. Nothing a reader extracts is ever written into a product folder.

## 3. The product folders

| Folder below the pool | Content, as downloaded | Owner (documents it) | Also read by |
|---|---|---|---|
| `EOP/` | IERS `eopc04.1962-now` (EOP 20 C04), `finals2000A.all` | referenceSystem (`downloadData`) | NonGravForces, orbitintegration |
| `SPICE/` | NAIF kernels: de440s, de440, pck, moon, sb441, **gm_de440.tpc, de421.bsp** | referenceSystem (`downloadData`) | NonGravForces, orbitintegration |
| `SpaceWeather/` | SW-All.csv, `Dst/`, `F30/` | NonGravForces | orbitintegration |
| `IGRF/` | IGRF-14 coefficients | NonGravForces | |
| `CERES/EBAF/` | CERES EBAF fluxes | NonGravForces | |
| `EarthRadiationPressure/` | GROOPS Earth-radiation grids | NonGravForces | |
| `ModelSources/<model>/` | model source code (NRLMSISE-00, `nrlmsis2.1.tar.gz`, HWM14, DTM2020) | NonGravForces | |
| `GRACEFO/L1B/RL04/<yyyy>/` | GRACE-FO Level-1B, `gracefo_1B_<yyyy-mm-dd>_RL04.ascii.<noLRI\|LRI\|ACX\|ACX2>.tgz` | gracefoReading | timeSeriesPreparation, lgdToolbox, NonGravForces, orbitintegration, lsqvce |
| `GRACEFO/L1A/RL04/<yyyy>/` | GRACE-FO Level-1A, `gracefo_1A_<yyyy-mm-dd>_RL04.ascii.<noLRI\|LRI\|ACX2>.tgz` | gracefoReading | timeSeriesPreparation, lgdToolbox |
| `GRACEFO/LRI1B/AEI_v54/<yyyy>/` | AEI LRI1B v54, `<yyyy>-month<mm>_RL54_Level1B.tgz` | gracefoReading | orbitintegration |
| `GRACE/L1B/JPL/RL02/<yyyy>/` | GRACE Level-1B, `grace_1B_<yyyy-mm-dd>_02.tar.gz` | gracefoReading | timeSeriesPreparation |
| `AOD1B/<RL06\|RL07>/<yyyy>/` and `AOD1B/RL06/tides/` | 6-hourly AOD1B (`.asc.gz`) and its tide set | orbitintegration | |
| `ITSG/operational/<sat>/<product>/<yyyy>/` | TU Graz kinematic and reduced-dynamic orbits, attitude, non-conservative forces (`.txt.gz`) | NonGravForces | timeSeriesPreparation, gracefoReading, orbitintegration |
| `Swarm/DNSxPOD/<yyyy>/`, `TOLEOS/<dataset>/<yyyy>/` | thermospheric densities | NonGravForces | orbitintegration |
| `GravityField/` | everything gravity-field: `TN/`, `DDK/`, `static/` (all ICGEM static models), `series/<name>/` (ICGEM and ITSG series, `.gfc` files or the series archive as downloaded), `series/GAX/`, `loveNumbers/`, `mascon/`, `GravIS/` | shAnalysis | lgdToolbox, orbitintegration |
| `Tides/<model>/` | ocean and atmospheric tide models (`graz/<MODEL>.zip`, `desai/`, FES2014b, EOT11a) | orbitintegration | lgdToolbox |
| `ESAESM/` | ESA Earth System Model | by hand (no server) | lgdToolbox, orbitintegration |
| `COSTG/softwareComparison/` | the COST-G benchmark | orbitintegration | |
| `DEM/CopernicusGLO90/` | Copernicus GLO-90 tiles | lgdToolbox | |
| `ETOPO/2022/`, `NaturalEarth/` (`ne_10m_coastline.zip`), `GSHHG/2.3.7/` (`gshhg-bin-2.3.7.zip`) | relief and coastlines | geoMap | |
| `Fixtures/<toolbox>/` | test files that are not a public product (excerpts, a private repository's fixture tag) | that toolbox | |
| `cache/<toolbox>/` | derived and extracted files, safe to delete | that toolbox | |

Changes the revision of 2026-12-01 makes to today's folders (no fallback: an unpacked
copy is not read; download the product again or put the archive back):
- `GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/` (unpacked day folders) becomes the `.tgz`
  archives in `GRACEFO/L1B/RL04/<yyyy>/`; the same for `GRACEFO/L1A/RL04/` and
  `GRACE/L1B/JPL/RL02/` (`.tar.gz`). The checksum file is no longer renamed.
- AEI LRI1B release v52 (`GRACEFO/LRI1B/AEI_v52/`) is no longer read; release v54
  replaces it: `GRACEFO/LRI1B/AEI_v54/<yyyy>/`, one `<yyyy>-month<mm>_RL54_Level1B.tgz`
  per month, as AEI serves it.
- `Tides/graz/<MODEL>/` becomes `Tides/graz/<MODEL>.zip`.
- `NaturalEarth/ne_10m_coastline.*` and `GSHHG/2.3.7/gshhs_*.b` become the downloaded
  `.zip` archives in the same folders.
- `EOP/eopc04_20.1962-now` becomes `EOP/eopc04.1962-now`, the name the IERS serves.
- Every other file that had to be renamed or moved after the download keeps its
  upstream name and place (section 6 of the owner lists them).

No toolbox reads the folders the revision of 2026-11-30 replaced (`Ephemeris/spice/`,
`AOD/`, ...), and no setup moves files (the option `MovePool` is gone): move a product
to its folder yourself, or download it again.

## 4. One documenting toolbox per product

Each product is documented by exactly one toolbox, its owner: section 6 of that toolbox
names the source, the files, their format and the folder. A toolbox that reads
another's product points to the owner's section 6. No setup downloads anything. Four
toolboxes have a download function. It runs only when you call it, takes the absolute
path of the folder to fill as `DataPool` (required), and writes the files exactly as a
download by hand would (section 2): `referenceSystem.downloadData` (EOP, SPICE),
`shLowLevel.downloadData` (shAnalysis: the ITSG and ICGEM series, TN, DDK, GAX, GravIS,
the Love numbers and CSR's mascons into `GravityField/`), `NonGravForces.downloadData`
(NonGravForces' products) and `gracefoReading.downloadL1b` / `gracefoReading.downloadL1a` /
`gracefoReading.downloadItsg` (the GRACE-FO Level-1B and Level-1A archives from ISDC into
`GRACEFO/L1B/RL04/` and `GRACEFO/L1A/RL04/`, and TU Graz's daily orbit products into
`ITSG/operational/<sat>/<product>/<yyyy>/`).

## 5. One setup and one test entry point

Every repository has exactly two entry points in its root, named after the repository:

**`setup_<reponame>.m`** is the only setup. With no arguments it

1. checks the MATLAB release and the toolboxes this one needs (on the path, with a
   minimum version). A missing one is **never fetched or set up from here**: the setup
   stops with an error that names the repository to clone and the `setup_<reponame>.m`
   to run first;
2. puts the toolbox on the path and saves the path (`savepath`), so it is there in
   every later session. `Save=false` writes nothing to disk and lasts for the session;
   CI and the test entry point pass it;
3. builds everything it compiles (MEX gateways) and registers its documentation;
4. prints, for every product the toolbox reads, where to download it, which files, in
   which format, and the folder below a data folder of your choice where they are
   expected, as they are. Given `DataPool=<absolute folder>` it also prints whether
   each product is there. The folder is inspected only: it is not created and not
   stored.

A setup downloads nothing, creates no data folder and stores no data location. Missing
data never make it fail.

**`runTest_<reponame>.m`** is the only test entry point; a developer, `buildtool` and
the CI job call it. `runTest_<reponame>(tier)` runs one of two tiers:

- **`"fast"`** (the default), the development tier: the tests that secure correctness
  on small excerpts committed to the repository. It reads no data folder and no
  network, runs on every pull request, and the whole CI job stays within 5 to 8 minutes.
- **`"deep"`**: the fast tier plus the tests that read the full data (tag `realdata`)
  and the speed tests (tag `speed`). It runs only when you start it. The data folder is
  given as `DataPool=<absolute folder>` or, without it, by `DATAPOOL`. A test whose data
  are absent is filtered as Incomplete, with a message that says which file is missing
  and where it comes from; missing data never fail a test.

It calls `setup_<reponame>('Save', false)`, restores the path it found, and with
`Exit=true` ends a batch MATLAB with the status of the run.

## 6. This toolbox's products

`setup_gracefoReading` prints this section's table 6.1 with the format of each file;
`setup_gracefoReading(DataPool="E:\DATAPOOL")` (your own folder) adds `[ok]` or
`[missing]` per product. It downloads nothing (section 5). gracefoReading has three
download functions, which run only when you call them, with the absolute folder to fill:

    gracefoReading.downloadL1b(DataPool="E:\DATAPOOL", DateRange=["2020-01-01" "2020-01-31"])
    gracefoReading.downloadL1a(DataPool="E:\DATAPOOL", DateRange=["2020-01-01" "2020-01-31"])
    gracefoReading.downloadItsg(DataPool="E:\DATAPOOL", DateRange=["2020-01-01" "2020-01-31"])

They fetch the GRACE-FO Level-1B and Level-1A RL04 archives from ISDC and TU Graz's
daily orbit products over HTTPS into the folders of table 6.1, exactly as a download by
hand would (section 2). `Mode="update"` (the default) fetches only files that are new or
changed on the server, `Mode="all"` fetches every file of the range again; `DryRun=true`
lists the plan. The AEI row of table 6.1 is downloaded by hand.

Since 4.0.0 no function of gracefoReading looks the pool up (section 1): the readers
(`readL1b`, `readL1bMulti`, `readItsgProduct`, `readItsgProductMulti`, `readEventList`,
`readGroopsInstrument`) read any file named by its absolute path, wherever it lies, or by
a bare file name that `which` finds on the MATLAB path (since 4.1.0), and
`poolFiles`, `verifyDataPool`, `findL1bFiles`, `findItsgFiles` and the download functions
take their folder by absolute path. `gracefoReading.dataPool()` is the optional helper
of section 1.

Every product stays exactly as it was downloaded (section 2). The archives are opened
by `gracefoReading.poolFiles(product, day, DataPool=pool)`, which extracts them into
`<pool>/cache/gracefoReading/<path of the archive below the pool>/` on first use, keeps there
the products asked for and the small ones of an orbit and its ranging (since 6.2.0), and
returns the members of the day; `gracefoReading.findL1bFiles` accepts a folder of
archives as well (with `DataPool=pool` it uses the same cache, without it `tempdir`).
Unpacked day or month folders of the layout before 2.2.0 are not read (no fallback):
download the archives again, or put them back.

### 6.1 Products it documents

The authority for this table is `+gracefoReading/+internal/poolCatalogue.m`;
`setup_gracefoReading` prints it, with `[ok]` or `[missing]` per product when given
`DataPool`, and
`tests/testDataPoolConvention.m` checks that the two agree. Download the days or months
you need from the source and put the files, as they are, in the folder; nothing is
unpacked or renamed. For the GRACE-FO Level-1 rows, `gracefoReading.downloadL1b` and
`gracefoReading.downloadL1a` do this, and for the ITSG row `gracefoReading.downloadItsg`
(since 3.1.0, also for the covariance row; it fetches the ITSG products of NonGravForces'
section 6 into the same `ITSG/operational/<sat>/<product>/<yyyy>/` folders when asked).

| Folder below the pool | Content | From | Files | Licence |
|---|---|---|---|---|
| `GRACEFO/L1B/RL04/<yyyy>/` | GRACE-FO Level-1B RL04, one archive per day and set, as downloaded | `https://isdc-data.gfz.de/grace-fo/Level-1B/JPL/INSTRUMENT/RL04/<yyyy>/` | `gracefo_1B_<yyyy-mm-dd>_RL04.ascii.noLRI.tgz`, `gracefo_1B_<yyyy-mm-dd>_RL04.ascii.LRI.tgz`, `gracefo_1B_<yyyy-mm-dd>_RL04.ascii.ACX.tgz`, `gracefo_1B_<yyyy-mm-dd>_RL04.ascii.ACX2.tgz` | NASA data policy (no restriction; cite the DOI in each file's header) |
| `GRACEFO/L1A/RL04/<yyyy>/` | GRACE-FO Level-1A RL04, one archive per day and set, as downloaded | `https://isdc-data.gfz.de/grace-fo/Level-1A/JPL/INSTRUMENT/RL04/<yyyy>/` | `gracefo_1A_<yyyy-mm-dd>_RL04.ascii.noLRI.tgz`, `gracefo_1A_<yyyy-mm-dd>_RL04.ascii.LRI.tgz`, `gracefo_1A_<yyyy-mm-dd>_RL04.ascii.ACX2.tgz` | NASA data policy (no restriction; cite the DOI in each file's header) |
| `GRACE/L1B/JPL/RL02/<yyyy>/` | GRACE Level-1B RL02 (classic), one archive per day, as downloaded | `https://isdc-data.gfz.de/grace/Level-1B/JPL/INSTRUMENT/RL02/<yyyy>/` | `grace_1B_<yyyy-mm-dd>_02.tar.gz` | NASA data policy (no restriction; cite the DOI in each file's header) |
| `ITSG/operational/<sat>/kinematicOrbit/<yyyy>/` | ITSG (TU Graz) operational kinematic orbits, one .gz file per day | `https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/<sat>/kinematicOrbit/<yyyy>/` | `<sat>_kinematicOrbit_<yyyy-mm-dd>.txt.gz` | none stated; the server's README grants use and asks for an acknowledgment |
| `ITSG/operational/<sat>/covariance/<yyyy>/` | ITSG (TU Graz) operational kinematic-orbit covariances, one .gz file per day | `https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/<sat>/covariance/<yyyy>/` | `<sat>_kinematicOrbitCovariance_<yyyy-mm-dd>.txt.gz` | none stated; the server's README grants use and asks for an acknowledgment |
| `GRACEFO/LRI1B/AEI_v54/<yyyy>/` | AEI alternative LRI1B v54, one tgz per month, as downloaded | `https://wolke7.aei.mpg.de/s/fDbWiMDKzEH56JK, folder v54 RECOMMENDED VERSION/2024-09-01_05Hz RECOMMENDED VERSION/<yyyy>/` | `<yyyy>-month<mm>_RL54_Level1B.tgz` | MIT (the owner, 2026-12-03; the files' header says license N/A) |

`<sat>` is `GRACEFO-1`, `GRACEFO-2` (also `GRACE-1`, `GRACE-2`). A day's GRACE-FO
instrument files are spread over the day's noLRI, LRI and ACX archives (measured for
2020-01-01: ACT1B, AHK1B, GNV1B, KBR1B, SCA1B in noLRI; LHK1B, LRI1B in LRI; ACH1B in
ACX). The server lists ACX up to 2024-05-31 and ACX2 from 2024-01-01 for Level-1B, and
ACX2 from 2026-06-12 for Level-1A (index read 2026-12-02). Each Level-1 archive holds the checksum list of its members under the name its
producer gave it; `gracefoReading.verifyDataPool` reads it inside the archive. The AEI
release read is v54 (since 2.2.0; v52 is not read): one archive per month in a year
folder, whose members are found by name (`LRI1B_*`) wherever the archive puts them.
AEI's share holds v54 in several sub-releases under the same file names (2023-04-04,
2024-06-01, 2024-09-01 at 0.5 Hz and 0.2 Hz, 2025-08-01; read 2026-12-03); the pool
folder does not say which one it holds, each file's header does (`product_version`).
The pool holds the one the share marks as recommended, 2024-09-01 at 0.5 Hz (the owner, 2026-12-03).

### 6.2 Products it reads

| Folder | Owner | Read by |
|---|---|---|
| the Level-1 and AEI folders of 6.1 | gracefoReading | `poolFiles` (the archives of a day), `findL1bFiles` (any folder a caller names, loose files or archives), `readL1b`, `readL1bMulti` |
| `ITSG/operational/<sat>/kinematicOrbit/<yyyy>/`, `ITSG/operational/<sat>/covariance/<yyyy>/` | gracefoReading | `readItsgProduct`, `readItsgProductMulti`, `findItsgFiles`; `downloadItsg` fetches them |
| `ITSG/operational/<sat>/<product>/<yyyy>/`, the other products | NonGravForces (its section 6) | `readItsgProduct`, `readItsgProductMulti`, `findItsgFiles` |

The readers take absolute file names; `poolFiles` takes the pool as `DataPool`
(required). What `poolFiles`, `findL1bFiles` and `verifyDataPool` extract goes to
`<DataPool>/cache/gracefoReading/` (below `tempdir` without `DataPool`, or where the pool
is not writable), is reused while the archive is unchanged and is safe to delete.

### 6.3 Test data

The tests that run on every change read only the excerpts committed in
`tests/data/realdata` (`tests/data/realdata/README.md` lists each one's source, licence, the
original's SHA-256 and the cut; `tests/data/make_excerpts.m` cuts them). The deep
tier, `runTest_gracefoReading("deep", DataPool="E:\DATAPOOL")`, adds
`tests/testRealDataFull.m` (tag `realdata`), which reads these full days from the data
folder and filters what is absent:

| Folder | Files |
|---|---|
| `GRACEFO/L1B/RL04/2020` | ACT1B, AHK1B, GNV1B, KBR1B, SCA1B, LHK1B, LRI1B of 2020-01-01 (C or Y), ACH1B of D, inside `gracefo_1B_2020-01-01_RL04.ascii.<noLRI\|LRI\|ACX>.tgz` |
| `ITSG/operational/GRACEFO-1/kinematicOrbit/2020` | `GRACEFO-1_kinematicOrbit_2020-01-01.txt.gz`, kept compressed |

The tier opens the archives with `gracefoReading.poolFiles` (the first run extracts
them into the cache) and looks the ITSG file up in its folder only.

### 6.4 What changed in 4.0.0

| Before | Since 4.0.0 |
|---|---|
| `setupGraceFOReading` | `setup_gracefoReading`; `DataPool` is inspected only (not created, not stored), `MovePool` is gone |
| `addpath('ci'); runCI(...)` | `runTest_gracefoReading(tier, ...)` in the root; tier `"realdata"` became `"deep"`, which runs the fast tests too |
| `poolFiles(product, day)` and the download functions resolved the pool | `DataPool=<absolute folder>` is required |
| `verifyDataPool()` verified the resolved pool | `verifyDataPool(folder)`, the folder required and absolute |
| relative file and folder names were resolved against the current folder | refused (`gracefoReading:path:notAbsolute`); since 4.1.0 a reader also takes a bare file name `which` finds on the MATLAB path |
| `gracefoReading.dataPool()` read `DATAPOOL`, then the preference `astrobayer/dataPool` | reads `DATAPOOL` only, and is called by you, not by the functions |
| archives opened by `findL1bFiles` / `verifyDataPool` were cached in the pool `DATAPOOL` named | cached below `tempdir` unless `DataPool` is given |
