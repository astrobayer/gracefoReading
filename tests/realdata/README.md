# Real test data (committed)

Every file in this folder is real published data, cut small, or (the
classic `.asc` twins) generated from it. The fast tests (`testRealData`,
`testItsgProducts`, `testClassicProducts`, `testEventLists`) read only
these files: never the data pool, never the network (2.0.0). The full
published days are read by the realdata tier, `testRealDataFull` (tag
`realdata`), from the user's pool, only when started by hand; it skips
what is absent. Where each full day goes in the pool is in
`docs/DATA_POOL.md` section 6, and `setup_gracefoReading` prints it.

Line endings: the files are published, cut and committed with LF. A
Windows checkout may turn them into CRLF; the readers accept both, and
`testExcerpts` hashes the text with LF line endings.

## Excerpts cut by tests/data/make_excerpts.m

Cut on 2026-11-29 from the owner's pool by
`make_excerpts("E:\DATAPOOL")`: the YAML header byte for byte except
`num_records`, rewritten to the records kept, then the first N records
unchanged. Header fields that describe the full day
(`time_coverage_end` and the like) are kept as published; the readers
must not depend on them. `testExcerpts` checks this table against the
files (name, SHA-256 of the excerpt, size limits, and that a test reads
each one).

| File | Source below the pool | Records kept | Cut | Licence | SHA-256 of the original | SHA-256 of the excerpt (LF) |
|---|---|---|---|---|---|---|
| `ACT1B_2020-01-01_C_04.txt` | `GRACEFO/L1B/RL04/2020/2020-01-01/ACT1B_2020-01-01_C_04.txt` | 120 of 86400 | 1..120 | NASA | `8812ad569488670d1d6aa35183685d853c9fcbfcb1951d073784fb761dc6d5f9` | `e3347c5c309d28ade798fb5596c87b7b8d10df6e68cacfcd7608841d46e91bc7` |
| `GNV1B_2020-01-01_C_04.txt` | `GRACEFO/L1B/RL04/2020/2020-01-01/GNV1B_2020-01-01_C_04.txt` | 60 of 86400 | 1..60 | NASA | `e0386c7fe6ff1c647a9ef965169ade5b8af249ae27ededc4217566fcedc71267` | `2ab4ee3c24ee91f03b93964a6ca6b68962caa0d64b460be0420eff620b0d4e85` |
| `SCA1B_2020-01-01_C_04.txt` | `GRACEFO/L1B/RL04/2020/2020-01-01/SCA1B_2020-01-01_C_04.txt` | 120 of 86400 | 1..120 | NASA | `5c6ac88cbb6882cadb29bc6558171ae0a460cd1fb4ec8a063ee26933ccae24b7` | `a325e31358db576b00a1b43179f2f0f00f0def736a3a55cbee776b9b953117c8` |
| `KBR1B_2020-01-01_Y_04.txt` | `GRACEFO/L1B/RL04/2020/2020-01-01/KBR1B_2020-01-01_Y_04.txt` | 60 of 17280 | 1..60 | NASA | `2fa57353e650e0a92e40515344f8c3cb2dc4e772fa835df6ddd87a3fbef9978b` | `f87303bab784ff4ecdead257d2bfe442528b0a96b61ff8ee905e015df2e60715` |
| `LRI1B_2020-01-01_Y_04.txt` | `GRACEFO/L1B/RL04/2020/2020-01-01/LRI1B_2020-01-01_Y_04.txt` | 60 of 43200 | 1..60 | NASA | `f22d72770d781e2fd57c3b3eb67dd149052375a8b71a110d0317d89e2dc07b13` | `b6ccfb599a3717e1a4415edb50cc6f830469e108804a3501c1ab3cf86a287f72` |
| `AHK1B_2020-01-01_C_04.txt` | `GRACEFO/L1B/RL04/2020/2020-01-01/AHK1B_2020-01-01_C_04.txt` | 120 of 864077 | 1..120 | NASA | `81d7831c775cc5d16bd1f8bec9bbaedc3607776e9a3d899d563ec7214ff943e0` | `9d9fb3315da333c6ba142ed57f4a7190897316d353b5e97bda5b19814cae5357` |
| `LHK1B_2020-01-01_C_04.txt` | `GRACEFO/L1B/RL04/2020/2020-01-01/LHK1B_2020-01-01_C_04.txt` | 600 of 1169274 | 1..600 | NASA | `71260b61800db0bd7bad4b930776885ded1efeb550494815cf19dd7220a38e77` | `a61233fbc9e758dbc942824fb5a97731c8f1b9f056914c91ef43b818d421306d` |
| `LRI1B_2020-01-01_Y_52.txt` | `GRACEFO/L1B/AEI_v52/LRI1B/2020-01/LRI1B_2020-01-01_Y_52.txt` | 60 of 43200 | 1..60 | CC BY 3.0 | `d16e49b7036d9d1843ae723f4d015a30e6f90807f44c7403bb8960cb4807ca5f` | `4e42bc9da41762c7ed1e3688e1999dbe00c4882dd60c3edb973907583ed030e1` |

