# HANDOVER — gracefoReading

**Revision 8.16 · 2026-12-29 · toolbox 6.1.0 → 6.1.1 on `claude/fast-numbers`: the text reader converts its numbers 2 to 3 times faster, the values bitwise the same; status in A. Revision 8.15 · 2026-12-21 · CI only, no version change: the pull-request job `local` runs on ci-actions v3.1.0 with `records-only: HANDOVER.md, CHANGELOG.md` and `actions: read` (the owner, 2026-12-19: "Do 1 to 5", item 2). A commit that changes only these two files since MATLAB last ran green on the pull request runs the static script (which still rebuilds and compares the guide, whose release table reads CHANGELOG.md) and skips MATLAB. No MATLAB test reads either file. First run at `96e2d4a`: the step ran, found no earlier green commit, MATLAB ran, green. The next commit, `f1f6f80` (this revision, HANDOVER only): static script green, both MATLAB steps skipped, the job green in 45 s.**

**Revision 8.15 · 2026-12-21 · toolbox 6.0.3 → 6.1.0 on `claude/logbook`: messaging through the carried logbook, options `FileID` and `ShowOnScreen` (ci-admin R8); status in A. Revision 8.14 · 2026-12-19 · toolbox 6.0.2 → 6.0.3 on `claude/guide-document-compare`: CI compares the guide's document, not its bytes (`tools/pdfSame.py`); 6.0.2 was merged as PR #9 (`550ebda`), its byte check green on A8 at `06492c8`. No function changes; status in A.**

**Revision 8.13 · 2026-12-19 · toolbox 6.0.1 → 6.0.2 on `claude/reproducible-guide`: the user guide PDF is reproducible (dated by `Contents.m` through `SOURCE_DATE_EPOCH`, reportlab pinned in `tools/docs-requirements.txt`), and CI compares it byte for byte as it does `html/` (the owner, 2026-12-19: "Do 1 to 5", item 5). No function changes; status in A.**

**Revision 8.12 · 2026-12-19 · records only: 6.0.0 merged as PR #6 (`08a590f`) and 6.0.1 as PR #7 (`defb559`), both tagged; 6.0.1's run on matthiaspc, 362 / 0 / 0 at `6892298`. No version change.**

**Revision 8.11 · 2026-12-18 · toolbox 5.0.1 → 6.0.0 on `claude/options-standard` (every option through the common options engine: the options standard of the astrobayer toolboxes, wave 1; status in A, decision in F). 5.0.1 was merged as PR #5 (`a48a6da`).**

**Revision 8.10 · 2026-12-18 · toolbox 5.0.0 → 5.0.1 on `claude/engine-1.1.1` (the common options engine 1.1.1: no change of behaviour here; status in A). 5.0.0 was merged as PR #4 (`57c2e84`, 2026-12-17).**

**Revision 8.9 · 2026-12-17 · toolbox 4.2.0 → 5.0.0 on `claude/options-engine-readers` (the options of the five readers through `gracefoReading.options` and the common options engine; status in A, decision in F)

**Revision 8.6 · 2026-12-11 · toolbox 3.1.1 → 4.0.0 on `claude/unified-setup-4.0.0` (one setup `setup_gracefoReading`, one test entry point `runTest_gracefoReading`, absolute paths only, nothing looks the pool up; `docs/DATA_POOL.md` sections 1, 4, 5 revised and approved by the owner 2026-12-11)** · *Revision 8.5 · 2026-12-02 · toolbox 2.2.0 → 2.3.0 on `claude/download-l1a-l1b` (`downloadL1a`/`downloadL1b`, ISDC over HTTPS, all or update; ACX2 in the catalogue)* · *Revision 8.4 · 2026-12-01 · toolbox v2.1.1 → 2.2.0 on `data-pool-as-downloaded` (the pool as downloaded: `gracefoReading.poolFiles`, archives read in place, AEI LRI1B v54; `docs/DATA_POOL.md` sections 1 to 5 as revised 2026-12-01)*

The single point of truth for this repository. Where this document and a
general engineering habit disagree, this document is right. Read it
before any code, and do not start from memory of a previous session.

`README.md` is the user-facing description (what the toolbox does, how to
install it). This file is the developer record: status, decisions,
obligations, and what a next session would be wrong for not reading.
The design of the preprocessing pipeline built on this reader lives in
`astrobayer/timeSeriesPreparation`: `docs/CONCEPT.md` (decisions in its
section 11) and `docs/GUIDE.md` (order of work and procedures). This toolbox
gains no preprocessing code from it. Facts live in one place, never in two.

---

## A. Status — measured, not asserted

