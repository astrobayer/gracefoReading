# CLAUDE.md — gracefoReading

**`HANDOVER.md` is the single point of truth** (status, decisions, obligations); this file
points, it does not restate. `README.md` is the user's description, `CHANGELOG.md` what
changed per version, `docs/DATA_POOL.md` the data convention and this toolbox's products.

## Commands

```matlab
setup_gracefoReading('Save', false)                      % THE setup (CI and tests: Save false)
runTest_gracefoReading()                                 % THE test entry point: fast tier
runTest_gracefoReading("deep", 'DataPool', "E:\DATAPOOL")   % plus the full published days
```

```bash
python3 tools/sourceIntegrity.py     # the static gate
python3 tools/auditHelp.py           # help blocks meet the standard
python3 tools/generate_docs.py       # html/ and docs/gracefoReading_Guide.pdf from the help
python3 tools/bumpVersion.py X.Y.Z   # Contents.m (the one version authority) and the footers
```

## Layout

The common layout of every astrobayer toolbox (ci-admin `docs/REPO_LAYOUT.md`):

```
+gracefoReading/          the code: public API, +internal/ helpers
                          private/optionsEngine.m: the common options engine, carried
                          word for word by every astrobayer toolbox (never edited here)
setup_gracefoReading.m    runTest_gracefoReading.m    buildfile.m
README.md  CHANGELOG.md  HANDOVER.md  CLAUDE.md  LICENSE  THIRD_PARTY_NOTICES.md  info.xml
docs/        gracefoReading_Guide.pdf, DATA_POOL.md, CI_SETUP.md; src/functionSpecs.json
html/        generated HTML reference (never edited by hand)
tests/       suites; data/ (realdata/, isdc/, itsg/, make_excerpts.m), oracles/ (Python)
examples/    demoGracefoReading.m
tools/       generators, help audit, source gate, version bump, CI helpers
```

## Rules

- Every function takes absolute paths; a reader also takes a bare file name on the MATLAB
  path (`gracefoReading:path:notAbsolute` otherwise). Nothing looks a data folder up.
- The help block is the documentation source: edit it, then `tools/generate_docs.py`.
- Predict the test count before a run; never widen a tolerance to pass.
- Public repository: no measurement data beyond the excerpts listed in
  `tests/data/realdata/README.md`, no credentials. Matthias alone merges.