Why these lengths: 1-2 min of each 1 Hz product, 5 min of KBR1B at 5 s,
2 min of LRI1B at 2 s; AHK1B keeps all 36 declared variables (they are
in the header); LHK1B runs to record 600 so that records 427 and 429,
the first two whose sensor name holds a space (file lines 537 and 539),
are in it. The AEI file was cut from release v52 where timeSeriesPreparation's
D-6 had put it (`GRACEFO/L1B/AEI_v52/LRI1B/`).

**Since 2.2.0** the pool keeps every archive as downloaded
(`docs/DATA_POOL.md` section 2): the "Source" column records where each
original sat when it was cut (the unpacked day folder of the layout before
2.2.0); a recut takes the same file out of its day's archive
(`GRACEFO/L1B/RL04/2020/gracefo_1B_2020-01-01_RL04.ascii.<set>.tgz`) with
`gracefoReading.poolFiles`. The AEI v52 excerpt is **frozen**: the toolbox
reads AEI release v54 from the pool since 2.2.0 and v52 is not kept there,
so `make_excerpts` no longer recuts it. It stays as a committed excerpt
because `testRealData` checks the reader on its real bytes (AEI and JPL
sharing their epochs).

Licences (read 2026-11-29; `THIRD_PARTY_NOTICES.md`):

- **NASA**: each GRACE-FO Level-1B file names in its header
  (`license:`) the NASA data and information policy; NASA's data-use
  guidance makes data of a NASA-led mission without a marked
  restriction CC0, and asks for a citation: the DOI in each file's
  `id` attribute, 10.5067/GFJPL-L1B04.
- **CC BY 3.0**: AEI LRI1B v52, data.uni-hannover.de, cite Misfeldt,
  Müller, Müller (2022), doi:10.25835/0aiar7px.
- **ITSG** (the five `GRACEFO-1_*` files below, committed since 1.1):
  the server's README grants use "for any application" and asks for an
  acknowledgment, but names no licence and says nothing about
  redistribution. The owner decided on 2026-11-29 to keep them,
  with the acknowledgment (HANDOVER O-18, closed).

## The committed files of 1.x

These were cut before 2.0.0, by hand (records and method below):

    MAS1B_2020-01-01_C_04.txt      (~8 KB, the whole published file)
    THR1B_2020-01-01_C_04.txt      (~95 KB, the whole published file)
    ACH1B_2020-01-01_D_04.txt      (~25 KB, trimmed - see below)
    CLK1B_2020-01-02_C_04.txt      (~12 KB, trimmed - see below)
    TIM1B_2020-01-02_D_04.txt      (~10 KB, trimmed - see below)

Which ISDC daily archive (`gracefo_1B_2020-01-01_RL04.ascii.<set>.tgz`)
holds which file, MEASURED by listing the three on 2026-11-07:

    .noLRI  (147 MB)  ACT1B, AHK1B, GNV1B, KBR1B, SCA1B
    .LRI    (28 MB)   LHK1B, LRI1B
    .ACX    (17 MB)   ACH1B

**A committed fixture could be shadowed, and one of them was** (1.x).
Until 2.0.0 the lookup was pool first, this folder second, so a
full-day file of the same name in the pool replaced the trimmed
extract: on CI run 35707090459 `testACH1B` read 86 400 records where it
asserted 120. The fast tier no longer reads the pool, so this cannot
happen any more; `testACH1B` keeps deriving its length-dependent
expectations from the record count.

