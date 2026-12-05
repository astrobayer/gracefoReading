# The data pool: how and where every toolbox stores its data

Approved 2026-11-28; sections 3 to 5 revised 2026-11-30 after the rollout of
`PLAN_USER_DATA_LEAN_CI.md` (no toolbox setup downloads; the user provides the data);
sections 2 to 5 revised 2026-12-01 (every file stays as it was downloaded: no
unpacking, no renaming, no sorting). This text is `docs/DATA_POOL.md` in every toolbox
repository, the same in each, followed by that toolbox's own product table (section 6).

## 1. One root

All data of all toolboxes live below one folder, the **pool**. Each product is stored
once, in one folder, whichever toolbox documents it or reads it.

Every toolbox resolves the pool the same way, in this order:

1. the `DataPool` argument of the call or setup, if given;
2. the environment variable **`DATAPOOL`**;
3. the MATLAB preference **`astrobayer/dataPool`**, which every setup writes when it is
   given `DataPool`;
4. otherwise an error with an identifier, saying how to set it.

`READING_DATA_POOL`, `ORBITINTEGRATION_DATAPOOL`, the hard-coded `E:\DATAPOOL` and the
per-toolbox preferences (`referenceSystem/dataFolder`, `shAnalysis/dataFolder`,
`geoMap/DataFolder`) are read for one release as fallbacks, with a warning naming the
replacement, and then removed.

Set the pool once, either with a system environment variable (Windows:
`setx DATAPOOL E:\DATAPOOL`) or by passing `DataPool=...` to any one setup.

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
goes to `<pool>/cache/<toolbox>/<path of the archive below the pool>/`, is reused while
the archive is unchanged, and is safe to delete; where the pool is not writable it goes
below `tempdir` instead. Nothing a reader extracts is ever written into a product folder.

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

Each toolbox still reads the folders the revision of 2026-11-30 replaced (`Ephemeris/spice/`,
`AOD/`, ...) for one release as a fallback, and a setup offers to move the files
(`MovePool=true`, never by default).

## 4. One documenting toolbox per product

Each product is documented by exactly one toolbox, its owner: section 6 of that toolbox
names the source, the files and the folder. A toolbox that reads another's product
points to the owner's section 6. No setup downloads anything. Four toolboxes have a
download function, which you call yourself, and each writes the files exactly as a
download by hand would (section 2): `referenceSystem.downloadData` (EOP, SPICE),
`shLowLevel.downloadData` (shAnalysis: the ITSG and ICGEM series, TN, DDK, GAX, GravIS,
the Love numbers and CSR's mascons into `GravityField/`), `NonGravForces.downloadData`
(NonGravForces' products) and `gracefoReading.downloadL1b` / `gracefoReading.downloadL1a` /
`gracefoReading.downloadItsg` (the GRACE-FO Level-1B and Level-1A archives from ISDC into
`GRACEFO/L1B/RL04/` and `GRACEFO/L1A/RL04/`, and TU Graz's daily orbit products into
`ITSG/operational/<sat>/<product>/<yyyy>/`).

## 5. What a setup does

With no arguments, every setup:

1. puts the toolbox on the path and saves it (`Save=true`; CI passes `Save=false`);
2. builds everything it compiles (MEX gateways) and registers its documentation;
3. checks the pool. For every product the toolbox reads, it prints whether it is there,
   and for each missing one where to download it, which files, and the folder below the
   pool where they go, as they are. Without a pool it prints how to set `DATAPOOL`.
   Missing data never make the setup fail.

The tests that run on every change use only small excerpts committed to the
repository. The tests that read the full data in the pool (tag `realdata`) and the
speed tests (tag `speed`) run only when you start them, and a realdata test skips
when its data are absent.

## 6. This toolbox's products

No setup downloads anything (section 5). Since 2.3.0 gracefoReading has two download
functions, which you call yourself: `gracefoReading.downloadL1b` and
`gracefoReading.downloadL1a` fetch the GRACE-FO Level-1B and Level-1A RL04 archives from
ISDC over HTTPS into the folders of table 6.1, exactly as a download by hand would
(section 2). `Mode="update"` (the default) fetches only archives that are new or
changed on the server, `Mode="all"` fetches every archive of the range again;
`DryRun=true` lists the plan. The other products of table 6.1 are downloaded by hand.
The pool root is resolved by
`gracefoReading.dataPool` in the order of section 1. It reads no old name: its own
`READING_DATA_POOL` was read through 2.0.0 and is not read since 2.1.0, and it never
read `E:\DATAPOOL` or another toolbox's preference.

Since 2.2.0 every product stays exactly as it was downloaded (section 2). The archives
are opened by `gracefoReading.poolFiles(product, day)`, which extracts them into
`<pool>/cache/gracefoReading/<path of the archive below the pool>/` on first use and
returns the members of the day; `gracefoReading.findL1bFiles` accepts a folder of
archives as well. Unpacked day or month folders of the layout before 2.2.0 are not
read (no fallback): download the archives again, or put them back.

### 6.1 Products it documents

The authority for this table is `+gracefoReading/+internal/poolCatalogue.m`;
`setupGraceFOReading` prints it with `[ok]` or `[missing]` per product, and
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

The readers take file names; `poolFiles` resolves the pool (section 1) and the setup
reports it. What `poolFiles`, `findL1bFiles` and `verifyDataPool` extract goes to
`<pool>/cache/gracefoReading/` (below `tempdir` where the pool is not writable), is
reused while the archive is unchanged and is safe to delete.

### 6.3 Test data

The tests that run on every change read only the excerpts committed in
`tests/realdata` (`tests/realdata/README.md` lists each one's source, licence, the
original's SHA-256 and the cut; `tests/data/make_excerpts.m` cuts them). The realdata
tier, `tests/testRealDataFull.m` (tag `realdata`), reads these full days from the pool
and skips what is absent:

| Folder | Files |
|---|---|
| `GRACEFO/L1B/RL04/2020` | ACT1B, AHK1B, GNV1B, KBR1B, SCA1B, LHK1B, LRI1B of 2020-01-01 (C or Y), ACH1B of D, inside `gracefo_1B_2020-01-01_RL04.ascii.<noLRI\|LRI\|ACX>.tgz` |
| `ITSG/operational/GRACEFO-1/kinematicOrbit/2020` | `GRACEFO-1_kinematicOrbit_2020-01-01.txt.gz`, kept compressed |

The tier opens the archives with `gracefoReading.poolFiles` (the first run extracts
them into the cache) and looks the ITSG file up in its folder only.

### 6.4 Moving the old folders

`setupGraceFOReading(MovePool=true)` moves the ITSG kinematic orbit of 6.3 from
`RawData/tests/realdata/` into its folder when that folder does not already hold a
file of that name. The Level-1B files there are not moved: they are read only from
their archives as downloaded. Nothing is deleted, overwritten or downloaded, and
nothing moves by default.
