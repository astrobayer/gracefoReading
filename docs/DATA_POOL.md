# The data pool: how and where every toolbox stores its data

This is the astrobayer data-pool convention, approved by the owner on 2026-11-28; sections 4 and 5 as amended by PLAN_USER_DATA_LEAN_CI (2026-11-29, no toolbox downloads). Sections 1 to 5 are the same in every toolbox repository and are copied here verbatim; section 6 is this toolbox's own.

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
| `GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/` | AEI LRI1B | gracefoReading (`fetchAeiLri1b`, new) | orbitintegration |
| `GRACE/L1B/JPL/RL02/<yyyy>/<yyyy-mm-dd>/` | GRACE Level-1B (gets a day folder) | gracefoReading | timeSeriesPreparation |
| `AOD1B/<RL06\|RL07>/<yyyy>/` and `AOD1B/RL06/tides/` | 6-hourly AOD1B and its tide set | orbitintegration | |
| `ITSG/operational/<sat>/kinematicOrbit/<yyyy>/` | TU Graz kinematic orbits | gracefoReading (`fetchKinematicOrbit`, new) | timeSeriesPreparation, NonGravForces, orbitintegration |
| `ITSG/operational/<sat>/<product>/<yyyy>/` | TU Graz reduced-dynamic orbits, attitude, non-conservative forces (every product but `kinematicOrbit`) | NonGravForces | timeSeriesPreparation, gracefoReading, orbitintegration |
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

## 4. One documenting toolbox per product

Each product is documented by exactly one toolbox, its owner: section 6 of that toolbox
names the source, the files and the folder. A toolbox that reads another's product
points to the owner's section 6. No toolbox downloads anything.

## 5. What a setup does

With no arguments, every setup:

1. puts the toolbox on the path and saves it (`Save=true`);
2. builds everything it compiles (MEX gateways) and registers its documentation;
3. checks the pool. For every product the toolbox reads, it prints whether it is there,
   and for each missing one where to download it, which files, and the folder below the
   pool where they go (and whether to unpack them). Without a pool it prints how to set
   `DATAPOOL`. Missing data never make the setup fail.

The tests that run on every change use only small excerpts committed to the
repository. The tests that read the full data in the pool (tag `realdata`) and the
speed tests (tag `speed`) run only when you start them, and a realdata test skips
when its data are absent.

## 6. This toolbox's products

gracefoReading 2.0.0 downloads nothing. The pool root is resolved by
`gracefoReading.dataPool` in the order of section 1; the only old name it reads is its
own `READING_DATA_POOL` (through 2.0.0, with the warning
`gracefoReading:dataPool:legacyVariable`). It never read `E:\DATAPOOL` or another
toolbox's preference, so it does not read them now.

### 6.1 Products it documents

The authority for this table is `+gracefoReading/+internal/poolCatalogue.m`;
`setupGraceFOReading` prints it with `[ok]` or `[missing]` per product, and
`tests/testDataPoolConvention.m` checks that the two agree. Download the days or months
you need from the source, put them in the folder, and unpack them as the last column
says; upstream file names stay unchanged.

