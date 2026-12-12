# Third-party notices — gracefoReading

The toolbox code is MIT-licensed (`LICENSE`). The test data committed in
`tests/data/realdata/` are excerpts of published products, or (the classic `.asc`
twins) generated from them; they keep their providers' terms. The list per file,
with its source, the original's SHA-256 and the cut, is
`tests/data/realdata/README.md`. Licences were read on 2026-11-29.

## GRACE-FO Level-1B RL04 (NASA/JPL), and GRACE Level-1B RL02

Files: `ACT1B`, `GNV1B`, `SCA1B`, `KBR1B`, `LRI1B`, `AHK1B`, `LHK1B`, `MAS1B`,
`THR1B`, `ACH1B`, `CLK1B`, `TIM1B` excerpts of 2020-01-01/02, and the classic
GRACE RL02 excerpts of 2008-01-01.

Each GRACE-FO file's header names, in its `license` attribute, the NASA Earth
science data and information policy. NASA's data-use guidance
(earthdata.nasa.gov, "Data Use and Citation Guidance") states that data of a
NASA-led mission without a marked use restriction are licensed CC0, and asks
users to cite the data. Citation: NASA/JPL, GRACE-FO Level-1B JPL RL04,
doi:10.5067/GFJPL-L1B04 (the DOI in each file's `id` attribute); distributed by
PO.DAAC and by GFZ's ISDC.

The classic GRACE RL02 files (binary and generated ASCII, committed since 1.1)
carry no licence attribute. They are NASA/JPL products of a joint NASA/DLR
mission; that the same NASA policy applies is assumed, not read off a
statement for that dataset.

## AEI LRI1B v52

File: `LRI1B_2020-01-01_Y_52.txt` (excerpt).

Creative Commons Attribution 3.0 (data.uni-hannover.de, dataset
`aei-lri1b-v52`). Attribution: Malte Misfeldt, Laura Müller, Vitali Müller
(2022), "Alternative GRACE-FO LRI Ranging Datasets: AEI-LRI1B and AEI-RTC1B
v52", Leibniz University Hannover (LUIS), doi:10.25835/0aiar7px. Changes: only
the first 60 records are kept and `num_records` is rewritten.

## ITSG (TU Graz) operational satellite orbit products

Files: `GRACEFO-1_kinematicOrbit`, `_kinematicOrbitCovariance`,
`_reducedDynamicOrbit`, `_attitude`, `_nonConservativeForces` of 2020-01-01
(first 60 records each, committed since 1.1).

The server's README grants use "for any application" without registration and
asks that publications acknowledge the products; it names no licence and says
nothing about redistribution. Acknowledgment: ITSG, TU Graz, operational
satellite orbit products, Suesser-Rechberger et al. (2022), Adv. Space Res.
69(10), 3559-3570, doi:10.1016/j.asr.2022.03.014. The owner decided on 2026-11-29
to keep these excerpts on that grant, with this acknowledgment (HANDOVER
O-18, closed).

## TN-01 / TN-01a event lists

Files: `TN-01_SOE.txt`, `TN-01a_SCE.txt` (extracts). GRACE-FO technical notes
published by NASA/JPL with the Level-1 data; that the NASA terms above apply is
assumed, as for GRACE RL02.