| | |
|---|---|
| Version (branch) | **6.2.1 on `claude/unreadable-test-file`** (2027-01-01; the owner: "Go", on a pull request that makes the test runner fail when a test file cannot be read): `+internal/checkTestFiles` in `runTest_gracefoReading`, CHANGELOG, decision in F. The gap was shown on matthiaspc: with a syntax error in `testUtilities.m` the fast tier of 6.2.0 was green with 353 tests, and `tools/sourceIntegrity.py` had no finding. **Predicted** fast **376** (375 + 1 in `testRunTest`). **Measured**: CI and matthiaspc (R2026a, scratch clone, `Save=false`) fast **376 / 376** (`6002f0f`); on matthiaspc, with the same syntax error put into `testUtilities.m` again, the run stops with `gracefoReading:runTest:unreadable` and names file, line and reason. Not run: the deep tier |
| Version (merged) | **6.2.0, merged as PR #14 (`78d39d2`), was on `claude/keep-what-is-asked`** (2027-01-01; the owner: "Review the routes for temporary data that is not deleted after processing. The harddisk was filled which should not happen", and "Yes" to keeping only the products asked for): CHANGELOG, decision in F. Predicted fast **375** (373 + 2 in `testPoolFiles`). **Measured** on matthiaspc (R2026a, scratch clone, `Save=false`): fast **375 / 375**; the real day 2020-01-05 from a fresh pool against the full cache: ACT1B, ACH1B, SCA1B, GNV1B, THR1B, KBR1B, LRI1B of C, D and Y the same to the bit, cache **0.122 GB** instead of 1.037. |
| Version (merged) | **6.1.1 on `claude/fast-numbers`** (2026-12-29; the owner, 2026-12-28: "Fix the issue in other toolboxes as well. You are allowed to open PRs and merged if CI is green. Ensure no loss of precision."): `str2double` was 73 % of reading a day of Level-1B (routeB, three days, profiled). `+internal/tokensToDouble` converts a column of plain decimal tokens with `double(string)` and everything else with `str2double`; both give the nearest double. GNV1B, ACT1B, SCA1B, KBR1B of 2020-07-01 read bitwise as with 6.1.0, 2 to 3 times faster. **Predicted**: fast tier 373 (372 + 1, `testTimeAccuracy/testTokensAreStr2doublesNumbers`). **Measured on matthiaspc** (scratch clone, 2026-12-28): 373 / 0 / 0. CI on A8: the pull request's run. |
| Version (merged) | **6.1.0, merged as PR #12 (`0a92221`), was on `claude/logbook`** (2026-12-21; the owner: "Adopt for all messaging in all repos the attached function for messaging. fileID and showOnScreen become Options in every function that prints messages on the screen"; ci-admin R8, ci-admin #72): CHANGELOG 6.1.0. The owner's `logbook` carried as `+gracefoReading/+internal/logbook.m` (prints with `%s`), `tests/tLogbook.m` (7), `tests/tOptionsConformance.m` 1.3.0 (9, +3); `FileID`, `ShowOnScreen` on the three download functions, `verifyDataPool`, setup and runTest; `tools/auditHelp.py` leaves the two new carried files out. **Predicted**: fast tier + 10. **Measured on matthiaspc** (scratch clones, every setup `Save=false`, `pathdef.m` unchanged): at `5135eeb` 372 run, 370 passed, 2 failed - `testDocConsistency` read the carried `logbook.m` and `tLogbook.m` against this repository's help standard; they join its carried list at `1da079b`, where **372 / 372 passed** (362 + 10, as predicted). A8 at `f60b2f0` refused the guide PDF (`pdfSame`: object 140 differs): `tools/generate_guide.py` builds its version history from `CHANGELOG.md`, and the committed guide predated the last CHANGELOG edit; rebuilt (the commit message of that rebuild names HANDOVER by mistake). |
| Version (earlier) | **6.0.3 on `claude/guide-document-compare`** (2026-12-19): the CI script compares the guide's DOCUMENT with the committed one (`tools/pdfSame.py`: every object's dictionary without `/Length`, its stream inflated, the trailer without `/ID`) instead of its bytes. Why: reportlab deflates with the zlib of the Python that runs it. Measured the same day: the guide built on matthiaspc (Python 3.13.15, zlib 1.3.1) differs in bytes from the container's (3.13.18, zlib-ng) and holds the same document; A8 (3.15.2) happened to give the container's bytes for this guide (6.0.2 green) but not for referenceSystem's manual, whose byte check failed with nothing changed. PATCH, no function changes. |
| Version (merged) | **6.0.2, merged as PR #9 (`550ebda`, 2026-12-19); was on `claude/reproducible-guide`** (2026-12-19): the user guide PDF is reproducible. `tools/generate_guide.py` sets `SOURCE_DATE_EPOCH` to the date of `Contents.m` (a caller's value wins), which reportlab takes for `/CreationDate`, `/ModDate` and `/ID`; `tools/docs-requirements.txt` pins reportlab 5.0.1, and the CI script installs from it and runs `git diff --exit-code -- html/ docs/gracefoReading_Guide.pdf` (before: `html/` only, "the PDF is binary and timestamped"). Measured in the container: two builds byte-identical. PATCH: no function changes, the count unchanged. CI on A8 at `06492c8`: green (the guide's bytes equal there). |
| Version (merged) | **6.0.1, merged as PR #7 (`defb559`, 2026-12-19), tagged v6.0.1; was on `claude/entry-1.3.0`** (2026-12-19): the common entry helper `optionsEntry` 1.3.0 (ci-admin #69; the owner, 2026-12-19: "Yes go ahead"): a call of small name-value pairs alone, or of a stamped struct alone, is answered from a memo of the struct the engine returned for the same input (not for a derived default, a former name or a failed call); `tests/tOptionsConformance.m` re-pinned. PATCH: no result changes, the count unchanged. Static gates in the container. matthiaspc (R2026a, scratch clone at `6892298`, the head that was merged, `runTest_gracefoReading()`): **362 / 0 / 0, GREEN**, `pathdef.m` unchanged (17-Dez-2026 06:41:41). CI on A8 at `6892298`: `local / MATLAB local` green. |
| Version (merged) | **6.0.0, merged as PR #6 (`08a590f`, 2026-12-19), tagged v6.0.0; was on `claude/options-standard`** (2026-12-18): every function with name-value options takes them through the common options engine (ci-admin `docs/OPTIONS_STANDARD.md`, draft PR ci-admin #67; F). The front is `gracefoReading.optionSet`; `gracefoReading.options` stays one MAJOR as an alias that warns (`gracefoReading:options:deprecatedFront`). The thirteen functions that kept their own declarations in 5.0.x (`checkQuaternionNorm`, `dataPool`, the three downloads, `findGaps`, the two finders, `poolFiles`, `readEventList`, `readGroopsInstrument`, `verifyDataPool`, `writeGroopsInstrument`) are generated from their arguments blocks by ci-admin's `convertToEngine.py` (`tools/optionsTypes.json`: 7 decisions by hand); every function enters through `gracefoReading.internal.optionsEntry`; the schemas of all sixteen targets are in `+gracefoReading/private/optionsSchemas.m` (the readers' three moved from `+internal/`). The three drifts of 5.0.0's list are fixed: every `'DateRange'` defaults to `datetime.empty` (the downloads had `[]`; `[]` is still accepted, engine 1.3.0); the four deprecated names (`'Progress'`, `'Archives'`, `'NominalRate'`, `'Format'` twice) are aliases in the schema, so the engine maps them, warns `gracefoReading:options:deprecatedName` (they were silent since 2.6.0) and refuses one with its new name as `gracefoReading:options:duplicateName` (it was `<function>:conflictingOptions`); `readEventList` offers `'TimeFormat'` `"gpsns"`, exact against the token's digits. The carried files are at engine 1.3.0 / entry 1.1.0 with `tOptionsConformance`; `auditHelp` and `testDocConsistency` leave them out. Predicted fast **360** = 346 (main, 5.0.1) + 4 (`tOptionsEngine` 36 → 40, engine 1.3.1) + 6 (`tOptionsConformance`) + 3 (`testOptions` 13 → 16) + 1 (`testEventLists`). First run on the owner's host (R2026a, scratch clone of `1618716`, engine 1.3.0, `runTest_gracefoReading()`): **349 / 10 / 0 of 359**, the count as predicted then; main measured the same evening **346 / 0 / 0**. The ten: the engine did not refuse a name given as a pair with its former name (1.3.1 now does; six tests), `verifyDataPool`'s `'Manifests'` checked by a validator in the schema (a `Kind` now, so the identifier stays `gracefoReading:path:notAbsolute`), `readL1bDay` checking `'OutDir'` again in its body (removed: R6), the front's help naming a file `options.m` (read as an option by `testOptionsDocumentDefaults`), and `findL1bFiles(..., 'DateRange', 738000)` now `gracefoReading:options:badType`. Second run (`6ff0373`, same host, engine 1.3.1): **360 / 0 / 0, GREEN**, as predicted, 64 s of test time, `pathdef.m` unchanged (17-Dez-2026 06:41:41). Since then only the merge loop's variable is renamed (`dataName`; `5b7525f`), no behaviour of this toolbox's functions changes. Engine 1.3.2 since (a scalar given for a fixed size is expanded, as an arguments block does; one more carried test): third run predicted **361**; engine 1.3.3 one more carried point (an unknown name of a target without options), so **362**. Third run (`ab168e0`, matthiaspc, scratch clone): **362 / 0 / 0, GREEN**, 66 s of test time. CI on A8 at `44b35c4`: the new carried point failed (a 1x0 against a 0x1 empty), fixed in `ab168e0`. Static gates: sourceIntegrity 93 / 0, auditHelp 87 clean, `html/` regenerated (22 function pages). MATLAB: below once run. |
| Version (branch) | **5.0.1 on `claude/engine-1.1.1`** (2026-12-18): `+gracefoReading/private/optionsEngine.m` and `tests/tOptionsEngine.m` are the common engine 1.1.1 (SHA-256 `ed62e8a92ffe...`; 1.1.0 lost a preset's values under a struct that gives part of a set of sub-options; found in NonGravForces 4.0.0). This toolbox declares no preset, so its behaviour is unchanged; the carried test has one test more. Predicted fast **346** (345 + 1). The static gates here: clean. MATLAB: the pull request's CI run. |
| Version (merged) | **5.0.0, merged as PR #4 (`57c2e84`), was on `claude/options-engine-readers`** (2026-12-17): the options of the five readers (`readL1b`, `readL1bMulti`, `readItsgProduct`, `readItsgProductMulti`, `readL1bDay`) declared once in `+internal/optionsSchemas.m` and completed and checked by `gracefoReading.options` through the common options engine `+gracefoReading/private/optionsEngine.m` 1.1.0, carried word for word (F, CHANGELOG 5.0.0). Predicted fast **345** (297 + `testOptions` 13 + `tOptionsEngine` 35). Measured on the owner's host (R2026a Update 4, a clone of the branch in `%TEMP%\optEngine\gfr`, `setup_gracefoReading('Save', false)`, `runTest_gracefoReading()`): the first run at `03a31cb` **343 / 2 / 0** of 345 - the count as predicted; the two failures were `testEveryPublicFunctionHasHtmlPage` (the page of `options` not yet generated) and `testHelpIsReachableForEveryPackageFunction` (a private function has no dotted name; the test now leaves `private/` out) - then at `8b2e8d0` **345 / 0 / 0**, 41.5 s of test time, `pathdef.m` unchanged (17 Dec 06:41:41, 49106 bytes) before and after. Deep, same clone and head, in a detached MATLAB (`runTest_gracefoReading("deep", 'DataPool', "E:\DATAPOOL")`): **355 / 0 / 0** (345 + the 10 of `testRealDataFull`), 634.1 s of test time, `pathdef.m` unchanged. Code Analyzer: no issue in the new or changed files (five older ones in `classicLayout`, `extractArchive`, `parseHeaderVariables` stand). sourceIntegrity 90 / 0, auditHelp 88 clean, `html/` regenerated (21 function pages) and byte-identical on a second run. The engine alone, in a scratch toolbox on the same host: 35 / 35, its hash equal to Python's `hashlib` for two canonical texts; a stamped struct costs 0.4-1.0 ms per call (measured with engine 1.0.0). CI tier (PR #4, A8, R2026a, `local / MATLAB local`): the first run, head `2bf9c9f`, **344 / 1 / 1** of 345 - `testOptions/testTargetsAreTheThreeOptionSets` called `struct2array`, which is not base MATLAB (the owner's host has it in `toolbox\shared\measure`, A8 does not; the green local runs could not see it); `struct2cell` instead, and head `60c7bc9` **345 / 0 / 0**, 89.1 s of test time, job 2 min 38 s |
| Version | **3.0.0 on `main`, tagged v3.0.0** (PR #60, merged 2026-12-04 01:40; `poolFiles:missingArchive`, one version authority, convention amended). PR #60 merged with the temporary `tests/testZzExampleProbe.m`, so v3.0.0 ships that test; it is removed on `main` after v3.0.0 (no version bump: a test file, no change to the toolbox) |
| Version (branch) | **4.2.0 on `claude/day-file-4.2.0`** (2026-12-15): `gracefoReading.readL1bDay`, every Level-1B product of one day and satellite (C, D, or Y for the pair's products) read from the day's archives and kept as ONE `.mat` file per day and satellite (F, CHANGELOG 4.2.0). Predicted fast **297** (288 + `testReadL1bDay` 9), deep **307** (+ `testRealDataFull/testDayFile`). Measured on the owner's host (R2026a, a clone of the branch in `%TEMP%`, head `788843a`, `runTest_gracefoReading("deep", 'DataPool', "E:\DATAPOOL")`): **307 / 0 / 0**, 633.8 s, of which `testDayFile` 449 s (the three day files of 2020-01-01 with every product, written and loaded again); `pathdef.m` not written. First run of `testReadL1bDay` 0 / 9: `save` wrote the part file under the name given (it ends in `.part`, an extension) and `movefile` looked for `.part.mat`; the part file is now `<name>.part.mat`. The real day 2020-01-05 then showed the reports (`.rpt`) and `GPS1B_*.rnx` beside every product in the archives, read and named as skipped (`badHeader`): the pattern is now `*.txt`, and `makeDay` of the test puts two reports into its pool (**fault found by the real day, not by the tests**). Measured there: C 200 s, 68 MB, 16 products; D 229 s, 83 MB, 22; Y 5 s, 3.4 MB, 2; reuse 3 / 6 / 0.3 s; `GPS1B` (C, D) and `IHK1B` (C) are refused by `readL1b` (`columnMismatch`) and skipped - O-20. sourceIntegrity 84 / 0, auditHelp 83 clean |
| Version (branch) | **4.1.1 on `claude/layout-4.1.1`** (2026-12-12): the common repository layout (ci-admin `docs/REPO_LAYOUT.md`; CHANGELOG 4.1.1): `ci/` and `docsrc/` into `tools/`, `doc/` into `docs/`, `tests/realdata` into `tests/data/realdata`, `tests/python_reference` into `tests/oracles`, `LICENSE.txt` into `LICENSE`, a `CLAUDE.md`. No function changes; the test count stays. |
| Version (branch) | **4.1.0 on `claude/bare-file-names-4.1.0`** (2026-12-11): a reader also takes a bare file name on the MATLAB path (F, CHANGELOG 4.1.0). Predicted fast **288** (287 - 1 + 2 in `testAbsolutePaths`); measured on the owner's host (R2026a, a copy in `Downloads\gracefoReading-pilot`) through `runTest_gracefoReading`: **288 / 0 / 0**, path restored, `pathdef.m` not written. The first run failed: `true` is not a literal an arguments block admits as a validator input; the mode is the text `"exist"`. sourceIntegrity 82 / 0, auditHelp 81 clean, `html/` regenerated. CI tier: the PR's run |
| Version (branch) | **4.0.0 on `claude/unified-setup-4.0.0`** (2026-12-11), the pilot of the unified setup, test and data rules (see F and CHANGELOG 4.0.0; `docs/DATA_POOL.md` section 6.4 is the before/after table). Predicted fast **287**, deep **296**. Measured on the owner's host (R2026a Update 4, Windows, a copy of the branch in `Downloads\gracefoReading-pilot`) through `runTest_gracefoReading`: fast **287 / 0 / 0** (37.0 s); deep with `DATAPOOL` cleared and no `'DataPool'` **287 passed, 9 filtered, 0 failed**; deep with `'DataPool', "E:\DATAPOOL"` and `DATAPOOL` cleared **296 / 0 / 0** (154.7 s). Path restored after each run, `pathdef.m` not written. The first fast run missed (273 / 14, two defects of this change, fixed; CHANGELOG). Static gates: sourceIntegrity 80 / 0, auditHelp 79 clean, `html/` regenerated. The dependency check of the setup has no row here and is not exercised. CI tier: the PR's run |
| Version (branch) | **3.1.1 on `claude/d27-representatives`** (2026-12-10): D-27 representatives and check 5 (see F). Tests: no test added or removed; fast tier predicted **275 / 0 / 0**, measured **275 / 0 / 0** on A8 (PR #67, head `adb145d`, job 2 min 45 s, 104.5 s of test time; sourceIntegrity 77 / 0, auditHelp 76 clean) and on the owner's host (R2026a, a clone of the branch in `%TEMP%`, `DATAPOOL` and `READING_DATA_POOL` cleared, `runCI('Coverage', false)`) |
| Version (branch) | **3.1.0 on `claude/download-itsg`** (2026-12-05): `downloadItsg` and the catalogue product `ITSG-covariance` (TU Graz ITSG daily products over HTTPS, all or update). Fast tier **275 / 0 / 0** on the owner's machine (R2026a Update 4, Windows, fresh clone of the branch, `runCI('Coverage', false)`); one real download of GRACEFO-1 kinematicOrbit + covariance of 2020-01-01 from ftp.tugraz.at into a temporary pool: both `downloaded`, a second run both `current`, the orbit's first 60 records equal `tests/realdata/GRACEFO-1_kinematicOrbit_2020-01-01.txt` exactly. |
| Tests (3.0.0, CI tier) | **fast 267 / 0 / 0** with the example probe (CI run 47243151172, head `7961448`, A8, R2026a): **265 / 0 / 0** without its two tests (264 + `testUtilities/testVersionComesFromContents`). **Every help EXAMPLE runs:** 42 of 49 blocks RAN, 7 SKIPPED because they need the network or a data pool (`Contents`, `downloadL1a`, `downloadL1b`, `poolFiles`, `verifyDataPool`, `isdcDownload`, `isdcTransport`); the README quick start RAN |
| Tests (2.6.0, CI tier) | **fast 264 / 0 / 0** (239 + 25 new: `testBatchTools` 6, `testDataPool` 5, `testUtilities` 3, `testClassicProducts` 2, `testEventLists` 2, `testReadL1b` 2, `testSetupData` 2, `testDownloadL1` 1, `testItsgBatch` 1, `testItsgProducts` 1). CI run 47205761550, head `a4413ee`, A8, R2026a, 96.4 s |
| Tests (2.5.0, CI tier) | **fast 239 / 0 / 0** (230 + `testEventLists` 2, `testBatchTools` 2, `testReadL1b` 2, `testItsgBatch` 1, `testUtilities` 1, `testDownloadL1` 1). Measured with three temporary probe tests (commit 85e3de5, removed before merge): CI run 47161614702, head `8129df9`, A8, R2026a Update 5: **242 / 0 / 0**. **Fault injection 34 applied / 34 detected**, on a copy, warnings ON (`evalc` only hides their text), baseline 191 tests with 0 failures (the review harness excluded 17); the first probe run missed F26 because two `readEventList` tests already failed — the fraction was dropped by a `regexp` token, fixed in `8129df9`. **Profile** (20 000 records x 8 columns, 1.538 s, 76.9 µs/record): `str2double` self 77.7 %, `parseDataSection:289` 1.401 s of 1.538 s — O-7's decision stands. **Digests** (SHA-256 of `gpsns`, `mjd`, `obs`, six fixtures) are in the log of that run, step `local / MATLAB local`; a second machine has not compared them; **the owner, 2026-12-03: "No hash verification needed"**. On `main` at 8ca5731, dispatched: **realdata 9 / 0 / 0**, 175.5 s, 9 of 9 found in `C:\DATAPOOL` (run 47154356055); **benchmark** ACT1B 86 400 records: `readL1b` min 7.543 s, median 7.548 s, `fileread` 0.057 s, 45.9 min/year — no regression against O-7's 7.801 s |
| Tests (2.4.0, CI tier) | **fast 230 / 0 / 0, as predicted** (PR #54 run on A8, 88.8 s). Prediction was: fast 230 / 0 / 0 (217 + `testTimeAccuracy` 7, `testReadL1b` +3, `testBatchTools` +2, `testUtilities` +1), realdata 9 unchanged. Written in a container without MATLAB; the PR's CI run on A8 is the first measurement. The review's probes (R2026a Update 5, A8, runs 47138834600 and 47141451615) measured the defects first: "mjd" seconds of day 25–60 ns off on every real MAS1B/THR1B/LHK1B record, 3 of 120 `TimeRange` windows wrong, `findGaps` int64 7e-8 s, LHK1B `findGaps` rate 0 / `Inf` missing; fault injection 16 of 17 detected (the miss, the int64 fraction scaling of `findGaps`, is now covered). Static gates: sourceIntegrity 71 / 0, auditHelp 70 clean, `html/` regenerated |
| Tests (2.3.1, local tier) | **fast 217 / 0 / 0, as predicted** (214 + 3 in `testPoolFiles`). `matlab -batch` on a clone in `%TEMP%`, R2026a Update 4, matthiaspc, 2026-12-02, `DATAPOOL` and `READING_DATA_POOL` cleared with `setenv`: `runCI('Coverage', false)` 64.0 s of test time. **F423 reproduced before the fix** (a scratch pool with the real 2020-01-01 LRI archive, 8 process workers calling `poolFiles` at once on a fresh cache): 3 of 3 repeats with `OverwriteOpenFile` on all 8 workers, one with `openEntryError`. The first form of the fix (private extraction, `movefile` install) still failed 2 of 24 calls with `fileread:cannotOpenFile` (a just-installed folder renamed aside as stale) and then `MOVEFILE:OSError` and a reader seeing 4 members instead of 2 (`movefile` onto an existing folder moves INTO it); the final form (state-checked marker, a rename that refuses an existing target) **48 of 48 clean at 8 workers, 80 of 80 at 16**, nothing left beside the cache. Fault-injected: `testConcurrentCallersSeeNoWarning` fails on the 2.3.0 `extractArchive` and passes on 2.3.1 (4 workers, a synthetic archive; the two subtler races were found only by the real-archive reproduction). Static gates: sourceIntegrity 70 / 0, auditHelp 69 clean, `html/` unchanged. CI tier: the PR's run |
| Tests (2.3.0, local tier) | **fast 214 / 0 / 0, as predicted** (203 + `testDownloadL1` 11). MCP MATLAB session, R2026a Update 4, matthiaspc, 2026-12-02, a clone of the branch in `tempdir`, `DATAPOOL` and `READING_DATA_POOL` cleared with `setenv`: `runCI('Coverage', false)` 21.4 s of test time. First run of `testDownloadL1` 10 / 1: a single day given as text was refused (`regexp` on a 1x1 string returns char); fixed. Fault-injected: the time rule of "update" removed failed exactly `testUpdateFetchesChangedAndNewOnly` and `testFailedDownloadKeepsPreviousCopy`. Real server, same session: Level-1B release DryRun 9633 archives in 2.9 s; 2025-03-01 LRI + ACX2 downloaded, re-run "current", `verifyDataPool` 24 OK. Static gates: sourceIntegrity 70 / 0, auditHelp 69 clean, `html/` regenerated, idempotent. The 2.2.0 prediction below is thereby measured too (203 of the 214). CI tier: the PR's run |
| Tests (2.2.0, prediction) | **fast 203 / 0 / 0** (193 + `testPoolFiles` 7, `testDataPool` +2, `testDataPoolConvention` +1), realdata 9 (skip without the 2020-01-01 archives). **Not measured**: written in a container without MATLAB; the CI run of the pull request is the first measurement. Static gates run there: sourceIntegrity, auditHelp, `generate_docs.py` + `git diff --exit-code -- html/` (see the PR) |
| Tests (2.1.1, local tier) | **fast 193 / 0 / 0, as predicted** (no test added or removed). `matlab -batch` `runCI('Exit', true)` on the worktree `gracefoReading-cleanup`, R2026a, 2026-11-30, `DATAPOOL` and `READING_DATA_POOL` cleared with `setenv`: 45.7 s of test time. `pathdef.m` last written 12:59:37 before and after. Fault-injected: one changed character in `docs/DATA_POOL.md` section 1 failed exactly `testSectionsOneToFiveAsApproved`. Static gates: sourceIntegrity 61 / 0, auditHelp 60 clean, `html/` regenerated and byte-identical on a second run. CI tier: the draft PR's run |
| Tests (2.1.0, local tier) | **fast 193 / 0 / 0, realdata 9 / 0 / 0, as predicted** (no test added or removed; two in `testPoolResolver` renamed and rewritten). MCP MATLAB session, R2026a Update 4, 2026-11-29: fast without a pool 16.7 s of test time with coverage; realdata on `E:\DATAPOOL` 111.2 s, `reportPool` 9 of 9 found in their product folders. Fault-injected: reading `READING_DATA_POOL` again in `internal/resolvePool` failed exactly `testOldVariableIsNotRead`. Static gates clean. CI tier: the draft PR's run |
| Tests (2.0.0, CI tier) | **fast 193 / 0 / 0, as predicted** — CI run 46260152660, head `a272229` (PR #45), A8, `local / MATLAB local` **1 min 39 s** (12:03:17 → 12:04:56 Z, without queue time; 53.3 s of test time with coverage; 1.7.0: 5.1 min). D6's 5 min holds. realdata and benchmark skipped, as on every pull request |
| Tests (2.0.0, local tier) | **Two tiers.** fast **193** (every suite but the tags `realdata`/`speed`; `count_tests.py` 193 declared, 16 classes), realdata **9** (`testRealDataFull`). Prediction: fast **193 / 0 / 0** with and without a pool (it reads only committed files), realdata on `E:\DATAPOOL` **9 / 0 / 0**. **Measured** in the MCP MATLAB session on this worktree, R2026a Update 4, 2026-11-29, `DATAPOOL` and `READING_DATA_POOL` set with `setenv`, preference absent: the first fast run **missed, 189 / 4 / 4**: `testSetup.callSetup` still passed the removed `TestData`/`Fetch` and got the intended `optionRemoved`; after fixing the test, fast **193 / 0 / 0** without a pool (`runCI` with coverage, 20.9 s wall, 14.2 s test time) and **193 / 0 / 0** with `DATAPOOL=E:\DATAPOOL` (12.3 s); realdata **9 / 0 / 0** (133.8 s; `reportPool` 9 of 9 found, 8 in product folders, the ITSG kinematic orbit via `RawData`). 1.7.0 spent 259 s of test time on A8, 191 s of it in the pool tests. `pathdef.m` last written 22:31:44 on 2026-11-28, before and after. Fault-injected: see CHANGELOG 2.0.0. Static gates: sourceIntegrity 61 / 0 (with check 4, no network call), auditHelp 60 clean, `html/` regenerated. CI tier: the draft PR's run on A8 |
| Tests (1.7.0, local tier) | **221 total, predicted before the run** (204 + 17: `testFetchKinematicOrbit` 6, `testFetchAeiLri1b` 10, `testDataSources` +1; `count_tests.py` 221 declared). Prediction: `DATAPOOL=E:\DATAPOOL` **221 / 0 / 0**; no pool **212 / 0 / 9**. **Measured** with `matlab -batch` `addpath('ci'); reportPool(); runCI()` on this worktree, R2026a Update 4, 2026-11-29, `DATAPOOL` and `READING_DATA_POOL` set with `setenv` inside the batch command (the startup.m finding of rev. 6.0): pool **221 / 0 / 0** (193.8 s); no pool, preference absent (`ispref` = 0) **212 / 0 / 9** (79.0 s; the same nine skips). Re-run after the bump to 1.7.0 (`gracefoReading.version()` = 1.7.0): **221 / 0 / 0** (186.6 s) and **212 / 0 / 9** (65.1 s). `pathdef.m` last written 22:31:44 on 2026-11-28, before and after. No new warning identifier (the printed warnings are the reader suites' synthetic fixtures). Fault-injected: dropping the gzip check failed exactly the three `testFetchKinematicOrbit` points that state it; dropping the AEI size check failed exactly `testSizeMismatchIsRefused`; a wrong kinematic folder in `itsgKinematicFile` failed exactly `testFetchesComposeTheirFolderPattern` and `testKinematicEntriesAreTheComposedFiles`. Static gates: sourceIntegrity 72 / 0, auditHelp 72 clean, `html/` regenerated and byte-identical on a second run (the PDF guide carries its build time). CI tier: not yet run |
| Tests (1.6.0, local tier) | **204 total, predicted before the run** (173 + 31: `testPoolResolver` 8, `testFetchL1b` 11, `testSetupData` 7, `testDataPoolConvention` 4, `testDataSources` +1; per class reconciled with `count_tests.py`, 204 declared). Prediction: `DATAPOOL=E:\DATAPOOL` **204 / 0 / 0**; neither variable and no `astrobayer/dataPool` preference **195 / 0 / 9**. **Measured** with `matlab -batch` `addpath('ci'); reportPool(); runCI()` on this worktree (version 1.6.0, the worktree first on the path), R2026a Update 4, 2026-11-28: `DATAPOOL=E:\DATAPOOL` **204 / 0 / 0** (245.0 s; the report: 11 of 11 found, 7 in product folders, 4 via the old layout); no pool **195 / 0 / 9** (72.1 s; the nine skips are the same nine as at 1.5.0). **The first no-pool run missed the prediction, 204 / 0 / 0, and the cause was the configuration:** the owner's `startup.m` runs `tbi.restore()`, which sets `DATAPOOL` inside MATLAB from the installer settings, so unsetting the shell variable did not unset the pool. The run that measured 195 / 0 / 9 cleared `DATAPOOL` and `READING_DATA_POOL` with `setenv` inside the batch command; the preference `astrobayer/dataPool` was absent (measured `ispref` = 0). `pathdef.m` last written 22:31:44 before all three runs and after them (and it holds no worktree path, so that write was not this suite's). No new warning identifier: every warning printed is one of the existing reader suites' synthetic fixtures. Fault-injected: see CHANGELOG 1.6.0. Static gates clean (sourceIntegrity 64 / 0, auditHelp 64 clean, html regenerated and idempotent). CI tier: not yet run at the time of writing |
| Tests (1.5.0, local tier) | **173 total, as predicted** (167 + 6 in the new `testSetup`; per class as below, reconciled with `count_tests.py`). `matlab -batch` `addpath('ci'); runCI()` on the worktree `.claude/worktrees/gracious-shannon-26b192` (version 1.5.0, the worktree first on the path), R2026a Update 4, 2026-11-28, two environments: `DATAPOOL=E:\DATAPOOL` **173 / 0 / 0** (155.5 s); neither variable **164 / 0 / 9** (29.7 s). `pathdef.m` (`C:\Program Files\MATLAB\R2026a\toolbox\local`) last written 17:48:54 before both runs and after both: the suite never saved the path. `testSetup` fault-injected: "always save" failed exactly `testSaveFalseDoesNotSave`, "error instead of warn" exactly the two warning points. Static gates clean (sourceIntegrity 52 / 0, auditHelp 52 clean, html regenerated). CI tier: not yet run at the time of writing |
| Tests (1.4.0, local tier) | **167 total, as predicted** (163 + 4 in the new `testDataSources`). `matlab -batch` `addpath('ci'); runCI()` on the worktree `_wt/gracefoReading-sources` (version 1.4.0, the worktree's reader first on the path), R2026a, matthiaspc, 2026-11-09, two environments: `DATAPOOL=E:\DATAPOOL` **167 / 0 / 0** (146.5 s); neither variable **158 / 0 / 9** (11.4 s). `testDataSources` fault-injected on copies of `tests/`: a dropped listed file, an added unread file, and a duplicate id with a missing `url` each failed exactly the matching point (1 of 4); the healthy copy 4 / 0 / 0. Static gates clean (sourceIntegrity 51 / 0, auditHelp 51 clean, html regenerated and idempotent). CI tier: not yet run at the time of writing |
| Tests (1.3.3, local tier) | **163 total, as predicted 163 / 0 / 0** (no code changed, no test added or removed). `matlab -batch` `runCI()` on the worktree `_wt/gracefoReading-ignore-index` (version 1.3.3, the worktree's reader first on the path), `DATAPOOL=E:\DATAPOOL`, R2026a, matthiaspc, 2026-11-09, 134.5 s: **163 / 0 / 0**. Then `setupGraceFOReading` in the same worktree ("Successfully created search database.") and `git status --short` **empty**; `--ignored` lists only `artifacts/`, `html/custom_toolbox.json`, `html/helpsearch-v4_en/`. Static gates clean (sourceIntegrity 50 / 0, auditHelp 50 clean, html regenerated and idempotent). |
| Tests (1.3.2, local tier) | **163 total, as predicted** (no test added or removed; `testRealData.resolvePool` reads `DATAPOOL` first, `READING_DATA_POOL` when it is unset or empty). `runtests('tests')` on the worktree `_wt/gracefoReading-datapool` (version 1.3.2, the worktree's reader first on the path), R2026a, matthiaspc, 2026-11-08, four environments: neither variable **154 / 0 / 9**; `DATAPOOL=E:\DATAPOOL` **163 / 0 / 0**; only `READING_DATA_POOL=E:\DATAPOOL` **163 / 0 / 0** (the fallback); `DATAPOOL` = an empty folder and `READING_DATA_POOL=E:\DATAPOOL` **154 / 0 / 9** (a set `DATAPOOL` decides). Static gates clean (sourceIntegrity 50 / 0, auditHelp 50 clean, html regenerated). |
| Tests (1.3.1, local tier) | **163 total, as predicted** (no test added or removed; `resolveFixture` gained the `.gz` candidates). `runCI` on `gracefoReading-readme` (version 1.3.1), R2026a, matthiaspc, 2026-11-07, three pools: all eight fixtures (as toolboxInstaller 1.3.3 *Get test data* writes them) **163 / 0 / 0**; only `GRACEFO-1_kinematicOrbit_2020-01-01.txt.gz` **155 / 0 / 8**, `testFullDayKinematicJitter` passing through the new `.gz` candidate; no pool **154 / 0 / 9** |
| Tests | **162 passed, 0 failed, 1 incomplete = 163 total** — CI run 36341677003, head `d789cd7` (PR #32, release 1.3.0: classic units and qualflg meanings), self-hosted Windows runner, MATLAB R2026a, 2026-09-27, 205.4 s. GREEN on the first run, prediction matched on all three numbers and on every class (`testClassicProducts` 26). *Previously:* 158 + 0 + 1 = 159 — CI run 36329140378, head `48b533a` (PR #31, #29 + release 1.2.0), self-hosted Windows runner, MATLAB R2026a, 2026-09-27, 208.7 s. GREEN, prediction matched on all three numbers and on every class. The round before, run 36328754219 on `28b8d9e`, was RED 157 + 1 + 1 on `testRealData/testTIM1BZeroTime` - a defect of the TEST: the expected tag was written as the literal `int64([631258091000000119; ...])`, which MATLAB parses as a double first, rounding to ...128 above 2^53; the reader's exact ...119 was right. Fixed by building the value in int64 arithmetic. *Previously:* 153 + 0 + 1 = 154 — CI run 35742860944, head `5e74b09`, self-hosted Windows runner, MATLAB R2026a, 2026-09-22, 216.2 s. GREEN, prediction matched on all three numbers. `testClassicProducts` is **22**: the classic ASCII variant is verified against its binary twin, including the MAG1B column swap and AHK1B's bit-string `status`. *Previously:* 149 + 0 + 1 = 150 — CI run 35719247713, head `df0b0ec`, self-hosted Windows runner, MATLAB R2026a, 2026-09-22, 204.8 s. GREEN, and the prediction matched on all three numbers on the first run with real code changes since `2d6f226`. `testClassicProducts` is **18** rows: both AHK1B acceptance points pass, so the 32-bit `prod_flag`, the five-type conditional walk and the two unsigned corrections are all verified on the runner. *Previously:* 147 + 0 + 1 = 148 — CI run 35707792415, head `2d6f226`, self-hosted Windows runner, MATLAB R2026a, 2026-09-22, 205.5 s. GREEN, and the prediction matched on all three numbers. `testClassicProducts` is 16 rows with both MAG1B acceptance points passing, so the handbook naming is verified on real bytes. `testRealData/testACH1B` passes in 7.96 s, which is the full-day file from the pool and not the 120-record extract. The run before it, 35707090459 (`885bdb0`), was RED on that one row — see the finding below. Earlier: 144 + 0 + 2 = 146 on run 35704249941 (`8ff0ee0`), and the v1.1.0 release 142 + 0 + 2 = 144 on run 35702315239 (`3c2bf28`, merged as `2c0d7d8`) |
| Static gates | `docsrc/sourceIntegrity.py` 50 files / 0 findings · `docsrc/auditHelp.py` 50 help blocks clean · `python3 docsrc/generate_docs.py` then `git diff --exit-code -- html/` clean, and byte-identical on a second run — all four run 2026-09-22 in a sandbox without MATLAB |
| Public units | 15 in `+gracefoReading/` (2.0.0: - `fetchL1b`, `fetchKinematicOrbit`, `fetchAeiLri1b`), 22 internal in `+gracefoReading/+internal/` (2.0.0: - `fetchArchive`, `bulkItems`, `l1bArchive`, `aeiMonth`, `itsgKinematicFile`, `readSources`, `parseDays`) |
| Tag / release | **`v1.1.0` is tagged ANNOTATED on the merge commit `2c0d7d8` and released, 2026-09-22 08:13Z** — the first release to meet VERSIONING.md in full. `v1.0.1` is annotated; `v1.0.0` and `v1.0.2` are lightweight and stay so, tags being immutable. O-4 is discharged forward |

**Per-class counts at 2.0.0** (fast tier, 193): `testBatchTools` 16, `testClassicProducts` 26, `testDataPool` 10, `testDataPoolConvention` 4, `testDocConsistency` 7, `testEventLists` 11, `testExcerpts` **5** (new), `testItsgBatch` 12, `testItsgProducts` **14** (-1, the jitter point moved), `testPoolResolver` 8, `testReadL1b` 32, `testRealData` **14** (+1, AEI; the eight pool points now on excerpts), `testSetup` 6, `testSetupData` **6** (rewritten), `testSourceIntegrity` **6** (+1, D1), `testUtilities` 16. Realdata tier: `testRealDataFull` **9**. Deleted: `testFetchL1b`, `testFetchKinematicOrbit`, `testFetchAeiLri1b`, `testDataSources`. The list below is the 1.x history.

Per-class test counts, for the prediction a next session must make
*before* running: `testReadL1b` **32** (+2, #29), `testUtilities` 16,
`testBatchTools` **16** (+1, #29), `testItsgProducts` 15, `testRealData` **13** (+2, #29),
`testItsgBatch` 12, `testDataPool` **10** (new, G-06),
`testClassicProducts` **26** (12 at v1.1.0, +2 RL03, +2 MAG1B,
+2 AHK1B, +4 classic ASCII, +4 units and meanings in 1.3.0), `testEventLists` **11** (new, G-05),
`testDocConsistency` 7, `testSourceIntegrity` 5, `testDataSources` **4** (new, 1.4.0),
`testSetup` **6** (new, 1.5.0; runs against a stub `savepath`),
`testDataSources` **5** (1.6.0, +1), `testPoolResolver` **8**, `testFetchL1b` **11**,
`testSetupData` **7**, `testDataPoolConvention` **4** (all new, 1.6.0),
`testFetchKinematicOrbit` **6**, `testFetchAeiLri1b` **10** (new, 1.7.0) and
`testDataSources` **6** (+1, 1.7.0). Sum **221**
(204 at 1.6.0, 173 at 1.5.0, 167 at 1.4.0, 163 at 1.3.3), all of which pass with the pool; *historical note:* at 163,
162 passed and **1** was the documented incomplete below — `testRealData/testACH1B` stopped
being incomplete when its fixture was bundled, so the count of
incompletes went down while the total went up. Predicting the total
alone would have hidden that.
The previous measured total is 121. A run reporting anything else is a
finding, not a rounding.

**The ACH1B finding, run 35707090459 — a hazard this session wrote
down and then walked into.** *(Fixed in `2d6f226`; run 35707792415 is
green. Kept because the reason a run goes red is worth more than the
run.)* `testACH1B` was written asserting the
bundled 120-record extract. The fixture lookup is **pool first,
bundled second**, and the owner's pool holds the FULL published day
under the same name, so the row read 86 400 records and failed on
exactly the four length-dependent lines (`numRecordsHeader`, the size
of `t`, the last epoch, the zero angular columns). Nothing was wrong
with the reader or with either file — every value-level assertion
passed on the full day, including the nine observation columns, the
satellite identifier and the first record's accelerations, which is
itself the strongest confirmation of the fixture.

The same hazard had been written into `tests/realdata/README.md` in
the same push, as a thing to know before putting a full day in the
pool. Documenting a hazard is not preventing it. The row now DERIVES
what depends on the record count — at 1 Hz from midnight with no gap
the last epoch is `n-1`, which is a stronger statement on the full day
than on the extract — and refuses any length that is neither 120 nor
86 400. **`testMAS1B` and `testTHR1B` still hard-code theirs** and
would fail the same way; that is loud rather than silent, and is left
alone deliberately rather than fixed in passing.

**Predict the split, not just the sum.** The 2026-09-14 prediction gave
the per-class sum correctly as 89 and then wrote it as "89 passed and 1
incomplete", which is 90 tests. The measured run is 88 passed + 1
incomplete = 89. Nothing was wrong with the code or the count; the
arithmetic of the *reconciliation* was wrong, and a sum that agrees with
itself hides that. State the prediction as passed + failed + incomplete
= total, and check that the three add up before running.

**What the first CI run of the branch measured, and what the prediction
got wrong.** The first prediction assumed AHK1B and LHK1B were absent
from the pool and would skip. They are **present** — only ACH1B is
missing — so the two new acceptance points ran against real bytes and
did what an acceptance point is for: both found something. The *second*
prediction, made after that was known, matched its run exactly. Kept
here because the reason a prediction misses is worth more than the
prediction:

| finding | evidence | whose defect |
|---|---|---|
| Real **AHK1B is 864 077 records over 36 declared variables, with a 32-character `prod_flag`**, where ACT1B and MAS1B carry eight | `verifySize([864077x32 logical],[864077 8]) failed` | **the test's.** It asserted 8, imported from a sibling product — the one inference `resolveTime`'s rule forbids. The file itself read correctly, so the G-04 reader work is verified on real AHK1B. Fixed by reading the width off the file |
| Real **LHK1B could not be read at all**: `readL1b:columnMismatch`, "Data line 537 has 9 whitespace-separated token(s), expected 8 (from 8 declared variables)" | run 35696829972, then the header itself on run 35697358724 | **the reader's.** A genuine G-04 finding, now fixed — see the rest-of-line rule below |

**The G-03 measurement was lost to an unrelated failure.** Its step read
`if: ${{ vars.READING_DATA_POOL != '' }}`, and a failed suite step skips
a step without `always()`. Corrected; O-7 still waits for the number.

**What the second run read off the real housekeeping files.** A
temporary CI step dumped both headers rather than letting the fix be
written from a guess. It has been removed again; what it measured:

- **LHK1B declares eight columns** — `time_intg`, `time_frac`
  (nanoseconds), `time_ref`, `GRACEFO_id`, `qualflg`, `sensortype`,
  `sensorvalue`, `sensorname` — over **1 169 274 records**, of which
  **1 166 388 carry eight tokens and 2 886 carry nine**. The header
  answers why in its own words:

  ```
      - sensorname:
          comment: Entire remaining portion of each record
          long_name: Sensor name.  Max number of characters = 1,000
  ```

  The nine-token records are `fpga_state: science_state` and
  `mode: science` — a sensor name with a space. Note that `sensorname`
  declares **no `units: char`**, so a rule keyed on character columns
  would not have fired: the licence is the sentence, and only reading
  the file produced it.
- **LHK1B is long format**: one record per sensor per epoch, so its
  first three records share the tag 631108800.872776889. Epochs are
  non-decreasing, **not** strictly increasing, and the shared invariant
  helper said "strictly" — a third defect, found by reading the dumped
  records rather than by another red run.
- **AHK1B declares 36 variables**, among them `TSU_Y+`, `TICUN`,
  `TSU_Y-`, `TSU_Z+`, **`TSU Z-`** (with the space), `+3.3V`, `+5V`,
  `+15V`, `-15V`, `+48V`, `-48V`. That is the real-file evidence for
  both halves of the G-04 change at once: the old header pattern would
  have dropped `TSU Z-`, and `makeValidName` collapses **three** pairs
  in this one file — `TSU_Y+`/`TSU_Y-`, `+15V`/`-15V` and
  `+48V`/`-48V`. Six of its 32 prod_flag bits are set all day
  (TFEEU_REF, Vp, icu_blk_nr, PPS_source, Sync_Qual, statusflag),
  giving twelve tokens per record.
- **The pool answers every file through the LEGACY path.** Run
  35698502947 reports `9 of 11 found; 9 via the legacy path`, and
  prints the fixture folder it tried first as
  `…\RawData\tests\realdata\RawData\tests\realdata` — the doubled
  path that the repository-level variable, still pointing at the
  fixture folder, necessarily produces. G-07's fallback is carrying
  every real-data acceptance point on this runner. **Deleting the
  repository variable is therefore a real change, not a formality**:
  the next run must report the same nine files with `0 via the legacy
  path`, and only then may the fallback be dropped.

**The one failure of run 35701780423 was the test's, and it taught
something about the product** (fixed in `3c2bf28`; the next run was
green).** `sca_id` is the star-camera HEAD
identifier and it is **not constant**: 31 of the fixture's 40 records
come from head 4 and 9 from head 1, and the full day uses heads 1, 2
and 4 (12 248 / 6 / 4 564 records). The row asserted a constant taken
from record 1.

The replacement is stronger than a corrected constant. `sca_id` sits at
byte 6 of the record and `qualflg` at byte 47, decoded independently of
each other, yet **"head 1" and qualflg bit 3 select exactly the same
records** — all 40 in the fixture, and 16 812 of the full day's 16 818,
the six exceptions being precisely the head-2 records. A wrong offset
on either field would destroy that correspondence, so the two columns
now cross-check each other instead of being asserted apart.

**Release 03 reads under the same layouts, measured 2026-09-22.** The
v1.1.0 record said classic RL03 was not read, release 02 being what had
been supplied. Two RL03 files then arrived, and RL03 publishes only two
products anyway (plus the ACT1B transplant archive, still not supplied):

- **SCA1B RL03**, 2008-01-20: 47 bytes per record as in RL02, and the
  quaternion norm holds to **9.6e-11** over all 86 398 records.
- **KBR1B RL03**, 2008-01-01 — the *same day* as the bundled RL02 file.
  Decoded with the one layout, the two independently produced files are
  **bit-identical** in `biased_range`, `range_rate`, `range_accl`,
  `iono_corr` and all four SNRs, and differ only in the reprocessed
  `ant_centr_corr` (1.7 micrometre) and in `qualflg`. A wrong offset
  could not produce that pattern; this pair is the strongest single
  piece of evidence for the KBR1B layout.

Two differences are the product's, not the layout's: RL03 SCA1B samples
at 1 Hz where the RL02 file samples at 5 s, and its `sca_id` uses head
codes 1, 4, 5, 6, 7 and 8 against RL02's 1, 2 and 4.

**And a correction to scope, not to fact.** The `sca_id` <-> `qualflg`
bit 3 correspondence recorded below holds on the RL02 file and its full
day, as stated. It does **not** generalise: on the RL03 day it holds in
57 % of records. Nothing written earlier claimed otherwise - it was
always scoped to that file - but a future session could easily read it
as a law of the product, so the limit is now written down beside it.

**O-7 is measured, and decided.** CI run 35698502947 on the runner,
`ACT1B_2020-01-01_C_04.txt`, 14 159 480 B, 86 400 records in 9
observation columns, 3 repeats, MATLAB R2026a on PCWIN64:

| quantity | measured |
|---|---|
| `readL1b`, minimum | **7.801 s** |
| `readL1b`, median | 7.874 s |
| `fileread` alone, minimum | **0.059 s — 0.8 % of the total** |
| throughput | 11 076 records/s, 1.73 MB/s |
| extrapolated year (365 x the minimum) | **2 847 s = 47.5 min** |

Measured three times on three runs of this branch, since the step runs
under `always()`: **7.801 s, 7.744 s and 7.525 s** per day, with the
`fileread` share 0.8 % each time and the year between 45.8 and
47.5 min. A 3.5 % spread on a shared runner is what one would expect,
and the decision below does not turn on it - three independent
measurements agreeing this closely are worth more than any one of them.

**The decision: no fixed-layout fast path, and the reason is not the
headroom.** The headroom is real — parsing is 99.2 % of the cost, so a
typed `textscan` path could in principle win back almost all of it. It
is not built because:

1. 47.5 minutes for a year of one 1 Hz product is below the threshold
   where it blocks anything, and `'CacheDir'` already turns every
   re-read into a load, so that cost is paid once per file.
2. It would be a **second parsing path for a subset of products**. The
   reader now handles three distinct record grammars — fixed columns,
   `prod_flag` variable columns (MAS1B, AHK1B) and the rest-of-line
   column (LHK1B) — and only the first could use it. One fact in two
   places is the failure mode this repository has been bitten by twice
   (the help-block boundaries on 2026-09-06, the datetime epoch on
   2026-09-14), and a divergence between two parsers would move epochs
   with nothing visible to say so.

**Re-entry:** if a campaign run of timeSeriesPreparation X-15 measures
parse time as its dominant cost, re-open with that measurement beside
this one. `ci/benchmarkParse` stays, so the comparison is one command.

**Two incompletes are expected and are not a regression.** Each has a
named cause and a one-file fix, and each becomes a pass the moment the
file is in the pool. Everywhere else in this file "incomplete is a
finding" still holds.

| point | waits for | since |
|---|---|---|
| `testItsgProducts/testFullDayKinematicJitter` | `GRACEFO-1_kinematicOrbit_2020-01-01.txt` (~2.2 MB, or its `.gz`). It asserts the receiver-clock variation of the kinematic products, which first occurs well past record 60 and so cannot be seen in the bundled fixture | 2026-09-14 |
| `testRealData/testACH1B` | `ACH1B_2020-01-01_C_04.txt`, from the `.ACX` daily archive | 2026-09-22, G-04 |

`testRealData/testAHK1B` and `testRealData/testLHK1B` were predicted to
join this table and did not: the pool holds both (126 MB and 63 MB).
They run, and each carries golden numbers measured on 2026-09-22.

The CI step "Report which real-data files the pool provides" now names
all four, so a wrong pool layout and a genuinely absent file are
distinguishable from the log rather than from the skip count.

**These counts were wrong until 2026-09-14, and the error was only
caught by making the prediction.** This table said `testReadL1b` 22 and
a total of 65. The real figures before the 2026-09-14 change were 25 and
**68**: the three MAG1B tests added for issue #9 in v1.0.2 went into
`testReadL1b` and the table was never updated, so the 1.0.2 bump shipped
with a stale status line. A prediction of 71 was made from it and missed
by exactly those three. Predict before running, and reconcile per class
rather than on the total — a total that is wrong by the same amount in
both places still agrees with itself. `0 incomplete` means the
real-data pool resolved and no acceptance point filtered itself out; a
skipped fixture counts as incomplete and is a finding, not noise.

**A correction to the record.** The `## 1.0.1` CHANGELOG entry states
that no annotated tag or GitHub release exists for any version. That is
false and was written without checking: `v1.0.0` was tagged and released
on 2026-09-06. What is true, and is what O-4 now carries, is that the
tag is *lightweight* where `astrobayer/ci-actions/VERSIONING.md` requires
an annotated one, and that 1.0.1 has neither tag nor release.

---

## A4. Scope frozen — branch `claude/grace-timeseries-issues-28g3a4` (release 1.3.0: classic units and qualflg meanings)

**Frozen 2026-09-27, tier B.** Asked for by timeSeriesPreparation X-13
(its issue #16, classic GRACE). Owner decision of 2026-09-27: the units and
flag meanings classic headers lack come from the reader, beside the
column names it already takes from the handbook, and not from a second
table downstream.

**The gap, measured.** Classic headers declare no columns, so v1.2.0
returns `aux.variableUnits` with only `char` for character columns and
`aux.variableAttributes.<name>.flag_meanings` nowhere. Downstream that
means: `decodeQualFlags` reports every classic bit "(not documented)";
timeSeriesPreparation's `align` refuses a classic arc (`unitUnknown`); its
`mask` refuses classic THR1B (on_time not in milliseconds).

**Source.** GRACE Level-1B Data Product User Handbook v1.3 (JPL D-22027,
March 2010), chapter 6, one table per product with a Units column and
the qualflg (and MAS1B prod_flag) bit definitions: 6.2 ACC1B, 6.5 GNV1B,
6.7 KBR1B, 6.8 MAG1B, 6.9 MAS1B, 6.10 SCA1B, 6.11 THR1B. AHK1B has no
chapter-6 table (its layout comes from the JPL read software, which
states no units), so AHK1B gains none: stated, not guessed.

**What this branch delivers**

| item | what |
|---|---|
| `classicLayout` | per product `units` (one per column, `''` where the handbook gives none or N/A) and `flagMeanings` (`qualflg`, and MAS1B `prod_flag`, as "bit N = text" lines exactly as a GRACE-FO header lists them), and `unitSource` naming the handbook section. Units are SPELLED as the GRACE-FO headers spell the same quantity (`seconds`, `microseconds`, `milliseconds`, `m/s2`, `rad/s2`, `m`, `m/s`, `kg`), so one vocabulary reaches the consumer; quantities GRACE-FO does not share keep the handbook's spelling (`0.1 dB-Hz`, `microT`, `mA`) |
| `parseClassicBinary`, `parseClassicProduct` | fill `aux.variableUnits` and `aux.variableAttributes.<name>.units` / `.flag_meanings` from the layout, for the built-in layouts; a caller's `ColumnNames` gets none (they are the caller's names) |
| docs | `readL1b` and `decodeQualFlags` help: classic units and meanings come from D-22027 ch. 6; `decodeQualFlags`' stale "classic may store qualflg as a decimal" sentence goes |
| release | `chore: version 1.2.0 -> 1.3.0` in its own commit; CHANGELOG 1.3.0 |

**Tests (predicted)**, all in `testClassicProducts` 22 → **26**:
- `testClassicUnitsFromHandbook` — ACC1B, THR1B, KBR1B `.dat` units;
- `testClassicQualflgMeaningsFromHandbook` — ACC1B bit 0/5/7, KBR1B bit 0,
  SCA1B bit 3 read back through `decodeQualFlags`; SCA1B bit 3 ("data from
  1 star camera only") is the bit already cross-checked against `sca_id`;
- `testClassicAsciiAndBinaryDescribeAlike` — units and meanings of `.asc`
  and `.dat` identical for ACC1B, MAG1B, MAS1B (metamorphic);
- `testAhk1bStatesNoUnits` — AHK1B non-character columns carry no unit.

**Prediction: 162 passed + 0 failed + 1 incomplete = 163.**

---

## A3. Scope frozen — branch `claude/grace-timeseries-issues-28g3a4` (#29, release 1.2.0)

**Frozen 2026-09-27, tier B** (no MATLAB in the sandbox; the DATAPOOL
only on the runner). Issue #29 was filed from timeSeriesPreparation X-12
(its scan PR #66 and verification PR #67), which read the GRACE-FO L1B
RL04 files of 2020-01-02 with v1.1.0. Owner decisions of 2026-09-27:
warn **and** offer `DropZeroTime`; this PR **releases 1.2.0**, which is
what timeSeriesPreparation's X-13 waits for (its GUIDE: "G-02
(gracefoReading `v1.2.0`) → X-13"). G-02 is merged since PR #28 and
unreleased.

| part of #29 | what this branch delivers |
|---|---|
| 1 — CLK1B refused (`readL1b:noTime`) | `resolveTime` detects a single `rcv_time` column after `gps_time` and before the split pairs. CLK1B's header declares it as "Seconds past 12:00:00 noon of January 1, 2000 in Receiver Time", units seconds; it is returned as written (receiver time; GPS = rcv_time + eps_time is the caller's step). `aux.timeSystem` keeps reading 'GPS' for every YAML product, the receiver-time tags included - it names the counting convention; `aux.timeVariable` distinguishes them. Recorded, not changed |
| 2 — TIM1B_D records with time 0 | `readL1b` counts records whose tag is exactly 0 in `aux.numRecordsZeroTime` and raises `readL1b:zeroTime` (count, first record, what was done). `'DropZeroTime'` (default false) removes them; `readL1bMulti` forwards it and returns the per-file counts |
| 3 — CLK1B_D eps_time ≈ 0 | information only, and **not a defect** (scan of PR #31): records 6321..6329 of 8 671 are the clock offset passing through zero, −1.9e-7 … −9.6e-7 s at a steady drift of −9.6e-9 s/s with qualflg 0; the day's eps_time runs from −0.01117 to +1.8e-6 s. No reader change. The TIM1B_D zero-time records, by contrast, ARE flagged by the product: qualflg `10001000`, bit 3 "Receiver Time mapping not defined" |

**Fixtures from real bytes.** Two trimmed extracts are bundled, taken
byte-exact from the runner's DATAPOOL
(`GRACEFO\L1B\RL04\2020\2020-01-02\`) by a scan printed as base64 in
the CI log, with only `num_records` changed to the extract's count (the
ITSG fixtures' rule): `CLK1B_2020-01-02_C_04.txt` (header + first 60
records) and `TIM1B_2020-01-02_D_04.txt` (header + 60 records around its
first zero-time records). The first scan PR (#30) was meant to be closed
unmerged and **was merged**; its `READING_DATA_POOL` in this repository is
the legacy fixture folder, so it found nothing. This branch re-runs the
corrected scan as its first code commit and **removes**
`.github/workflows/scan.yml` and `tools/scan29.m` again, in their own
commit.

**Existing tests touched, and why.** A tag of 0 now warns by design. Four
warning-free assertions used a synthetic first record at tag 0
(`testBatchTools/testMultiMonotonicWarning`,
`testReadL1b/testVariableNameAdjustedStaysSilentOnCleanHeaders`,
`testUtilities/testMultiPartiallyEmptyRangeConcatenates`,
`testUtilities/testMultiSingleSurvivingRecordIsMonotonic`); their first
tag moves to 1 or 10 s. No asserted value depends on it.

**Release 1.2.0** in its own commit (`chore: version 1.1.0 -> 1.2.0`):
`Contents.m`, `version.m`, `docsrc/functionSpecs.json`, README and every
`Toolbox:` stamp; `Updated:` moves only where content changed (D).

**The legacy fixture path stays in 1.2.0.** G item 8 lets it go only
after a green run reports `0 via the legacy path`. The scan of this
branch measured the opposite: this repository's `READING_DATA_POOL` is
still `<ROOT>\RawData\tests\realdata`. Dropping the fallback is left
for the release after the variable changes.

**Prediction** (before any run), per class: `testReadL1b` 30 → **32**
(`testRcvTimeSingleColumnIsDetected`, `testZeroTimeWarnsCountsAndDrops`),
`testBatchTools` 15 → **16** (`testMultiForwardsDropZeroTime`),
`testRealData` 11 → **13** (`testCLK1B`, `testTIM1BZeroTime`), all others
unchanged. **158 passed + 0 failed + 1 incomplete = 159.**

---

## A2. Scope frozen — branch `claude/graceforreading-open-issues-88b9na`

**Frozen 2026-09-22, tier B** (no MATLAB and no DATAPOOL in the working
sandbox; the MATLAB suite runs in CI on the self-hosted Windows runner).
One PR carrying one commit per WP row, per GUIDE section 1.

**What is true after this branch**

| WP | issue | what this branch delivers |
|---|---|---|
| G-01 | #16 | `readL1bMulti` accepts a `[K x 1]` column, so the two-line `findL1bFiles` → `readL1bMulti` workflow printed in both help blocks runs. O-11 closes |
| G-03 | #18 | a measurement, not a guess: `ci/benchmarkParse.m` times one real ACT1B day and extrapolates the year; a non-blocking CI step runs it on the runner, where the file is. The fast-path decision is recorded from the number the run prints, not before it |
| G-04 | #19 | the reader gap V-13 names is closed: header variable names that are not MATLAB identifiers (`TSU Z-`, with a space) are parsed instead of dropped. The generic `prod_flag` path already covers AHK1B's variable columns and is now tested on an AHK1B-shaped fixture. `testRealData` carries ACH1B / AHK1B / LHK1B rows that skip until the files are in the pool |
| G-06 | #21 | `gracefoReading.verifyDataPool` verifies a pool against the checksum manifests its sources publish (the ISDC MD5 lists, the SHA-256 manifests written beside the data), reporting per file OK / MISMATCH / MISSING / UNLISTED with the manifest that made each claim |
| G-07 | #23 | `READING_DATA_POOL` is read as the DATAPOOL **root**: fixtures resolve as `<ROOT>\RawData\tests\realdata\<name>`, falling back to `<ROOT>\<name>` for one release so both values of the variable work. Help text, README and the CI reporting step say the same thing |

**Scope widened 2026-09-22, mid-branch, and why.** The freeze above put
G-02 (#17) and G-05 (#20) out of scope because the bytes they need
could not be reached — recorded as O-14. **The owner then supplied
them**: sixteen files, the classic RL02 products of 2008-01-01 for
GRACE A and B and both official event lists. O-14's discharge
condition was met exactly as it was written, so the two work packages
came into scope rather than waiting for a second PR. What that adds is
in the WP table below; the frozen rows above are unchanged, and the
green run they were measured on (35698502947) still stands as their
verdict.

| WP | issue | what the widening delivers |
|---|---|---|
| G-02 | #17 | classic GRACE read from **measured** layouts, not from a remembered handbook. O-1 closes |
| G-05 | #20 | `gracefoReading.readEventList` for TN-01 and TN-01a, reading without interpreting |

**Out of scope on this branch**

- ~~G-02 and G-05~~ — **superseded, see the widening above.** The
  original reason stands as a record: the sandbox's network policy
  denies `isdc-data.gfz.de` (measured 2026-09-22, `403 CONNECT`, for
  both the RL03 tree and `DOCUMENTS/TECHNICAL_NOTES/`), so the files
  could not be fetched. They were supplied directly instead.
- **Classic RL03 is still out of scope.** The files supplied are
  release 02. RL03 carries only KBR1B and SCA1B plus the transplant,
  and no RL03 file was available, so nothing here claims to read one —
  the record-length self-check is what will say so if its layout
  differs.
- ~~**Classic MAG1B and AHK1B are not read.**~~ **Half superseded
  2026-09-22**, after the owner supplied the GRACE Level-1B Data
  Product User Handbook v1.3 (JPL D-22027). **MAG1B is read**, named
  from its section 6.8. **AHK1B is still refused**, and the handbook
  is why it stays refused rather than why it might not: chapter 6 has
  no AHK1B entry at all. See O-15.
- No preprocessing code (CONCEPT, 2026-09-18).
- No whitespace sweep of the two over-length lines in `readL1bMulti.m`
  (section D): a sweep is its own change and this branch edits that file
  for G-01.
- **Deviation, recorded:** GUIDE section 1 says workflow changes stand
  alone in their own PR, while the same section allows only one open PR
  per repository. G-07 and G-03 each require a step in
  `.github/workflows/ci.yml`, so the workflow edits ride in this PR in
  **their own commit**, named in the PR body for line-by-line reading.
  Nothing else in the diff touches `.github/`.

---

## B. How to run

```matlab
cd('...\gracefoReading'); setup_gracefoReading          % the one setup (4.0.0)
results = runTest_gracefoReading; disp(table(results))   % the one test entry point: fast
results = runTest_gracefoReading("deep", 'DataPool', "E:\DATAPOOL");   % plus the full days
```

`runTest_gracefoReading('fast', 'Coverage', true, 'Exit', true)` is what CI runs
(`ci/runCI.m` through 3.1.1); it writes `artifacts/` and exits non-zero on red so a
batch call fails. Every function takes absolute paths and looks no data folder up
(`docs/DATA_POOL.md` section 1); only the tests read `DATAPOOL`.

Licence-free, needs no MATLAB, runs in about a second — use these before
every push:

```bash
python3 tools/sourceIntegrity.py     # files parse, exactly one help block each
python3 tools/auditHelp.py           # help blocks meet the standard
python3 tools/generate_docs.py       # regenerate html/ and the PDF guide (docs/)
git diff --exit-code -- html/        # the CI byte-identity check
```

**CI** (`.github/workflows/ci.yml`), two jobs, both required:
`documentation` on ubuntu (the three commands above) and `MATLAB suite`
on the **self-hosted Windows runner**. The five large PO.DAAC products
are not bundled; their location comes from the runner's `DATAPOOL`
(`READING_DATA_POOL` before 2.1.0), never from this file. Unset variable: the affected
acceptance points filter themselves out and the count drops.

---

## C. Key format knowledge — from real files, not from a handbook

This section is why v2 exists. **v1 failed on every real RL04 file**: it
parsed an invented header style, and the real one differs. Every rule
below was read off a real file.

- Header: a `variables:` list, entries `- varname:` with indented
  attributes (`units`, `comment`, `long_name`, `flag_meanings`, ...),
  terminated by `# End of YAML header`.
- `time_frac` is in **microseconds** in THR1B/MAS1B → scale 1e-6.
- `qualflg` / `prod_flag` are 8-character bit strings; **bit 0 is
  rightmost**.
- MAS1B has variable-length records: a declared conditional column
  appears in a record iff its `prod_flag` bit is set, in ascending bit
  order left to right.
- `units: char` marks character columns (`GRACEFO_id`, `time_ref`,
  `coord_ref`). `sca_id` is numeric but auxiliary (the `*_id` rule).
  `qual_rss` (SCA1B) is a genuine observation, not a flag.
- Epoch: MJD 51544, GPS seconds counted from **2000-01-01 12:00**, so
  `timeMjd = 51544 + floor((gps + 43200)/86400)`. Any test that
  hardcodes an MJD must derive it from this, not guess it.
- `readL1b` raises `noData` when a file holds no data records at all.
  An empty result from `readL1b` or `readL1bMulti` therefore always
  means a filter removed everything, never that the file was empty.
- **Classic binary record lengths, measured** (RL02 and RL03 alike):
  ACC1B 78, SCA1B 47, GNV1B 103, KBR1B 93, THR1B 179, MAG1B 63 bytes;
  MAS1B and AHK1B variable. AHK1B averages 60.5 bytes over the 2008
  day (8 700 records, 526 350 data bytes) because its `prod_flag`
  alternates between two patterns.
- **`prod_flag` is not one shape.** MAS1B's is **one byte** addressing
  eight columns that are all `double`. AHK1B's is **four bytes**
  addressing 29 columns of five types (7 `double`, 18 `single`,
  `uint8`, `uint16`, `uint8`, `int32`). `parseClassicBinary` takes
  both the flag width and every column type from `classicLayout` and
  never from the first column it sees; a set bit the layout does not
  define raises `classicUndefinedProdFlagBit` rather than guessing a
  width.
- **AHK1B calls its split time tag `rcvtime_intg`/`rcvtime_frac`**,
  not `time_intg`/`time_frac`, because it shares the ACC1A record.
  Same meaning, same microsecond fraction. The time detection accepts
  both spellings.
- **The classic ASCII variant is NOT the binary columns as text.** Two
  products deviate, both measured 2026-09-22 against the JPL read
  software's own `Bin2AsciiLevel1`, neither inferable from the binary
  record, and both silent if got wrong:
  - **MAG1B prints `GRACE_id` before `time_ref`** — the opposite of
    its binary order and of every other classic product.
  - **AHK1B writes `status` as eight bit characters**, so a decimal
    read gives 10 111 111 instead of 191. It is decoded back to a
    number, not exposed as a bit string, because it is conditional and
    only `NaN` can say "absent".
  `classicLayout.asciiNames` and `.asciiBitString` carry both; the
  parser reads them. The ASCII variant is also **not lossless** for
  AHK1B's single columns — `%.10g`, so 3.3e-10 relative.
- **A `_frac` suffix, not the literal name `time_frac`, is what marks
  a microsecond fraction.** AHK1B calls its `rcvtime_frac`; keying on
  the literal name defaulted the scale to 1 and put every ASCII epoch
  out by a factor of a million, silently. Fixed 2026-09-22.
- **The JPL GRACE Level-1 read software (`GraceReadSW_L1`, release
  2010-03-31) is in hand** as of 2026-09-22 — the producer's own
  reference implementation, and the authority that closed O-15. Its
  `GRACEiolib.h` declares one C struct per product, which independently
  confirmed **all seven** layouts this repository had already measured,
  name for name, including the MAG1B naming taken from the handbook
  the same day and ACC1B's nine columns. **Nothing from the archive is
  vendored into this repository** (owner's decision, 2026-09-22): it is
  an offline oracle, cited in the documentation, and every fixture
  still comes from the owner's own files.
- **The GRACE Level-1B Data Product User Handbook v1.3 (JPL D-22027,
  March 2010) is in hand** as of 2026-09-22 and is the naming source
  for classic MAG1B (section 6.8). Its chapter 6 has format records
  for ACC1B, CLK1B, GPS1B, GNV1B, IHK1B, KBR1B, MAG1B, MAS1B, SCA1B,
  THR1B, TIM1B, TNK1B, USO1B and the vector-offset products — and for
  **AHK1B it has none**. That absence is a fact about the document,
  established by reading it, not an assumption about it.
- **The Level-1B ATBD (JPL D-27672 / GRACE 327-741, v1.2, 2006) is
  also in hand** as of 2026-09-22, and what it is NOT is as worth
  recording as what it is. It carries **no record formats**: searched
  end to end, `prod_flag`, "Data Type", "Byte Length" and `qualflg`
  appear **zero** times, and AHK1B appears twice, both as a file name
  of `TimeCorrHK`. It therefore does **not** discharge the AHK1B half
  of O-15, and a later session should not re-open that hope.
  What it does give:
  - §3.1.4 step 8 **corroborates the nine-column ACC1B layout** — the
    correction that was O-1's headline finding — by saying ACC_1B
    carries the six compressed components *plus* the fit residuals
    plus flags. Third independent line of evidence, after the bytes
    and after ACH1B's declared columns.
  - §3.1.4 step 6 says residuals are compressed minus uncompressed
    **linear** acceleration, flagged above 10 µm/s². That is why
    there are three `acl_*_res` and not six, and the threshold
    matches the ACH1B header's `qualflg` bit 2 word for word.
  - Appendix G defines the three time frames and states that **GPS
    time is the corrected receiver time used in all Level-1B data** —
    the authority for `aux.timeSystem = 'GPS'`, and the meaning of
    the `time_ref` column (`R` receiver, `G` GPS).
  - §7.1 names `TimeCorrHK` as the producer of AHK1B, IHK1B, MAG1B,
    MAS1B, THR1B and TNK1B, matching the `SOFTWARE VERSION` line of
    the real MAG1B and AHK1B headers.
  - Its appendices (B CRN-class filter, D KBR combinations, E
    light-time correction, J SCA combination) are design authority
    for **timeSeriesPreparation**, not for this reader.
- **ACH1B declares the same nine observation columns as classic
  ACC1B**, measured on the real GRACE D file of 2020-01-01. Its
  `ang_accl_x/y/z` are identically zero in all 86 400 records: the
  hybrid transplant supplies linear accelerations only.

---

## D. Conventions

**Two integer types were corrected 2026-09-22** against the JPL read
software, which declares unsigned what this toolbox had signed:
`KBR1B`'s four SNR columns are `uint16_t` (were int16) and `THR1B`'s
42 counters are `uint32_t` (were int32). **Neither changes a value in
any bundled file** — the SNRs reach 690 of 32 767 and the counters
89 329 647 of 2^31 — so this is hardening against a large value on
some other day, not a bug fix, and no golden number moved. Recorded
because "no test changed" is the kind of claim that needs its reason
written down.


- camelCase; `arguments` block on every public function; error
  identifiers `gracefoReading:<fn>:<id>`; provenance footer
  (`Toolbox:` / `Created:` / `Updated:` / `Author:`) in every help block.
- **The help block is the single source of documentation.**
  `tools/helpparse.py` parses it; `generate_html.py` and
  `generate_guide.py` render from that parse. Editing `html/` or the PDF
  by hand has no effect and will be overwritten. Edit the `.m` help and
  run `python3 tools/generate_docs.py`.
  *Revision 3.0 correction:* the previous Conventions section told the
  reader to edit `docsrc/functionSpecs.json` and regenerate. That
  contradicted the v2.3.0 section three paragraphs above it in the same
  file. `functionSpecs.json` now carries toolbox-level metadata only
  (name, version, date, summary); function bodies come from the help
  blocks.
- `Updated:` moves when a file's *content* changes, not when its version
  stamp does. A version bump rewrites 28 stamps and must leave
  `Updated:` alone in the files it did not otherwise touch.
- Every identifier a public `.m` raises must appear in that function's
  generated HTML page — `testDocConsistency.testErrorIdentifiersDocumented`
  checks it, and it fails on a stale page long before a human notices.
- Real-data expectations are derived independently (the Python reference
  in `tests/oracles/`) *before* being hardcoded in a MATLAB test.
- Line length 100. Two lines in `readL1bMulti.m` exceed it and predate
  the rule; a whitespace sweep is its own change, never mixed with a fix.

---

## E. Obligations

Each has an owner and a re-entry condition. This is the list; nothing
outside this table claims to be one.

| id | obligation | owner | re-entry |
|---|---|---|---|
| O-1 | **CLOSED 2026-09-22 — the classic layouts are measured.** The owner supplied the RL02 products of 2008-01-01 for GRACE A and B, and the binary layouts of ACC1B, SCA1B, GNV1B, KBR1B, THR1B and MAS1B were derived from those bytes: for each, the declared record count times the derived record length reproduces the data section **exactly**, the first epoch equals the header's TIME FIRST OBS, and a physical quantity was checked (quaternion norm within 1e-6 of unity in all 16 818 + 17 222 SCA1B records; orbit radius 6827-6862 km; range-rate against the derivative of the biased range to 5.8e-6 m/s; thruster- and tank-based spacecraft mass agreeing to 4 g). The assumed table was **wrong**: ACC1B has nine observation columns, not six — the three residual columns were missing entirely. `classicExperimental` no longer fires for the binary variant — nor, since revision 4.2, for the ASCII one, which was measured against the producer's own converter and turned out NOT to be the binary columns as text (MAG1B swaps two of them). Nothing remains | — | — |
| O-2 | **GROOPS export conventions unverified — now half-closed on the READ side.** Five real GROOPS files (ITSG, version tag `20200123`, identical to the writer's) were read on 2026-09-14, so the reader is verified against real output. The WRITER is not: real GROOPS emits a type-name comment, a column legend and a rule that `writeGroopsInstrument` does not, and it writes `1` as the second header integer where the writer writes the column count. An exported file is therefore still not known to be readable by a GROOPS installation. *Original entry:* `writeGroopsInstrument` writes `groops instrument version=20200123`, a two-integer type/dim header, a lone record count and decimal-MJD records, per the known structure. Neither writer nor reader has been checked against a real GROOPS installation. `NonGravForces` WP-34 (its O-19) closes this from the other side | owner | before production export |
| O-3 | **CLOSED 2026-12-04 (3.0.0): one version authority.** `Contents.m` line 2 is the version; `version.m` reads it at run time (no literal; `testUtilities/testVersionComesFromContents`), the doc generators and `auditHelp.py` read it through `docsrc/toolboxmeta.py`, and `functionSpecs.json` carries no version (`toolboxmeta.load_spec` refuses one). The help footers stay, as ci-actions `matlab-audit` A3 requires them, and are rewritten with `Contents.m` by `python3 docsrc/bumpVersion.py X.Y.Z [date]`. Was: three literals reconciled by tests, 28 stamps by hand | — | — |
| O-4 | **CLOSED 2026-09-22.** `v1.1.0` is an **annotated** tag on the merge commit `2c0d7d8` with a GitHub release, which is what VERSIONING.md asks for and what no previous release of this repository had. `v1.0.0` and `v1.0.2` remain lightweight and are left alone: tags are immutable and the correction was always forward-only. Nothing further is owed | — | — |
| O-5 | **Superseded in part, 2026-09-22.** Classic GRACE binary products ARE now read (O-1). What remains true is narrower and not a gap: the GRACE-FO releases this toolbox targets publish ASCII only, so there is no binary GRACE-FO product to support | — | if a binary GRACE-FO product ever appears |
| O-76 | **CLOSED 2026-12-05 (owner: "All approved").** Section 4 names `gracefoReading.downloadItsg`; the same text and digest `d7b421ad...79c8` go into gracefoReading, timeSeriesPreparation, NonGravForces, lgdToolbox, orbitintegration, odeSuite, lsqvce, geoMap, referenceSystem and shAnalysis, one PR each | — | — |
| O-20 | **CLOSED 2026-12-04 (owner: amend the convention in all ten repositories).** Sections 3 and 4 name ACX2 and `gracefoReading.downloadL1b`/`downloadL1a`; the same text and digest `3beb0742...437e` went into gracefoReading, timeSeriesPreparation, NonGravForces, lgdToolbox, orbitintegration, odeSuite, lsqvce, geoMap, referenceSystem and shAnalysis, one PR each. Was: the convention named three download functions and no ACX2 | — | — |
| O-6 | **RL05+ header conventions are unknown.** If PO.DAAC changes them, extend `internal/parseHeaderVariables.m` and add the new files to `tests/realdata/` | owner | when RL05 appears |
| O-15 | **CLOSED 2026-09-22.** Both halves. MAG1B was named from the GRACE Level-1B Data Product User Handbook v1.3 (JPL D-22027) section 6.8. AHK1B - the half this row was narrowed to, with the discharge condition "the GRACE Level-1 *Software* Handbook ... or a real GRACE-FO AHK1B header" - was closed by something better than either: the **JPL GRACE Level-1 read software** (`GraceReadSW_L1`, release 2010-03-31), the producer's own reference implementation. `GRACEiolib.h` types `AHK1X_t` as `ACC1A_t` and `ReadACC1AFRecord.c` walks the flag bit by bit, giving the two facts no single file could reveal: `prod_flag` is **four bytes** (29 conditional columns, not 8) and those columns carry **five different types** (7 double, 18 single, uint8, uint16, uint8, int32). Verified, not trusted: the walk consumed the data section **to the byte** on four files - JPL's 2003 RL00 samples for A and B and the RL02 files of 2008-01-01 for A and B - and the named supply rails come out at nominal (+15 V 14.91, -15 V -14.90, +5 V 5.05, +48 V 50.18, -48 V -50.39), which is the oracle, since one wrong width garbles everything after it. The same archive independently confirmed all seven other layouts struct by struct and corrected two integer types (see D). Nothing from it is vendored | - | - |
| O-10 | **`neutralDensity` is not in the product table.** The ITSG server publishes it and the README gives two different column layouts for releases 1.0 and 1.5/2.0, but no real file was read, so no entry was written. It parses as a generic GROOPS file and warns `productNotRecognised`. Writing the entry from the README alone is the mistake O-1 records | owner | when a real neutralDensity file exists |
| O-16 | **CLOSED 2026-11-29: `gracefoReading.fetchAeiLri1b` reads the dataset's CKAN listing (the owner named https://data.uni-hannover.de/dataset/aei-lri1b-v52), so the opaque resource identifiers no longer matter.** Was: **The AEI LRI1B v52 product has no fetch.** gracefoReading owns `GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/` (docs/DATA_POOL.md section 3), but the data are served by data.uni-hannover.de as quarterly zip files (312 MB for 2020 Q1) under CKAN resource identifiers that are not derivable from a date. The files in the pool sit where timeSeriesPreparation's D-6 put them, `GRACEFO/L1B/AEI_v52/LRI1B/<yyyy-mm>/`, with a SHA-256 manifest naming those paths, so `MovePool` does not move them. The catalogue entry has `fetch = []`, and the setup prints that it skipped the product | owner | when the resource identifiers of the quarters wanted are known (or the CKAN API is to be read): add `fetchAeiLri1b` and its catalogue default |
| O-17 | **CLOSED 2026-11-29 by the owner: the kinematic orbits belong to gracefoReading** (convention section 3 amended; `gracefoReading.fetchKinematicOrbit`). Was: **gracefoReading keeps one download of a product it does not own.** The ITSG kinematic orbit of 2020-01-01 belongs to NonGravForces (`ITSG/operational/<sat>/<product>/<yyyy>/`), but NonGravForces offers no single-file fetch and gracefoReading does not depend on it, so the test-data step downloads that one file itself, into the owner's folder under the owner's naming (kept `.gz`). Section 4 of the convention says such a second download goes | owner | when NonGravForces exposes a fetch gracefoReading may call (or the owner's setup brings the file): drop that download and keep the lookup |
| O-18 | **CLOSED 2026-11-29 by the owner: "Keep the ITSG excerpts."** The five files stay committed with the acknowledgment in `THIRD_PARTY_NOTICES.md`; no generated replacement. Was: **Redistribution of the ITSG excerpts is unclear.** The five 60-record ITSG files in `tests/realdata` (committed since 1.1) come from a server whose README grants use "for any application" and asks for an acknowledgment, but names no licence and says nothing about redistribution (read 2026-11-29). Plan D4 says "where unclear, a generated fixture"; they were kept because they predate the plan and replacing them would drop the real-bytes evidence `testItsgProducts` rests on. No new ITSG excerpt was added | — | — |
| O-19 | **CLOSED 2026-11-29: measured 1 min 39 s** (CI run 46260152660, `local / MATLAB local`, 193 / 0 / 0). Was: the fast tier's CI time on A8 not yet measured (D6: 5 min or less) | — | — |
| O-20 | **GRACE-FO `GPS1B` (C and D) and `IHK1B` of C are refused by `readL1b` with `columnMismatch`** on the published day 2020-01-05 (measured 2026-12-15 through `readL1bDay`, which leaves them out and names them in `meta.skipped`); `IHK1B` of D is read. Neither file was looked at: the cause is not known, and no layout is to be guessed | next session | when one of the two products is needed: read the header and the first records of the real file (`poolFiles`), then decide between a reader change and a documented refusal |
| O-7 | **CLOSED 2026-09-22 — measured, then decided.** `readL1b` takes **7.801 s** on one real ACT1B day (86 400 records, 13.5 MB), of which `fileread` is 0.059 s: parsing is 99.2 % of the cost. A year extrapolates to **47.5 min**. No fixed-layout `textscan` fast path is built, and not for want of headroom — see section A for the two reasons (47.5 min/year is not a bottleneck and `'CacheDir'` pays it once; and it would be a second parsing path for one of the reader's three record grammars). `ci/benchmarkParse` and its CI step stay, so re-opening it costs one command | — | a campaign run of X-15 measuring parse time as its dominant cost |

Closed: **O-14** (G-02 and G-05 blocked on unreachable bytes) — opened
and discharged on 2026-09-22. It was opened because the DATAPOOL is
invisible to a Claude Code session and the environment's network policy
answers 403 to the ISDC host; it was discharged the same day by the
owner supplying the sixteen files directly. The obligation did its job:
it stated a precise condition, and that condition is what was met. The
network measurement stays recorded in A2, because it will be true again
next time.

Closed: **O-11** (`readL1bMulti` could not take what `findL1bFiles`
returns) — fixed 2026-09-22 in this branch as G-02's sibling G-01, issue
#16. The declaration is unsized and normalised on entry, and the
documented two-line workflow is run end to end by
`testBatchTools/testFindL1bFilesOutputFeedsMultiDirectly`, which fails
on the old declaration.

Closed: **O-12 of `NonGravForces`** (issue #6, `readL1bMulti` raised
`MATLAB:badsubscript` on an all-empty `TimeRange`) — fixed in 1.0.1,
PR #7, merged 2026-09-08.

Closed: **O-9** (the ITSG date range). `findItsgFiles` and
`readItsgProductMulti` were added 2026-09-14, mirroring `findL1bFiles`
and `readL1bMulti` so the ITSG side reads the same way as the L1B side.
The one limitation worth carrying forward is in the tests, not the code:
only one date of real ITSG data exists here, so the batch suite exercises
the mechanics on synthetic multi-day files and leaves the parsing of real
bytes to `testItsgProducts`.

Closed: **O-8** (the TU Graz reader, issue #11). Opened 2026-09-14 when
the format could not be reached and discharged the same day when five
real products were supplied. Its re-entry condition — "one real file per
sub-product in `tests/realdata/`" — is exactly what discharged it, and
the five trimmed fixtures now in that folder are what keep it closed.
The half of it that remains is O-2's writer side, not this.

---

## F. Record of decisions

| date | decision | why |
|---|---|---|
| 2027-01-01 | **6.2.1: every `tests/t*.m` must give at least one test, or the run stops before its first.** | `TestSuite.fromFolder` leaves an unreadable file out with a warning only. The same check is in gravityRecovery 0.43.1 (`internal.checkTestFiles`), where CI had passed with 212 of 264 tests. |
| 2027-01-01 | **6.2.0: the cache keeps the products asked for, and nine small ones with them.** The marker names the products kept; no such line means everything, so older caches stay valid and 6.1.1 replaces a partial folder by a full one. Products are only ever added to a folder, never removed or replaced: other callers may be reading it. | Measured on matthiaspc: 365 GB extracted, 314 GB of it AHK1B, IMU1B, LHK1B, LSM1B, MAG1B, GPS1B, GNI1B, TNK1B that nothing reads. MATLAB's `untar` has no selection, so the archive is still extracted whole and then thinned; the nine (a tenth of the volume) stay together so that reading a day opens its archives once. |
| 2026-12-18 | **6.0.0: every option through the common options engine.** The options standard of every astrobayer toolbox (ci-admin `docs/OPTIONS_STANDARD.md`): one front `gracefoReading.optionSet` (`options` an alias that warns for one MAJOR, because `options.m` cannot sit beside a class `Options.m` on Windows in the other toolboxes), one entry helper `gracefoReading.internal.optionsEntry`, one schema file `private/optionsSchemas.m`, the carried engine, entry and two test classes. A target has the name of its function; the two shared option sets of 5.0.0 (`readL1b` for `readL1bMulti`, `readItsgProduct` for `readItsgProductMulti`) stay, as each name is a function. The open list of 5.0.0 is closed: the thirteen remaining functions are on the engine, `'DateRange'` has one default, deprecated names are engine aliases (they warn now), `readEventList` offers `"gpsns"`. What is data stays out of the options: the downloads' `'Transport'` (function handles, for tests). Tab completion from the schemas stays open | The owner, 2026-12-18, for every toolbox: "I wanted one single scheme for all. It starts to become a confusing mix", "Let's go for the three waves", "optionSet everywhere" |
| 2026-12-17 | **5.0.0: options through a schema, the readers first.** A function that takes options starts with `options = gracefoReading.options("<target>", varargin{:})`; the target's schema in `+internal/optionsSchemas.m` is the ONE place of an option's name, default, class, size, admitted values and description. A target is an option set, not a function: `readL1b` and `readL1bMulti` share `"readL1b"`, so the multi-file reader hands its stamped struct to the single-file reader, which returns it unchecked (the stamp: target, schema version, engine, level, SHA-256 of the content). The positional arguments keep their `arguments` block; the options are `varargin` of an `arguments (Repeating)` block, so D's rule (an `arguments` block on every public function) holds. The engine (`+gracefoReading/private/optionsEngine.m`) and its suite (`tests/tOptionsEngine.m`) are CARRIED: identical in every astrobayer toolbox, never edited here; the suite pins the engine's SHA-256 (line ends normalised), and `tools/auditHelp.py` (`CARRIED`) and `testHelpMetadataAndAuthorship` excuse the suite from the toolbox's version stamp only. Identifiers: a wrong option value is `gracefoReading:options:*`; the three this toolbox documented before stay (`readL1b:badTimeRange`, `readL1b:conflictingQualityOptions`, `path:notAbsolute`), named by the schema or by the data convention. Defaults unchanged, pinned one by one in `testOptions/testDefaultsAreThoseOf420`; the help blocks are checked against the schemas (`testHelpNamesEveryOptionWithItsDefault`). `'TimeFormat'` of `readL1bDay` stays `"gpsns"`: the row of 2026-12-15 below decided it, so it is no drift. Fixed as a drift: `readL1bMulti` declared `'TimeRange'` without the validator. **Open, the next release:** the downloads, the finders, `verifyDataPool`, `readEventList`, the GROOPS functions and the rest still carry their own declarations, with `'DateRange'` defaulting to `[]` or `datetime.empty`, `'Verbose'` three-state in `verifyDataPool` only and `readEventList` without `"gpsns"`; tab completion of the options of the five readers (a `functionSignatures.json` made from the schemas) is not built; the canonical copy of the engine has no home yet (ci-admin is proposed) | The owner, 2026-12-17, asked for a concept for functions with many, repeating options that are complete when passed or can be completed by a call, and tested early; approved it ("Approved. Start implementing", "ensure no drift"), chose bottom-up with this toolbox first, and for it: a major release, datetime values in the engine, "fix the drifts", the readers first. Measured before: 19 public functions with 84 option declarations of 41 distinct names; `readL1b` and `readL1bMulti` declared the same eight, and the copies had drifted apart. The concept and its measurements: the project document `Options_concept_2026-12-17.md` |
| 2026-12-15 | **4.2.0: `readL1bDay`, one `.mat` file per day and satellite.** `<OutDir>/<yyyy>/gracefoL1b_<C\|D\|Y>_<yyyy-mm-dd>.mat`, one variable per product (`time`, `obs`, `aux`, `file`) and `meta`; the pair's products (KBR1B, LRI1B; satellite id Y in the file names) are a third file, not copied into C's and D's. Time tags default to `"gpsns"` (int64, exact). `'OutDir'` is absolute and never inside the pool except below `<pool>/cache` (the pool holds downloads as downloaded, `docs/DATA_POOL.md`). A day file is reused only when written by the same toolbox version from the same archives (name, bytes, date) with the same `'Products'` and `'TimeFormat'`. A product that cannot be read is left out and named in `meta.skipped`; no product at all is `noProducts`. `'CacheDir'` of `readL1b` (per product file) is unchanged | The owner, 2026-12-15: "It currently saves files per product in mat-files. I need it as one daily mat-file"; asked back, he chose a new daily file, one file per satellite, and that the per-product read files of the Route B stage functions (outside this repository) are replaced by it. One file per satellite rather than one per day keeps a file at the size a stage loads (C alone: the accelerometer, attitude and orbit of one satellite) and lets C and D be read in parallel. The per-file parse cache stays because `readL1b` on a single file has no day to belong to |
| 2026-12-11 | **4.1.0: a reader also takes a bare file name on the MATLAB path.** Files only: a name without a folder part that `which` finds (the current folder included) is read from the full path `which` names; a name with a folder part, a relative folder and a file to write stay refused. `docs/DATA_POOL.md` section 1 amended in every repository | The owner, 2026-12-11, after 4.0.0 had refused such names: "A filename on the Matlab path shall be fine"; asked, he chose files only, all repositories |
| 2026-12-11 | **4.0.0, MAJOR: the pilot of the unified setup, test and data rules for every astrobayer MATLAB toolbox.** (1) one `setup_<reponame>.m` in the root, always saving the path, `Save=false` for CI and tests, dependencies checked and never fetched; (2) one `runTest_<reponame>.m` with the tiers `"fast"` and `"deep"`; (3) no setup downloads, it prints source, files, format and folder per product, and the download functions run only when called, with the absolute folder to fill; (4) every function takes absolute paths, a relative one is refused, nothing looks the pool up, and `dataPool()` is an optional helper (argument, else `DATAPOOL`; the preference `astrobayer/dataPool` is gone). toolboxInstaller is not converted (deprecated). No deprecation wrappers: old entry points are deleted | The owner, 2026-12-11: "The setup of the various repos is currently very confusing. Some do add path permanently, some download data, some do testing, some have a data pool"; the answers to the questions asked that day fixed each point. gracefoReading is the pilot; the other repositories follow the approved pattern, one pull request each. The archive cache of `findL1bFiles`/`verifyDataPool` moved below `tempdir` unless `'DataPool'` is given, because using the pool `DATAPOOL` named was exactly the implicit lookup rule (4) removes |
| 2026-08-01 | Rewrite as `+gracefoReading`; v1 (`graceReading`, `readGraceFoL1b`) superseded | v1 failed on every real RL04 file |
| 2026-08-01 | Parsing rules implemented and verified in Python first (`tests/python_reference/validate_realdata.py`) against the seven real 2020-01-01 products, then hardcoded in `testRealData` | an expectation derived from the code it tests proves nothing |
| 2026-08-14 | `'TimeFormat',"gpsns"` computes int64 GPS nanoseconds by integer arithmetic and never round-trips through double | 2020-era GPS-ns values are ~6.3e17, past double's exact integer range (2^53) |
| 2026-08-14 | Cache key is a SHA-256 of content **plus the toolbox version** | caches self-invalidate on upgrade instead of silently serving an old parse |
| 2026-09-06 | Renumber 2.3.0 → 1.0.0 | no tag, no release, nothing published was rewritten; 2.3.0 was reached without a rollout |
| 2026-09-06 | `docsrc/mfile.py` becomes the single point of access for help-block boundaries | four copies of the rule "the declaration is line 1" existed and all four were wrong the same way; writer and auditor shared the error, so the audit certified files MATLAB could not parse |
| 2026-09-08 | `readL1bMulti` returns clean empties for an all-excluding range rather than erroring, and reports it with `noRecordsInRange` | erroring would make the two readers disagree on one input class and would keep `NonGravForces` `l1bLoad`'s single/multi split alive permanently; silence would hide a wrong `TimeRange` |
| 2026-09-08 | `localWarnNoRecords` derives every number in its message from the run | diagnostic text is a claim too (R3); a message restating the call can drift from what happened |
| 2026-09-14 | Issue #11 stopped **before** implementation and recorded as O-8 instead of being built from the layout the issue quotes | the issue itself asks to "check rather than assume", and the check is impossible from here. `resolveTime` already states the governing rule for this repository: a unit "is a property of the file, not of the product family. Do not infer a unit from a sibling product" — building the Graz reader from the COST-G benchmark layout is exactly that inference |
| 2026-09-14 | `readGroopsInstrument` recovers the epoch from the printed **digits** (integer split at the decimal point, int64 throughout) rather than from `sscanf('%f')` | measured, not assumed: over 100 000 epochs of 2020-01-01 the double path misplaced tags by up to **314 ns** and the digit path by **0 ns**. Without this, `'TimeFormat', "gpsns"` would return nine digits of which three are noise |
| 2026-09-14 | `readGroopsInstrument` validates time tags **before** the declared column count | CI run 34807682341 showed the other order naming the wrong cause: a tag like `58849.5.5` makes `sscanf('%f')` return three values where two columns were declared, and `fifty` returns none, so both were reported as `countMismatch` when the real fault was the time tag. R3 — a diagnostic is a claim too |
| 2026-09-14 | Issue #11 implemented from five real files rather than from the layout the issue quoted | the files arrived, so O-8's re-entry condition was met. Every structural claim in the reader was read off the bytes: the comment lines, the type names and codes, and the second header integer being 1 against 3/4/6/9 columns — which the issue's quoted layout would not have revealed |
| 2026-09-14 | `readItsgProduct` excludes zero-padding columns from OBS and verifies the exclusion against the data | the GROOPS ORBIT type always writes 9 columns; a kinematicOrbit file fills 3. Returning the zeros would give a caller exactly 0 m/s at every epoch of a kinematic orbit. The documentation says which columns are carried, so the check fires when a file disagrees with it rather than trusting either side alone |
| 2026-09-14 | The frame and time system are recorded with their provenance, never inferred from the file name alone | measured: no frame or time-system string appears anywhere in the files. The product README supplies both, keyed on the product, and the product comes from the name — so `aux.frameSource`, `aux.timeSystemSource` and `aux.productSource` say how each answer was reached, and an unrecognised product gets no frame at all |
| 2026-09-14 | `readItsgProductMulti` checks the product first and does not check the frame at all | the frame is derived from the product and `'Frame'` is forwarded to every file, so equal products already mean equal frames. A frame check could never fire, and a documented identifier that cannot be raised is a promise the function cannot keep — the same standard `auditHelp.py` enforces in the other direction |
| 2026-09-14 | `readItsgProductMulti` declares `fileNames` unsized and normalises it, rather than copying `readL1bMulti`'s `(1,:)` | `findItsgFiles` returns a `[K x 1]` column, exactly as `findL1bFiles` does. Copying the declaration would have reproduced O-11, where the documented two-line workflow fails for more than one file |
| 2026-09-18 | The preprocessing concept is the design authority for preprocessing, accelerometer calibration and LRI/KBR processing across the ecosystem. It was drafted here on branch `claude/preproc-concept` and moved to `astrobayer/timeSeriesPreparation` `docs/` at X-00a (timeSeriesPreparation#2); decisions Q1–Q16 are in its section 11 and not restated here. **Consequence for this repository:** no preprocessing code; reader obligations G-01 #16 (= O-11), G-02 #17 (= O-1), G-03 #18 (= O-7), G-04 #19, G-05 #20, G-06 #21 | owner |
| 2026-09-18 | **Correction, measured after the merge:** PR #15 was merged with a **merge commit** (`de87fbf`, parents `a18e9ad` and `4a6bc8c`), not squashed as planned, and its branch was deleted. The tree is as intended (net change `HANDOVER.md` only; CI on `main` run 35392857232 green), but `main`'s history now contains every concept draft (`2d7a06c` … `4c08cb7`) and the two input zips (AccelBiasScaleToolbox 2.4.2, sigtools 1.3.1; about 2.7 MB). Accepted: removing them would mean rewriting `main`, which the ruleset forbids and nothing requires. The concept's pre-move history stays reachable from `main` up to `4c08cb7` | measured 2026-09-18; the planned squash (concept Q14 item 5) did not happen |
| 2026-09-22 | The classic binary layouts were derived from the bytes and each checked against a PHYSICAL quantity, not read from the handbook | The handbook was not at hand, and a layout from memory is what O-1 records as the v1 failure. A structural check alone would not have been enough either: a wrong offset yields plausible numbers. The quaternion norm, the orbit radius, the range-rate against the range derivative and the two independent spacecraft masses are oracles the file cannot satisfy by accident — and one of them caught the real error, ACC1B having nine columns where the assumed table had six |
| 2026-09-22 | **Superseded for MAG1B the same day, by the handbook arriving.** MAG1B's columns are now named from JPL D-22027 section 6.8 and the product is read; AHK1B stays refused, and the handbook is the reason it stays refused rather than the reason it might not - it has no AHK1B format record at all. The entry below stands as the record of why refusing was right while the document was missing | the discharge condition O-15 stated was met exactly as written, which is what a well-written obligation is for |
| 2026-09-22 | Classic MAG1B and AHK1B are REFUSED although their structure was measured | Structure is not a layout. Ten of MAG1B's thirteen columns have no name that any document here supplies, and AHK1B's conditional columns have per-bit types a single file cannot reveal. Returning columns under invented names would be worse than refusing, because a caller cannot tell an invented name from a measured one. O-15 records exactly what is known so the gap closes in minutes when the handbook appears |
| 2026-09-22 | **Reversed the same day, and the caution paid for itself.** The ASCII variant was measured against the JPL read software's own `Bin2AsciiLevel1`: the inference it shares the binary column table is **false for MAG1B**, which prints `GRACE_id` before `time_ref`, and AHK1B writes `status` as bit characters. Holding the warning until a real measurement existed is exactly what kept two silent corruptions out of the toolbox. The entry below stands as the record | the warning now fires only for caller-supplied `ColumnNames` |
| 2026-09-22 | The classic ASCII variant keeps its `classicExperimental` warning although it now shares the corrected column table | The correction was measured on the BINARY variant. That the ASCII variant of the same product carries the same columns is a sound inference and it is what the shared table assumes, but it is an inference, and no real classic ASCII file has been read here. The warning is the difference between the two, stated |
| 2026-09-22 | `readL1b` reads BYTES and derives text from them, rather than reading text | A char read applies the file encoding, and an arbitrary binary record is not valid UTF-8: bytes would be replaced or merged and the records destroyed, silently, because the ASCII header would still look perfectly readable. `char()` over a uint8 row is byte-exact, so the text paths see exactly what they saw before |
| 2026-09-22 | The classic binary dispatch reads the FILE FORMAT field by its RAW key text, not by a sanitised field name | `makeValidName` rewrites "FILE FORMAT 0=BINARY 1=ASCII" in a way that is its business; guessing the result would silently route a binary file through the text parser. Finding the field also required widening the header key pattern, which had never admitted "=" and had been dropping that record — and two others — without a word |
| 2026-09-22 | `readEventList` returns TN-01a entries as date plus text, and extracts no manoeuvre windows from the prose | CONCEPT 9 is explicit that nothing is inferred that a list states, and the interpretation belongs to X-05. TN-01a is an operators' log written by different people over years; a regex over it would look like structure and behave like a guess. TN-01's declared value count IS structure, and that is parsed exactly — all 3 402 lines of the published file parse under it, measured |
| 2026-09-22 | A TN-01 row commented out with a leading "x" is kept and flagged, not dropped | Dropping it would lose the record that the value was once there, which is precisely what a caller reconstructing a history needs. `disabled` lets the caller decide, which is the same reason the unparsable line numbers are returned rather than swallowed |
| 2026-09-22 | The epoch arithmetic moved to `internal/gpsSecondsToMjd`, shared by the ASCII and the classic binary parsers, and it returns the epoch integer too | The 2026-09-14 entry says why in its own words: the formula was once about to live in two files, and a divergence would shift every epoch of one reader with nothing visible to say so. The classic binary parser would have been that second file. The epoch integer 51544 comes back from the helper for the same reason — a second copy is a second thing to get wrong |
| 2026-09-22 | A record may exceed its declared column count only where the last declared variable says so **in its own comment or long_name**, and then it takes the rest of the line verbatim | Read off real LHK1B: `comment: Entire remaining portion of each record`. Two rules were available and only one is file-driven. "The last column is text" would have keyed on `units: char`, which `sensorname` does not declare, so it would not have fired; "surplus tokens go to the last column" would have weakened the row-integrity check for every product. The header's own sentence is the licence, so the check stays strict everywhere else and a SHORT record is still an error |
| 2026-09-22 | The shared real-data invariant asserts **non-decreasing** epochs, not strictly increasing | LHK1B is long format — one record per sensor per epoch — and opens with three records sharing 631108800.872776889. Strict monotonicity is a property of the one-record-per-epoch products, not of L1B as such, and asserting it in a shared helper would have made a correct file look corrupt |
| 2026-09-22 | The LHK1B fix waited one CI round for a header dump instead of being written from the owner's description of the format | The description (sensortype, sensorvalue, sensorname) was right and would have produced a working reader, but by inference. The dump then showed two things the inference did not: the licence is a sentence rather than `units: char`, and the product is long format. Both would have been defects. One round of CI is cheaper than either |
| 2026-09-22 | `internal/variableFieldNames` becomes the single point of access for the variable-name → struct-field mapping, applied to the WHOLE ordered list rather than per name | `matlab.lang.makeValidName` is not injective: `+` and `-` both become `_`, so AHK1B's `TSU_Y+` and `TSU_Y-` collapse onto one field and one real temperature column silently overwrites the other. Per-name calls cannot see a collision, and there were four of them in three files — the 2026-09-06 failure mode exactly. The mapping is the identity on every name in every product read so far, so no existing fixture moves |
| 2026-09-22 | A renamed field is reported by `readL1b:variableNameAdjusted`, and `aux.variableNames` / `aux.obsNames` keep the declared names | R3 — silently changing the name a caller matches on is the same class of defect as silently changing a number. The declared name stays the interface; the field name is a per-file detail, and `aux.variableFieldNames` gives the mapping |
| 2026-09-22 | The G-04 acceptance rows for ACH1B, AHK1B and LHK1B assert invariants and documented facts, not golden numbers | No one in this repository has read those files. A golden number derived from a file nobody has seen is an assumption dressed as a measurement — O-1 again. The invariants (record count, strict monotonicity, every declared variable reachable under its own field) are what the reader promises for any product, and the last of them is precisely what failed before the `variableFieldNames` change |
| 2026-09-22 | `verifyDataPool` reports UNLISTED files rather than leaving them out, and an unlisted file does NOT clear the `ok` verdict | "Not checked" and "checked and correct" are different answers. ITSG and ZARM publish no checksums at all (V-15), so a report that showed only verified files would be read as covering the pool. An unlisted file is not a failure either, so it is said out loud without failing the verdict |
| 2026-09-22 | The digest algorithm is taken from the digest LENGTH, not from the manifest's file name | The same rule `resolveTime` states for units: it is a property of the line, not of the family it sits in. A list called `SHA256SUMS_…` that holds MD5 digests is read as what it contains, and a BSD tag that disagrees with its own digest length names no algorithm at all |
| 2026-09-22 | `ci/benchmarkParse` reports `fileread` alone beside the total, and is `continue-on-error` in CI | The total alone cannot answer O-7: a fast path can only win back the difference between parsing and reading the bytes. And a measurement that can turn a green suite red would be an acceptance point, which it is not — it asserts nothing |
| 2026-09-22 | `<ROOT>\<name>` stays a fixture candidate for exactly one release beside `<ROOT>\RawData\tests\realdata\<name>` | Deleting the repository-level variable and switching to the organisation one is one step; without the fallback that step would also turn a green run into a row of skipped acceptance points, and the two causes would be indistinguishable. The CI step prints which candidate answered, so the switch is measured rather than assumed |
| 2026-09-22 | The `.github/` changes ride in this PR, in their own commit, instead of a separate PR | GUIDE section 1 asks for both "workflow changes stand alone" and "one open PR per repository", and G-07 and G-03 each need a CI step. The commit is isolated and named in the PR body for line-by-line reading, which is what the rule protects. Recorded rather than done quietly |
| 2026-11-09 | The test-data list lives in this repository as `tests/data/SOURCES.json` (the registry's `tests.data.sources`, verbatim, under `schema` 1), and `testDataSources` derives the pool names from the tests and requires them to EQUAL the listed files | The owner's request: the installer reads the list from the repository. A list kept beside the tests but not compared with them is the second authority R1 forbids; equality in both directions catches a new pool fixture without an entry and an entry no test reads. Bundled `requireFile` names (MAS1B, THR1B, ACH1B) are excluded because the bundled file satisfies them; `resolveFixture` names are pool-only and always included |
| 2026-11-28 | `setupGraceFOReading` takes `options.Save (1,1) logical = true` and calls `savepath` after `addpath`; a failing `savepath` (nonzero status or an error) WARNS `gracefoReading:setup:savepath`, it does not error | The owner's decision for toolboxInstaller 3.1.0's *Save path (savepath)* tick box, default on in all five repositories alike (the installer passes it by name). Warn, not error: the toolbox is on the path for this session whatever `savepath` did, so an error would report a failure of the part that worked (R4: say it, do not refuse). Tests run against a stub `savepath` behind a fatal `which` guard, and CI's benchmark passes `Save = false`, so neither ever writes a real `pathdef.m` |
| 2026-11-28 | gracefoReading owns the Level-1 day folders of the pool and fetches them for every toolbox (`gracefoReading.fetchL1b`), and its setup does the whole installation (`DataPool`, `TestData = true`, `Fetch = "default"`, `MovePool = false`, `Downloader`) | The owner deprecated toolboxInstaller the same day ("another layer of a job that a git command is doing") and approved the data-pool convention, `docs/DATA_POOL.md`. Everything is on by default; the setup states the size first, skips what is there and warns (does not error) when no pool is set or an item fails, because the path and documentation steps worked and the user must see what did not |
| 2026-11-28 | The pool ORDER lives in `internal/resolvePool`, read by `gracefoReading.dataPool` (which errors and warns) and by `testRealData.resolvePool` (which must not: an unset pool skips the real-data points) | R1: one order, two judgements of its answer. Only `READING_DATA_POOL` is read as a fallback: the hard-coded `E:\DATAPOOL` and the other toolboxes' preferences the convention lists were never read here, so reading them now would be new behaviour, not a fallback |
| 2026-11-28 | One download path, `internal/fetchArchive`, for `fetchL1b` and the setup's test data; one composer of ISDC names and day folders, `internal/l1bArchive`, compared by `testDataSources` with the URLs SOURCES.json records | The convention's folder rules (unpack, drop the archive, keep upstream names, never overwrite) would otherwise exist twice. The ISDC MD5 list is kept as `checksum.<kind>.md5`, the name the pool's existing day folders already carry, so a day fetched by timeSeriesPreparation's scripts counts as present |
| 2026-11-28 | The reference day of every owned series is 2020-01-01 for GRACE-FO (L1B all three archives, L1A both) and 2008-01-01 for GRACE (the bundled classic fixtures' day) | The convention asks for "the reference days the catalogue names" for an open-ended series. The test day is the day the pool's downstream comparisons already use; sizes were read from the ISDC server (Content-Length, 2026-11-28) and are what the setup prints |
| 2026-11-28 | A bundled fixture name (MAS1B, THR1B, ACH1B, CLK1B, TIM1B) is never looked up in the Level-1B day folder; only SOURCES.json files are | The full published day sits in the day folder under the same name, and testMAS1B / testTHR1B hard-code the excerpts' lengths: the ACH1B finding of run 35707090459 again, prevented by construction rather than documented |
| 2026-11-28 | Tests never download and never write `pathdef.m`: every fetch gets an injected downloader, every setup call in `testSetupData` passes `Save = false` and a temporary `DATAPOOL`. Two points record and restore the user's `astrobayer/dataPool` preference | The owner's standing rule. The preference cannot be injected without a test hook in library code, so the two points that need it absent or written restore it in a teardown registered before the change |
| 2026-11-29 | The owner: "Kinematic orbits belong here." gracefoReading owns `ITSG/operational/<sat>/kinematicOrbit/<yyyy>/` and fetches it (`fetchKinematicOrbit`, composer `internal/itsgKinematicFile`); every other ITSG product stays NonGravForces'. Convention section 3 is amended in `docs/DATA_POOL.md` and its digest in `testDataPoolConvention` | The readers of ITSG products are here (`readItsgProduct`, `findItsgFiles`), and the test data already used that folder. The approved file `toolboxInstaller/DATA_POOL_CONVENTION.md` and the other repositories' copies are not this repository's: the parent session carries the amendment there, and until then their section 1-5 digests differ from this one |
| 2026-11-29 | AEI LRI1B v52 is fetched by month from the CKAN listing; the download unit is the quarter's zip, checked by size against the listing (the publisher states no checksum) and by SHA-256 where recorded; only the months asked for are unpacked; the default extent is 2020-01 | R3: the URL is read, not guessed. The 2020 Q1 SHA-256 was measured here on the owner's pool copy and equals timeSeriesPreparation's manifest. The old `GRACEFO/L1B/AEI_v52/LRI1B/` copy stays where it is (its manifest names those paths), so the setup's first default run downloads 312 MB again into the owner's folder |
| 2026-11-29 | A kept `.gz` must decode before it enters the pool (`fetchArchive:corruptGzip`); one composition of the default extent, `internal/bulkItems`, read by the setup and by `testSetupData`/`testDataPoolConvention`; one parser of days and months, `internal/parseDays` | R4: a product without a published digest gets the one check that is possible. R1: the setup's plan and the tests' expectation were two loops over the catalogue |
| 2026-11-29 | **2.0.0: gracefoReading downloads nothing** (plan PLAN_USER_DATA_LEAN_CI, approved by the owner; this repository's row and the go-ahead of the inventory). The fetches, their internals and the setup's download options are deleted, not deprecated; passing a removed option raises `setup:optionRemoved` | MAJOR because the API shrinks (plan D1). An error rather than a silent ignore: a caller who asked for a download must learn it will not happen (R4) |
| 2026-11-29 | The setup report and `docs/DATA_POOL.md` section 6 come from one catalogue, `internal/poolCatalogue` (folder, source, files, what to do, licence, owner, realdata files); the realdata lookup, `reportPool` and `MovePool` read the same `testFiles`/`testFolder` | R1: SOURCES.json and the catalogue were two lists of the same days; with the downloads gone, one list is enough |
| 2026-11-29 | The fast tier never reads the pool: `testRealData.requireFile` reads `tests/realdata` only and ASSERTS (a committed file must be there); the full-day golden numbers moved unchanged to `testRealDataFull` (tag `realdata`), which reads the pool only and skips | Plan D5/D6: no oracle is dropped and no tolerance changes; the pool-first lookup that caused the ACH1B shadowing of run 35707090459 is gone from the fast tier |
| 2026-11-29 | New excerpts are cut by a committed script (`tests/data/make_excerpts.m`) and recorded with the original's SHA-256 (`tests/realdata/README.md`, checked by `testExcerpts`). GRACE-FO L1B excerpts are committed because each file names the NASA data policy (CC0 by NASA's data-use guidance); AEI is CC BY 3.0 | Plan D4; the plan had called the L1B licence unclear, the owner approved committing on the evidence shown in the inventory (2026-11-29) |
| 2026-11-30 | 2.1.1, PATCH: ci-actions pinned to `v1.6.0` (also `matlab-release`, which `release.yml` pinned at `v1.3.0`); `docs/DATA_POOL.md` sections 1 to 5 copied from the convention as revised 2026-11-30, with the digest in `testDataPoolConvention` updated to match; the out-of-date fallback line in the `dataPool` help corrected. `MovePool` stays | The cleanup brief (toolboxInstaller `docs/rollout/CLEANUP_PROMPTS.md`, approved by the owner). The code had nothing left to remove: 2.1.0 had already dropped every old name and layout. `MovePool` moves the user's files when asked and reads nothing, and the convention keeps it |
| 2026-11-29 | 2.1.0 drops `READING_DATA_POOL` and the old pool layouts (owner: "drop them"), MINOR | Plan section 4, item 7: no public function or setup option is removed. The warning `dataPool:legacyVariable` goes with the variable; a caller relying on the variable gets `dataPool:notSet`, which says how to set `DATAPOOL` |
| 2026-11-29 | The five ITSG excerpts (committed since 1.1) stay, under the server README's grant of use with acknowledgment (O-18 closed) | The owner's decision. They are the real-bytes evidence `testItsgProducts` rests on; a generated GROOPS file would test the reader against this repository's own idea of the format |
| 2026-12-01 | 2.2.0, MINOR: the pool keeps every file as downloaded (convention sections 2-5 revised 2026-12-01, owner: "No unpacking or sorting shall be required"; "new layout only"). `gracefoReading.poolFiles` is the public "files of day D" other toolboxes call; `internal/extractArchive` is the one opener; cache `<pool>/cache/gracefoReading/<archive path>/`, marker = bytes + datenum, tempdir fallback; `verifyDataPool` reads the checksum list inside each archive; unpacked day folders are not read | R1: one opener for three callers. The real archives could not be inspected from the container (servers unreachable), so members are found by name, recursively, and the checksum list by any digest-like name. Error IDs `poolFiles:Missing` and `poolFiles:unreadableArchive` are consumed by timeSeriesPreparation (PR #89) and must stay stable |
| 2026-12-01 | `verifyDataPool` REPORTS an archive it cannot open (UNREADABLE row + warning `unreadableArchive`, `ok` false) instead of raising; `poolFiles` and `findL1bFiles` raise | A verifier's job is to list every bad file in one pass; one corrupt archive must not hide the rest. The report is loud (row, warning, verdict), so nothing degrades silently |
| 2026-12-01 | AEI LRI1B is release v54 (`GRACEFO/LRI1B/AEI_v54/<yyyy>/<yyyy>-month<mm>_RL54_Level1B.tgz`); v52 is removed (owner) | The owner's decision. The v54 landing page and licence were not available here: the catalogue says "to be confirmed by the owner". 2026-12-03: the v52 CKAN record (CC-BY-3.0) names https://aei.mpg.de/grace-fo-ranging-datasets as the home of newer releases; that page refuses automated fetches, so v54's licence and file pattern are still the owner's. 2026-12-03 (2.5.1): the owner named AEI's share https://wolke7.aei.mpg.de/s/fDbWiMDKzEH56JK. Read there: the file pattern is as given; no licence is stated (header `license: N/A`, release notes 2024-09-01 silent); v54 exists in sub-releases 2023-04-04, 2024-06-01, 2024-09-01_05Hz (marked RECOMMENDED), 2024-09-01_02Hz and 2025-08-01 (newest, adds 2023, year folders `y<yyyy>`, no release notes) under the same file names. The catalogue names 2024-09-01_05Hz. **Closed 2026-12-03 by the owner (2.5.2): "we stick to the recommended version" (2024-09-01_05Hz); "License is MIT."** The committed v52 excerpt stays as a frozen reader fixture (`make_excerpts` no longer recuts it) - open for the owner |
| 2026-12-02 | **2.3.0: gracefoReading downloads the GRACE-FO Level-1 archives again, on request** (`downloadL1a`, `downloadL1b`); this reverses 2.0.0's "downloads nothing" for these two products only. No setup downloads (convention section 4). One engine `internal/isdcDownload`; the network only in `internal/isdcTransport`, which the gates exempt by path and the tests replace through `Transport` | The owner: ISDC's FTP is not reachable; asked for "download all" and "update, i.e. only new or changed files". R1: the URL and the pool folder come from the catalogue entry, not a second table. R3: which archives exist is read from the index, not composed (sets change: ACX2). R4: nothing replaces a pool file before its length and gzip signature are checked |
| 2026-12-02 | "Changed" is decided from the index alone (size within the printed rounding, time minus 60 s); no HEAD per present file, no sidecar manifest | ~9600 Level-1B archives: one HEAD each would cost minutes per update, a manifest would be a file in the product folder (section 2) or in the cache (safe to delete, so not authoritative). The rounding tolerance (0.06 / 0.6 of the printed unit) was checked against five exact Content-Lengths; the Berlin time zone of the index against their Last-Modified, winter and summer |
| 2026-12-02 | **2.3.1, PATCH: an archive is extracted safely by concurrent callers (lgdToolbox F423).** Each caller extracts into a private sibling folder `<cache folder>.part-<unique>`, writes the marker there, and installs it by one rename; a caller that finds the folder installed with a matching marker discards its copy, a stale or half-written folder is moved aside first and removed; the write probe has a unique name. Nothing is ever extracted into a folder another process may be reading. | lgdToolbox's realdata tier (16 parallel workers, one fresh pool) failed 16 of 26 on `OverwriteOpenFile`, `unableToCreate`, `openEntryError` and `DELETE:FileNotFound` on `.write-probe`: every caller that found no marker extracted INTO the same folder, deleting what another was writing. Reproduced here before the fix: 8 process workers on the 2020-01-01 LRI archive, a fresh cache, 3 of 3 repeats with `OverwriteOpenFile` on every worker. Prediction: fast **217 / 0 / 0** (214 + 3 in `testPoolFiles`: a half-written folder is replaced, nothing is left beside the cache, 8 concurrent workers see no warning) |
| 2026-12-04 | **3.0.0, MAJOR: `poolFiles:Missing` is `poolFiles:missingArchive`** (owner: "Umbenennen, 4 Repos"). The four consumers (timeSeriesPreparation, NonGravForces, lgdToolbox, orbitintegration) were changed first to accept both IDs, so their merge order does not matter; this release merges after them. Also: `Contents.m` is the one version authority (O-3); the data-pool convention names ACX2 and the gracefoReading downloaders in all ten repositories (O-20) | An error identifier is documented behaviour, so its rename is MAJOR. The name follows the reason style of every other identifier (`unreadableArchive`, `noWritableFolder`); `Missing` was the one capitalised reason |
| 2026-12-05 | **3.1.0: `downloadItsg`** (owner: "add a download option for the itsg orbit data similar to downloadL1b"). Shares the engine with downloadL1a/b (`internal/isdcDownload`, now source-based; names kept). `parseIsdcListing` reads Apache's `<table>` layout (TU Graz) besides `<pre>` (ISDC); Europe/Vienna = Europe/Berlin rules, checked on seven HTTP headers. Products: kinematicOrbit (default, ours), covariance (folder `covariance`, files `kinematicOrbitCovariance`), and NonGravForces' reducedDynamicOrbit, attitude, nonConservativeForces into the same folders NonGravForces reads. neutralDensity (monthly, other layout) not offered. Owner, 2026-12-05 ("All approved"): section 4 of the shared convention names `downloadItsg` in all ten repositories (O-76), and the catalogue gains `ITSG-covariance`. |
| 2026-12-10 | **3.1.1: every deep test names its fast representative** (ci-admin CI_GUIDE D-27, owner "go" 2026-12-10). The fast tier is unchanged (275, every test but `realdata`/`speed`; A8 job 3 min 09 s-3 min 27 s on #65/#66, 121.7 s of test time). The nine `testRealDataFull` points (kind D3, whole days from the pool) each carry `% Representative:`: the same-named `testRealData` point on the committed excerpt for the eight Level-1B products, `testItsgProducts/testExactEpochsOfKinematicAndGriddedProducts` for the kinematic jitter. `docsrc/sourceIntegrity.py` check 5 refuses a deep test without one, one that names a missing or deep test, and a test in two tiers; it runs a self-test on a constructed tree first | D-27: a correctness test leaves the PR job only when a fast test keeps its code path at the same tolerance. Read from the tests: the excerpts carry the full days' hard cases (AHK1B's 32-character `prod_flag` and colliding names, LHK1B's two space-bearing names, records 427 and 429); the jitter is a property of the day, not of the code, whose exact-nanosecond path the representative asserts (213 ns before midnight). Fault-injected on the tree: a missing and a deep representative each give exactly one finding |
| 2026-12-03 | **2.6.0, MINOR: readability review applied (owner: "Fix all of them").** Misleading option names renamed with the old names kept as deprecated aliases (`findGaps` `NominalInterval`, `readEventList` `ListType`, `writeGroopsInstrument` `NumberFormat`, `verifyDataPool` `Verbose`/`OpenArchives`); both given raises `conflictingOptions`. Help examples run with the bundled data; long functions split with every expression unchanged | Aliases instead of removals so no caller breaks in a MINOR release. `poolFiles:Missing` keeps its name: the external `timeSeriesPreparation` asserts it. Help is the source of the html pages; `functionSpecs.json` now mirrors it in full |
| 2026-12-03 | **2.5.0, MINOR: the readers 2.4.0 left are at LRI precision and multi-file joins refuse mixed inputs.** `readEventList` splits TN-01 epochs from their digits; `readGroopsInstrument` rounds 18 fraction digits exactly and refuses rows of the wrong width; `readL1bMulti`/`readItsgProductMulti` refuse another product or satellite; a three-part `TimeVariable` and an unreadable ISDC listing raise identified errors; TN-01a impossible dates are reported. Classic layouts checked against JPL D-22027 v1.3 chapter 6 (all seven agree), AHK1B `qualflg` meanings from Appendix B | A review of the readers 2.4.0 did not touch (owner: "Fix all of them now"): `readEventList` was 45 ns off, GROOPS truncated instead of rounding, two joins concatenated other satellites silently. MINOR: outputs change and three error identifiers are new |
| 2026-12-03 | **2.4.0, MINOR: time tags at LRI precision (owner: "a precision level of the LRI").** Every time output is within 7.3e-12 s of the file's tag (`"gpsns"` exact); `'TimeRange'` is decided on the int64 tag; unreadable time tokens, empty/NaN/long-format `findGaps` input and malformed ranges raise identified errors instead of returning NaN, tag 0 or `Inf` | The requirement: tag error x range rate (~1 m/s) far below the LRI's nanometre, so a tag well below 1 ns. 2.3.1 summed the tag in a double near 6.3e8 s (60 ns). The time tests then in place used tags near 0, where that error vanishes: **time tests must use mission-era tags against the int64 oracle** (`testTimeAccuracy`). MINOR, not PATCH: outputs change and five error identifiers are new |
| 2026-09-14 | The `'TimeFormat'` mapping moved to `internal/formatEpoch`, called by both readers | the datetime epoch formula was about to exist in two files. That is the 2026-09-06 failure mode exactly, and a divergence would shift every epoch of one reader with nothing visible to say so |

---

## G. What a next session would be wrong for not reading

1. **The version was renumbered downwards.** 2.3.0 → 1.0.0 on 2026-09-06.
   Anything in this repository's history that says "v2.x" describes the
   same code under the old scheme. `HANDOVER.md` itself said v2.0.0 until
   Revision 3.0 and listed CI-covered work as open — do not trust a
   status line without a measured number beside it.
2. **A version bump is one command.** `python3 tools/bumpVersion.py
   X.Y.Z` sets `Contents.m`, the one authority, and rewrites the ~75
   provenance footers (O-3, closed in 3.0.0). Keep it in its own commit
   or the real diff becomes unreadable.
3. **Regenerate the docs in the same change as any help edit.** CI runs
   `git diff --exit-code -- html/`, and `testDocConsistency` requires
   every raised identifier to be on its function's page. A new `error` or
   `warning` id with a stale page is a red run.
4. **The classic-GRACE path is unvalidated (O-1).** It warns on every
   use. Do not let a green suite be read as evidence about it: no real
   classic file exists in this repository.
5. **Issue #11 is implemented, and the digit-based epoch path is why
   it works.** The ITSG time tags carry 18 decimals and do not lie on
   the double lattice at all; the kinematic products sit 213 ns off the
   integer second and vary by up to 291 ns over a day, which is 0.46 of
   a double's ulp at MJD 58849. Reading them through `sscanf('%f')`
   would erase exactly the receiver-clock correction the product README
   says is there. Do not "simplify" `localExactMjd` back to a double.
6. **Section A's test counts were stale for a whole release, and only
   a prediction caught it.** See the note under the per-class table: the
   v1.0.2 MAG1B work added three `testReadL1b` tests that were never
   recorded, so the status line said 65 when the suite ran 68. Nothing
   failed because of it — a stale count is invisible until someone
   predicts against it, which is the reason the prediction step exists.
7. **Two test suites need things the sandbox does not have.**
   `testRealData` needs `READING_DATA_POOL`; the full suite needs MATLAB.
   A session with neither can still run all three static gates, and
   should say so rather than reporting "green".
8. **The pool root is resolved by `gracefoReading.dataPool`: `DataPool`, `DATAPOOL`, the preference `astrobayer/dataPool`; nothing else (2.1.0).** `READING_DATA_POOL` and the old layouts (`RawData\tests\realdata`, the pool root) were read through 2.0.0 and dropped in 2.1.0, when their condition was met: the owner moved the last old-layout file, the ITSG kinematic orbit, into `ITSG/operational/GRACEFO-1/kinematicOrbit/2020/` (with `MovePool`, bytes unchanged), `reportPool` showed 9 of 9 in product folders and the realdata tier ran 9 / 0 / 0. A file left in `RawData\tests\realdata` now reports ABSENT and its point skips; `setupGraceFOReading('MovePool', true)` moves it. The owner's `RawData\tests\realdata` still holds 8 Level-1B copies of files that are also in the day folder; they are not deleted (the owner's files).
9. **All seven G-items are done.** G-02 and G-05 were blocked on
   bytes no session could reach (O-14) and were unblocked the same day
   by the owner supplying sixteen files directly. The lesson to carry
   forward is the shape of that obligation, not its subject: it named
   a precise discharge condition, and that condition is what was met.
10. **The classic layouts are measured, and one of them was wrong.**
   ACC1B carries NINE observation columns; the table assumed from the
   handbook had six, the three residual columns missing altogether. If
   you find yourself about to trust a layout nobody in this repository
   has read off a file, read O-1's history first — it is closed now,
   but it was open for two months for good reason.
11. **Classic qualflg is a byte.** The binary files store it as a
   single-byte bitmask, not as text. The reader renders it as the same
   8-character bit string the GRACE-FO products use, so
   `decodeQualFlags` works on both unchanged. V-8's open question is
   answered.
12. **gracefoReading gains no preprocessing code from the concept.** Its
   items are G-01 … G-06 (issues #16–#21). The design, the order of work and
   the procedures live in `astrobayer/timeSeriesPreparation` (`docs/CONCEPT.md`,
   `docs/GUIDE.md`). The concept's history before the move is in this
   repository's `main` history (merged with #15), ending at `4c08cb7`; the
   files are no longer in the tree.
13. **`tests/data/SOURCES.json` is the test-data list (schema 2, each source with its
   product `folder`), and `setupGraceFOReading` downloads from it.** Adding a real-data point that reads a new pool file means
   adding its source there in the same change; `testDataSources` fails
   otherwise. It reads literal `resolveFixture('...')` / `requireFile('...')`
   arguments only - a computed file name would escape it.
14. **`setupGraceFOReading` downloads by default (1.6.0).** Anything that calls it in CI or
   in a test passes `TestData = false, Fetch = "none"` (and `Save = false`), or injects
   `Downloader`. A new real-data source goes into SOURCES.json with its product folder;
   a new owned product goes into `internal/poolCatalogue` and docs/DATA_POOL.md section 6
   together (`testDataPoolConvention` compares them).
15. **2.0.0: nothing downloads, and the tiers are separate.** The fast tier (`runCI()`, every pull request) reads only `tests/realdata`; `testRealDataFull` (`runCI('Tier', "realdata")`, `ci.yml` dispatch `tier=realdata`) reads only the pool. A new full-day fixture goes into the catalogue's `testFiles` (and so into `reportPool`, `MovePool` and section 6.3); a new excerpt goes into `make_excerpts.m` and the README table together (`testExcerpts` compares them). Items 13 and 14 above describe 1.x. `docsrc/sourceIntegrity.py` check 4 and `testNoNetworkCallInShippedCode` refuse any network call in a `.m` file.
16. **2.2.0: the pool is read as downloaded.** No file in the pool is unpacked, renamed or sorted; the Level-1 products are `.tgz`/`.tar.gz` in year folders and are opened by `internal/extractArchive` into `<pool>/cache/gracefoReading/`. Other toolboxes ask `gracefoReading.poolFiles(product, day, Pattern=...)` for a day's files; keep its signature and the IDs `poolFiles:missingArchive` (named `poolFiles:Missing` up to 2.6.0) / `poolFiles:unreadableArchive` stable: timeSeriesPreparation, NonGravForces, lgdToolbox and orbitintegration test or catch them (`gh api -X GET search/code -f q='"poolFiles:" org:astrobayer'` lists them before any change). The archives' internal layout and the name of their checksum list were never inspected here: the first realdata run on the owner's pool (`runCI('Tier', "realdata")`, `reportPool`) is the measurement that confirms both.
17. **2.3.0: `downloadL1a`/`downloadL1b` exist, and only `internal/isdcTransport.m` touches the network.** Any new network call goes there (or the gates fail); tests pass `Transport` with a simulated server (`testDownloadL1` shows how) and never connect. Measured on the real archives 2026-12-02: each holds a `.rpt` beside every `.txt` product, so a `Pattern` like `"LRI1B_*"` returns both; use `"LRI1B_*_04.txt"`. The checksum list inside is named `checksum`. The 2025 Level-1B LRI archives are 3.6 KB with an LRI1B of `num_records: 0` (upstream, not a download fault). The ACX2 archive of 2025-03-01 holds AC01B, AC11B, ACH1B, LHK1B, LLK1B, LSM1B; `readL1b` of AC01B returned 86400 records with an empty `aux.product` (not investigated).