| Folder below the pool | Content | From | Files | Then | Licence |
|---|---|---|---|---|---|
| `GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/` | GRACE-FO Level-1B RL04, one day per folder | `https://isdc-data.gfz.de/grace-fo/Level-1B/JPL/INSTRUMENT/RL04/<yyyy>/` | `gracefo_1B_<yyyy-mm-dd>_RL04.ascii.noLRI.tgz`, `gracefo_1B_<yyyy-mm-dd>_RL04.ascii.LRI.tgz`, `gracefo_1B_<yyyy-mm-dd>_RL04.ascii.ACX.tgz` | unpack into the day folder, rename its checksum file to checksum.<noLRI\|LRI\|ACX>.md5, delete the archive | NASA data policy (no restriction; cite the DOI in each file's header) |
| `GRACEFO/L1A/RL04/<yyyy>/<yyyy-mm-dd>/` | GRACE-FO Level-1A RL04, one day per folder | `https://isdc-data.gfz.de/grace-fo/Level-1A/JPL/INSTRUMENT/RL04/<yyyy>/` | `gracefo_1A_<yyyy-mm-dd>_RL04.ascii.noLRI.tgz`, `gracefo_1A_<yyyy-mm-dd>_RL04.ascii.LRI.tgz` | unpack into the day folder, rename its checksum file to checksum.<noLRI\|LRI>.md5, delete the archive | NASA data policy (no restriction; cite the DOI in each file's header) |
| `GRACE/L1B/JPL/RL02/<yyyy>/<yyyy-mm-dd>/` | GRACE Level-1B RL02 (classic), one day per folder | `https://isdc-data.gfz.de/grace/Level-1B/JPL/INSTRUMENT/RL02/<yyyy>/` | `grace_1B_<yyyy-mm-dd>_02.tar.gz` | unpack into the day folder, rename its checksum file to checksum.md5, delete the archive | NASA data policy (no restriction; cite the DOI in each file's header) |
| `ITSG/operational/<sat>/kinematicOrbit/<yyyy>/` | ITSG (TU Graz) operational kinematic orbits, one file per day | `https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/<sat>/kinematicOrbit/<yyyy>/` | `<sat>_kinematicOrbit_<yyyy-mm-dd>.txt.gz` | keep it compressed (the readers read .gz) | none stated; the server's README grants use and asks for an acknowledgment |
| `GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/` | AEI alternative LRI1B v52, one month per folder | `https://data.uni-hannover.de/dataset/aei-lri1b-v52` | `AEI-LRI1B_v52_<yyyy>_q<n>.zip` | unzip, unpack the month's AEI-LRI1B_v52_<yyyy-mm>.tgz into the month folder, delete both archives | CC BY 3.0 (cite doi:10.25835/0aiar7px) |

`<sat>` is `GRACEFO-1`, `GRACEFO-2` (also `GRACE-1`, `GRACE-2`). A day folder holds
every file of its unpacked archives under its upstream name, and the archive's MD5
list as `checksum.<set>.md5`; `gracefoReading.verifyDataPool` reads it. The AEI zip
holds one `.tgz` per month of its quarter; only the months you unpack are needed.

The AEI files already in some pools sit where timeSeriesPreparation's D-6 put them,
`GRACEFO/L1B/AEI_v52/LRI1B/<yyyy-mm>/`, with a SHA-256 manifest that names those
paths; they are not moved by `MovePool`, because moving them would invalidate that
manifest.

### 6.2 Products it reads

| Folder | Owner | Read by |
|---|---|---|
| the Level-1 and AEI folders of 6.1 | gracefoReading | `readL1b`, `readL1bMulti`, `findL1bFiles` (any folder a caller names) |
| `ITSG/operational/<sat>/kinematicOrbit/<yyyy>/` | gracefoReading | `readItsgProduct`, `readItsgProductMulti`, `findItsgFiles` |
| `ITSG/operational/<sat>/<product>/<yyyy>/`, the other products | NonGravForces (its section 6) | `readItsgProduct`, `readItsgProductMulti`, `findItsgFiles` |

The readers take file names, so nothing in the library resolves the pool except the
setup.

### 6.3 Test data

The tests that run on every change read only the excerpts committed in
`tests/realdata` (`tests/realdata/README.md` lists each one's source, licence, the
original's SHA-256 and the cut; `tests/data/make_excerpts.m` cuts them). The realdata
tier, `tests/testRealDataFull.m` (tag `realdata`), reads these full days from the pool
and skips what is absent:

| Folder | Files |
|---|---|
| `GRACEFO/L1B/RL04/2020/2020-01-01` | ACT1B, AHK1B, GNV1B, KBR1B, SCA1B, LHK1B, LRI1B of 2020-01-01 (C or Y), ACH1B of D |
| `ITSG/operational/GRACEFO-1/kinematicOrbit/2020` | `GRACEFO-1_kinematicOrbit_2020-01-01.txt.gz`, kept compressed |

They come from the 2020-01-01 noLRI, LRI and ACX archives and the ITSG file of 6.1.
The tier looks a file up in this order: the folder above, then, through 2.0.0,
`RawData/tests/realdata/` and the pool root (the old layouts).

### 6.4 Moving the old folders

`setupGraceFOReading(MovePool=true)` moves each file of 6.3 from
`RawData/tests/realdata/` into its folder when that folder does not already hold a
file of that name. Nothing is deleted, overwritten or downloaded, and nothing moves by
default.