**The two clock fixtures (issue #29)** are 60 records each of the
published 2020-01-02 files, header and record text byte for byte, with
only `num_records` rewritten. They were copied from the runner's
DATAPOOL (`GRACEFO\L1B\...\2020-01-02\`) by a scan that printed
them as base64 in the CI log of PR #31:

- `CLK1B_2020-01-02_C_04.txt` - records 1..60. The only CLK1B product
  whose time tag is the single column `rcv_time`; its first epoch is
  written twice.
- `TIM1B_2020-01-02_D_04.txt` - records 7862..7921 of 10 800. Records
  11..41 of the extract (7872..7902 of the day) carry receiver time 0
  and qualflg bit 3, "Receiver Time mapping not defined".


# ITSG (TU Graz) satellite orbit products

`testItsgProducts.m` reads the five files below from this folder. They
are bundled and the suite therefore covers the real GROOPS dialect
without any external data:

    GRACEFO-1_kinematicOrbit_2020-01-01.txt            (~16 KB)
    GRACEFO-1_kinematicOrbitCovariance_2020-01-01.txt  (~11 KB)
    GRACEFO-1_reducedDynamicOrbit_2020-01-01.txt       (~16 KB)
    GRACEFO-1_attitude_2020-01-01.txt                  (~8 KB)
    GRACEFO-1_nonConservativeForces_2020-01-01.txt     (~7 KB)

**These are trimmed.** Each is the first 60 records of the published
file with the record-count line changed from 8640/8641 to 60 so the file
stays self-consistent. Header lines and record text are byte-for-byte as
published — nothing was reformatted, and the 18-decimal time tags are
untouched. That is what makes them usable as format evidence; they are
not a substitute for the full day.

One property does NOT survive the trim: the kinematic products are
corrected for receiver clock errors and their sampling is not constant,
but the departures from 10 s (up to ±291 ns over a day) first occur well
past record 60. `testRealDataFull/testFullDayKinematicJitter` (realdata tier) covers that and needs
the complete file, so put the published original into the pool, in
`ITSG/operational/GRACEFO-1/kinematicOrbit/2020/`, to enable it:

    GRACEFO-1_kinematicOrbit_2020-01-01.txt            (~2.2 MB)

Obtain them from
https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/GRACEFO-1/,
which serves them gzip-compressed only (`kinematicOrbit/2020/...txt.gz`;
the `.txt` URL is 404). They need not be expanded: the fixture lookup
(`testRealDataFull.resolveFixture`) accepts `<name>.gz` beside `<name>`, and
the readers read `.gz` directly.

The frame and the time system are **not** in these files. They come from
the server's `README.txt` and `README_referenceFrames.txt`, which is why
`aux.frameSource` exists — see `readItsgProduct`.


# Hybrid transplant accelerometer (ACH1B, GRACE D)

    ACH1B_2020-01-01_D_04.txt      the first 120 records of the
                                   published day, `num_records`
                                   rewritten to 120

Satellite **D** and not C: D is the one whose accelerometer failed, and
therefore the one the ACU + ACS + ACM + AC0 transplant exists for.

The complete published file was read before the extract was cut, and
three properties come from it rather than from the 120 records:

* 86 400 records, first epoch MJD 58849 0 s, last 86 399 s;
* twelve declared variables and **nine** observation columns — exactly
  the columns of classic ACC1B, which is independent confirmation of
  the classic layout measured below;
* `ang_accl_x/y/z` are identically **zero in all 86 400 records**. The
  transplant supplies linear accelerations only; the angular columns
  are declared, so the reader must still return them.

`testACH1B` passes on either file. Its length-dependent expectations
are derived from the record count - at 1 Hz from midnight with no gap,
the last epoch is fixed by the count alone, which is a *stronger*
statement on the full day than on the extract - and everything else
(the twelve declared variables, the nine observation columns, the
satellite identifier, the first record's accelerations, the zero
angular columns) is asserted outright because it does not depend on
how many records were kept.


# Classic GRACE (RL02, 2008-01-01) — binary products

`testClassicProducts.m` reads these eight bundled files. They are the
evidence that discharged obligation **O-1**: until 2026-09-22 the
classic column layouts were assumed from the GRACE Level-1B handbook
and no real classic file existed in this repository.

    ACC1B_2008-01-01_A_02.dat      78 bytes/record
    SCA1B_2008-01-01_A_02.dat      47
    GNV1B_2008-01-01_A_02.dat     103
    KBR1B_2008-01-01_X_02.dat      93   (the A+B link, satellite token X)
    THR1B_2008-01-01_A_02.dat     179
    MAS1B_2008-01-01_A_02.dat     variable, prod_flag driven
    MAG1B_2008-01-01_A_02.dat      63
    AHK1B_2008-01-01_A_02.dat      variable, 4-byte prod_flag driven

**These are trimmed.** Each is the first 40 records of the published
file, with the `NUMBER OF DATA RECORDS` header record rewritten to 40 —
padded back to the 80-character record width so the header keeps its
shape. Every other header record, and every data byte kept, is exactly
as published.

Two header fields therefore still describe the **full** published file
and not the extract: `FILESIZE (BYTES)` and `TIME LAST OBS`. That is
deliberate. The reader must not depend on either — it checks the record
count against the data section instead — and leaving them as published
is what proves it does not.

ACC1B's nine columns have a second, documentary witness. The GRACE
Level-1B **ATBD** (JPL D-27672, §3.1.4 step 8) says `ACC_1B` carries
"the six components of compressed ACC data (3 linear and 3 angular
accelerations), the fit residuals and quality flags" — six plus three,
stated by a document that never mentions a byte. Step 6 says why there
are *three* residuals and not six: they are compressed minus
uncompressed **linear** acceleration at the integer second, flagged
above 10 µm/s², the same threshold the GRACE-FO ACH1B header gives for
`qualflg` bit 2. The ATBD holds no record formats otherwise, so it
names nothing here — it only agrees.

The layouts were derived from these files rather than from a handbook,
and each was checked against a quantity it must reproduce: the
quaternion norm (SCA1B), the orbit radius and speed (GNV1B), the
agreement between the range-rate column and the derivative of the
biased range (KBR1B), and the agreement of the thruster- and tank-based
spacecraft masses (MAS1B). `tests/python_reference/classic_reference.py`
is the independent decoder the golden numbers come from; run it to
regenerate them:

    python3 tests/python_reference/classic_reference.py tests/realdata

## MAG1B and AHK1B

**MAG1B is supported since 2026-09-22.** Its 63-byte record is
measured — 86 400 records over a 5 443 200-byte data section is 63.0
bytes each, and no other field count fits at these widths — and its
eighteen columns are **named from the GRACE Level-1B Data Product User
Handbook v1.3 (JPL D-22027), section 6.8, pages 38–39**, which is in
hand. That is the whole difference from the situation obligation O-1
records: the earlier layouts were recalled from that handbook, these
are read out of it. The measured magnitudes then have to agree, and do:
|B| is 18.3–54.5 µT on GRACE A and 19.5–54.4 µT on GRACE B over the
full day — the geomagnetic field at 480 km — the six magnetorquer
currents stay inside the 120 mA `torque_cal` full scale, and the three
`MF_BCal*` calibration columns are constants (54, 54, 53).

**AHK1B is supported since 2026-09-22 too**, and it was the hardest of
the eight. Neither the handbook (no chapter-6 entry) nor the ATBD (no
record formats at all) describes it. What does is the **JPL GRACE
Level-1 read software**, `GraceReadSW_L1` release 2010-03-31 — the
producer's own reference implementation, where `GRACEiolib.h` types
`AHK1X_t` as `ACC1A_t` and `ReadACC1AFRecord.c` walks the `prod_flag`
bit by bit. Nothing from that archive is vendored here: it was used to
read, and the real files were used to check.

Two things make AHK1B unlike every other classic product, and are why
no single file could have revealed it:

* its `prod_flag` is **four bytes**, addressing 29 conditional columns
  rather than 8;
* those columns do **not share a type** — seven `double`, eighteen
  `single`, then `uint8`, `uint16`, `uint8`, `int32`.

The walk consumes the data section **to the byte** on four independent
files: JPL's own 2003 RL00 samples for GRACE A and B, and the RL02
files of 2008-01-01 for A and B. The oracle is the named supply rails,
which have to come out at nominal or some width is wrong: +15 V at
14.91, −15 V at −14.90, +5 V at 5.05, +48 V at 50.18, −48 V at −50.39,
with four electronics temperatures between 17 and 52 °C.

The bundled extract is deliberately cut to span **both** `prod_flag`
patterns the day uses: 34 records carry the short set and 6 carry the
long one that adds the temperatures, the rails and the status byte, so
the NaN pattern for absent columns is exercised too.

## The ASCII variant (`.asc`)

Four of the bundled binaries have an ASCII twin:

    ACC1B_2008-01-01_A_02.asc      an ordinary fixed record
    MAG1B_2008-01-01_A_02.asc      the column-order deviation
    MAS1B_2008-01-01_A_02.asc      an 8-bit prod_flag
    AHK1B_2008-01-01_A_02.asc      a 32-bit prod_flag, bit-string status

**They are generated, not published**, by
`tests/python_reference/classic_ascii.py` from the bundled binary files
— the owner's own data, rendered in the producer's own format. That
generator is **verified byte-identical** to the JPL Level-1 read
software's `Bin2AsciiLevel1` output on all eight products of its 2003
sample set, every record, no difference at all:

    python3 tests/python_reference/classic_ascii.py --verify <RELEASE_dir>

Nothing from that archive is in this repository; it is the oracle.

### The ASCII variant is *not* the binary columns as text

That assumption is what the old `classicExperimental` warning was
hedging, and it was wrong in two places:

* **MAG1B prints `GRACE_id` before `time_ref`** — the opposite of its
  binary record, and of every other classic product. Read in binary
  order the two characters come back exchanged, which no numeric check
  would ever catch. (`WrAsciiMAG1XFRecord.c` passes `string1, string2`
  where its THR1B sibling, holding the same two variables, passes
  `string2, string1`.)
* **AHK1B writes `status` as eight bit characters**, not a number. Read
  as a decimal it is 10 111 111 instead of 191. The reader decodes it
  back to its value rather than exposing a bit string, because the
  column is *conditional* — absent in 34 of the 40 records — and a bit
  string cannot express "absent" the way `NaN` can.

Both now come from `classicLayout` (`asciiNames`, `asciiBitString`), so
the ASCII path reads them rather than assuming them.

### One thing the ASCII variant loses

It is **not lossless for AHK1B's single-precision columns**: the
producer writes them with `%.10g`, so they come back within **3.3e-10**
relative of the binary value rather than exactly. Its one double column
(`bias_vol`) uses `%.16g` and is exact, as is every column of the other
three products. The acceptance test uses those two tolerances and not
one loose one.

## Release 03

RL03 publishes only two of these products (plus the ACT1B transplant
archive, which is not bundled). Both are here, trimmed the same way:

    SCA1B_2008-01-20_A_03.dat      47 bytes/record, 1 Hz
    KBR1B_2008-01-01_X_03.dat      93 bytes/record, 5 s

The record layouts are **identical to RL02**, measured. The RL03
KBR1B is of the same day as the RL02 one, which makes the pair the
strongest single piece of evidence for that layout: decoded with one
table, the two files agree **bit for bit** on `biased_range`,
`range_rate`, `range_accl`, `iono_corr` and all four SNRs, and differ
only in the reprocessed `ant_centr_corr` — by 1.7 micrometre — and in
`qualflg`. A wrong offset could not produce that pattern.

Two differences are properties of the product rather than the layout:
RL03 SCA1B samples at 1 Hz where the RL02 file samples at 5 s, and its
`sca_id` uses head codes 1, 4, 5, 6, 7 and 8 where RL02 uses 1, 2 and
4. The `sca_id` ↔ `qualflg` bit 3 correspondence that holds on the
RL02 file therefore does **not** generalise: on the RL03 day it holds
in 57 % of records. It is evidence about those bytes, not a law.

# Official event lists (TN-01, TN-01a)

`testEventLists.m` reads these two:

    TN-01_SOE.txt      sequence of events, machine-readable
    TN-01a_SCE.txt     spacecraft events, the operators' log

Both are **extracts** of the published lists. TN-01 keeps the leading
default rows — which carry the `x`-disabled lines and the QSA
quaternions — followed by a block containing manoeuvre (`MANV`) rows.
TN-01a keeps its eight header comment lines and the first days, which
between them show several entries under one date and wrapped
continuation lines.
