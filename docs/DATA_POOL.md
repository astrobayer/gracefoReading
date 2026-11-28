# The data pool: how and where every toolbox stores its data

This is the astrobayer data-pool convention, approved by the owner on 2026-11-28. Sections 1 to 5 are the same in every toolbox repository and are copied here verbatim; section 6 is this toolbox's own.

## 1. One root

All data of all toolboxes live below one folder, the **pool**. Each product is stored
once, in one folder, whichever toolbox fetched it or reads it.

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

## 2. One folder per product

A product folder is named after the **product**, never after a toolbox. Inside it, a
time series is split by release, then year, then day or month where it has them:

    <pool>/<Mission or source>/<Product>/<Release>/<yyyy>/[<yyyy-mm-dd> | <yyyy-mm>]/

Upstream file names are kept unchanged. Compressed files stay compressed when the
readers can read them (`.gz`); archives (`.tgz`, `.zip`) are unpacked into the folder
of their day or product, and the archive is not kept.

## 3. The product folders

| Folder below the pool | Content | Owner (fetches it) | Also read by |
|---|---|---|---|
| `EOP/` | IERS EOP 20 C04, finals2000A | referenceSystem (`downloadEop`) | NonGravForces, orbitintegration |
| `SPICE/` | NAIF kernels: de440s, de440, pck, moon, sb441, **gm_de440.tpc, de421.bsp** | referenceSystem (`downloadKernels`) | NonGravForces, orbitintegration |
| `SpaceWeather/` | SW-All.csv, `Dst/`, `F30/` | NonGravForces | orbitintegration |
| `IGRF/` | IGRF-14 coefficients | NonGravForces | |
| `CERES/EBAF/` | CERES EBAF fluxes | NonGravForces | |
| `EarthRadiationPressure/` | GROOPS Earth-radiation grids | NonGravForces | |
| `GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/` | GRACE-FO Level-1B, one folder per day | gracefoReading (`fetchL1b`, new) | timeSeriesPreparation, lgdToolbox, NonGravForces, orbitintegration |
| `GRACEFO/L1A/RL04/<yyyy>/<yyyy-mm-dd>/` | GRACE-FO Level-1A | gracefoReading | timeSeriesPreparation |
| `GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/` | AEI LRI1B | gracefoReading | orbitintegration |
| `GRACE/L1B/JPL/RL02/<yyyy>/<yyyy-mm-dd>/` | GRACE Level-1B (gets a day folder) | gracefoReading | timeSeriesPreparation |
| `AOD1B/<RL06\|RL07>/<yyyy>/` and `AOD1B/RL06/tides/` | 6-hourly AOD1B and its tide set | orbitintegration | |
| `ITSG/operational/<sat>/<product>/<yyyy>/` | TU Graz kinematic and reduced-dynamic orbits, attitude, non-conservative forces | NonGravForces | timeSeriesPreparation, gracefoReading, orbitintegration |
| `Swarm/DNSxPOD/<yyyy>/`, `TOLEOS/<dataset>/<yyyy>/` | thermospheric densities | NonGravForces | orbitintegration |
| `GravityField/` | everything gravity-field: `TN/`, `DDK/`, `static/` (all ICGEM static models), `series/<name>/` (ICGEM and ITSG series), `series/GAX/`, `loveNumbers/`, `mascon/`, `GravIS/` | shAnalysis (`fetch*`) | lgdToolbox, orbitintegration |
| `Tides/<model>/` | ocean and atmospheric tide models (`graz/<MODEL>`, `desai/`, FES2014b, EOT11a) | orbitintegration | lgdToolbox |
| `ESAESM/` | ESA Earth System Model | by hand (no server) | lgdToolbox, orbitintegration |
| `COSTG/softwareComparison/` | the COST-G benchmark | orbitintegration | |
| `DEM/CopernicusGLO90/` | Copernicus GLO-90 tiles | lgdToolbox | |
| `ETOPO/2022/`, `NaturalEarth/`, `GSHHG/2.3.7/` | relief and coastlines | geoMap (new fetch) | |
| `Fixtures/<toolbox>/` | test files that are not a public product (excerpts, a private repository's fixture tag) | that toolbox | |
| `cache/<toolbox>/` | derived files, safe to delete | that toolbox | |

Changes this makes to today's folders:
- `Ephemeris/spice/` becomes `SPICE/`.
- `GravityStatic/icgem/` and `GravityTimeVariable/icgem/` become `GravityField/static/` and `GravityField/series/`.
- `AOD/` becomes `AOD1B/`.
- `<sat>/<product>/<yyyy>/` at the pool root becomes `ITSG/operational/<sat>/<product>/<yyyy>/`.
- `RawData/tests/realdata/` is dissolved: each file moves into its product folder (Level-1B days, ITSG files).
- geoMap's `<pool>/geoMap/` becomes `ETOPO/`, `NaturalEarth/` and `GSHHG/`.
- shAnalysis' `tests/test_data/` in the repository becomes `Fixtures/shAnalysis/`.

Each toolbox reads the old folder for one release as a fallback, and a setup offers to
move the files (`MovePool=true`, never by default).

## 4. One owner per product

Each product has exactly one owner, the toolbox whose function fetches it. A toolbox
that needs another toolbox's product calls the owner's fetch function, and only when it
already depends on the owner. It never has a second download of its own. NonGravForces'
own finals2000A download (from datacenter.iers.org) goes, for example, and it calls
`referenceSystem.downloadEop`.

## 5. What a setup does by default

With no arguments, every setup:

1. puts the toolbox on the path and saves it (`Save=true`);
2. builds everything it compiles (MEX gateways) and registers its documentation;
3. fetches every model source it compiles;
4. downloads its **test data** into the product folders, from its
   `tests/data/SOURCES.json` (URL, files, size, SHA-256, licence), skipping files
   already there with the recorded digest;
5. downloads its **bulk data**: every product it owns, at the extent its catalogue
   declares as its default (for an open-ended series, the reference days or months the
   catalogue names, not the whole mission);
6. prints what it did and what it skipped.

Every step has an option to turn it off (`Fetch="none"`, `TestData=false`,
`Build="never"`, ...). A step that downloads asks nothing, but it states the size
before it starts and refuses when the pool is not set.

## 6. This toolbox's products

gracefoReading 1.6.0. The pool root is resolved by `gracefoReading.dataPool` in the
order of section 1; the only old name it reads is its own `READING_DATA_POOL` (for
1.6.0 only, with the warning `gracefoReading:dataPool:legacyVariable`). It never read
`E:\DATAPOOL` or another toolbox's preference, so it does not read them now.

### 6.1 Products it owns

All four are open-ended series; the default extent (section 5, step 5) is one
reference day, the day the real-data tests read. Sizes are the `Content-Length` the
server returned for exactly these archives on 2026-11-28 (MB = 10^6 bytes). The
authority for this table is `+gracefoReading/+internal/poolCatalogue.m`;
`tests/testDataPoolConvention.m` checks that the two agree.

| Folder below the pool | Content | Fetch | Default extent | Size of the default | Host | Licence |
|---|---|---|---|---|---|---|
| `GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/` | GRACE-FO Level-1B RL04 | `gracefoReading.fetchL1b(days)` | 2020-01-01, archives noLRI, LRI, ACX | 146.8 + 27.6 + 17.3 MB | GFZ ISDC, isdc-data.gfz.de | NASA/JPL, provider's terms, not reviewed |
| `GRACEFO/L1A/RL04/<yyyy>/<yyyy-mm-dd>/` | GRACE-FO Level-1A RL04 | `gracefoReading.fetchL1b(days, Level="L1A")` | 2020-01-01, archives noLRI, LRI | 423.4 + 106.0 MB | GFZ ISDC | NASA/JPL, provider's terms, not reviewed |
| `GRACE/L1B/JPL/RL02/<yyyy>/<yyyy-mm-dd>/` | GRACE Level-1B RL02 (classic) | `gracefoReading.fetchL1b(days, Mission="GRACE")` | 2008-01-01, one archive | 29.7 MB | GFZ ISDC | NASA/JPL, provider's terms, not reviewed |
| `GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/` | AEI alternative LRI1B v52 | none yet (HANDOVER O-16) | - | 312 MB per quarter | data.uni-hannover.de | CC BY 3.0 |

What a day folder holds: every file of the unpacked archives under its upstream name,
and the archive's own MD5 list kept as `checksum.<kind>.md5` (`noLRI`, `LRI`, `ACX`).
An archive that carries no list (the GRACE RL02 archives) gets
`SHA256SUMS_<archive>.txt`, written at download. `gracefoReading.verifyDataPool` reads
both. The archive itself is not kept.

The fetch signature other toolboxes call:

    report = gracefoReading.fetchL1b(days, Mission="GRACE-FO"|"GRACE", ...
        Level="L1B"|"L1A", Release="RL04"|"RL02", Archives=["noLRI","LRI","ACX"], ...
        Digests=[name sha256], DataPool=folder, Downloader=@(url, file) ...)

The AEI product is served as quarterly zip files under resource identifiers that are
not derivable from a date, so there is no fetch for it yet. The files that are in the
pool today sit where timeSeriesPreparation's D-6 put them,
`GRACEFO/L1B/AEI_v52/LRI1B/<yyyy-mm>/`, with a SHA-256 manifest that names those paths;
they are not moved by `MovePool`, because moving them would invalidate that manifest.

### 6.2 Products it reads

| Folder | Owner | Read by |
|---|---|---|
| the four folders of 6.1 | gracefoReading | `readL1b`, `readL1bMulti`, `findL1bFiles` (any folder a caller names) |
| `ITSG/operational/<sat>/<product>/<yyyy>/` | NonGravForces | `readItsgProduct`, `readItsgProductMulti`, `findItsgFiles` |

The readers take file names, so nothing in the library resolves the pool except
`fetchL1b` and the setup.

### 6.3 Test data

From `tests/data/SOURCES.json` (schema 2: each source names its `folder`), downloaded by
`setupGraceFOReading` (`TestData=true`, the default), SHA-256 checked against the
recorded digest of the download, 175.4 MB on an empty pool:

| Source | Folder | Files the tests read | Size |
|---|---|---|---|
| `l1b-2020-01-01` (noLRI archive) | `GRACEFO/L1B/RL04/2020/2020-01-01` | ACT1B, AHK1B, GNV1B, KBR1B, SCA1B of 2020-01-01 | 147 MB |
| `l1b-lri-2020-01-01` (LRI archive) | `GRACEFO/L1B/RL04/2020/2020-01-01` | LHK1B, LRI1B of 2020-01-01 | 28 MB |
| `itsg-kinematic-2020-01-01` | `ITSG/operational/GRACEFO-1/kinematicOrbit/2020` | `GRACEFO-1_kinematicOrbit_2020-01-01.txt.gz`, kept compressed | 0.4 MB |

The ITSG orbit belongs to NonGravForces (section 3). NonGravForces offers no fetch of a
single ITSG file that gracefoReading could call (and gracefoReading does not depend on
NonGravForces), so this toolbox keeps its own download of that one file, written into
the owner's folder under the owner's naming; when the owner's fetch exists, this
download goes (section 4).

The tests look a pool file up in this order: the product folder above, then, for 1.6.0
only, `RawData/tests/realdata/` and the pool root (the old layouts). Files bundled in
`tests/realdata` (MAS1B, THR1B, ACH1B, CLK1B, TIM1B excerpts) are not looked up in the
product folder, where the full published day would shadow the excerpt.

### 6.4 Moving the old folders

`setupGraceFOReading(MovePool=true)` moves each file of 6.3 from
`RawData/tests/realdata/` into its product folder when that folder does not already
hold a file of that name. Nothing is deleted or overwritten, and nothing moves by
default.
