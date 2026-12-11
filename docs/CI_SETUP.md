# Continuous integration — setup guide

Toolbox: gracefoReading v2.1.1
Developed by Matthias Weigelt with the help of Anthropic Claude Opus 5, 2026-08-14;
the data-pool sections updated 2026-11-28, the tiers 2026-11-29 (Claude Opus 5.5);
one test entry point and the tiers fast/deep 2026-12-11 (Claude Fable 5.2).

This document explains how to run the toolbox test suites automatically:
locally, on GitHub-hosted runners, and on a self-hosted runner at the
institute. Everything routes through one entry point,
`runTest_gracefoReading.m` in the repository root (`ci/runCI.m` through
3.1.1), so the command is identical in all three places.

---

## 1. What CI runs

The tiers (plan of 2026-11-29, D5/D6/D8; `docs/DATA_POOL.md` section 5): a pull
request runs the static gates and the **fast** tier, which reads only files
committed to the repository and must finish in 5 min or less on A8 (the job's
`timeout-minutes: 8` is the hard stop). The **realdata** tier and the **speed**
benchmark run only when started by hand: Actions → ci → "Run workflow", input
`tier` = `fast`, `realdata` or `speed`. There is no schedule.

| Job | When | What it does | Where |
|---|---|---|---|
| `local` (local / MATLAB local) | pull request, or `tier=fast` | first the documentation gates (input `script`, Git Bash): `docsrc/sourceIntegrity.py` (including the D1 check: no `websave`, `webread`, `urlread`, ... in any `.m` file), `docsrc/auditHelp.py` (help-text standard) and regeneration of `html/` with a `git diff --exit-code` check, reportlab in a virtual environment in the job's temporary folder; then `runTest_gracefoReading('fast', 'Coverage', true, 'Exit', true)` → every suite in `tests/` except the tags `realdata` and `speed`; JUnit + Cobertura reports in `artifacts/` | self-hosted Windows runner (A8); no GitHub-hosted job since 2026-12-09 (ci-actions v2.0.0) |
| `deep` (`realdata` through 3.1.1) | `tier=deep` | `reportPool(); runTest_gracefoReading('deep', 'Exit', true)` → the fast tests plus `testRealDataFull`, the full published days in the runner's pool | self-hosted Windows runner |
| `benchmark` | `tier=speed` | `benchmarkParse`: `readL1b` on one real ACT1B day, printing the per-day and per-year figures that O-7 is decided from; asserts nothing | A8 (label `speed`) |

| Step | What it does | Can it fail the run? |
|---|---|---|
| `reportPool()` (deep job, before `runTest_gracefoReading`) | names every file the deep tier looks for (the catalogue's `testFiles`) as FOUND or ABSENT, and for a found one which layout answered: the **product folder** of `docs/DATA_POOL.md` section 6.3, the only place looked in since 2.1.0. It uses `testRealDataFull.resolveFixture`, the tier's own lookup | yes: it refuses (`gracefoReading:ci:dataPoolMissing`) a pool that is set but names no folder |

**The pool on the runner** is read by the deep tier and the benchmark only. The
tests are the one place that reads the environment variable `DATAPOOL`
(`docs/DATA_POOL.md` sections 1 and 5): they build absolute paths from it and pass
those to the functions, which look nothing up. The preference `astrobayer/dataPool` is
not read since 4.0.0, `READING_DATA_POOL` not since 2.1.0. Set `DATAPOOL` as a system
variable for the runner service (`setx /M DATAPOOL E:\DATAPOOL`, then restart the
service); a runner with no pool runs the deep tier with the 9 real-data points
filtered. Locally, `runTest_gracefoReading("deep", 'DataPool', "E:\DATAPOOL")` names
the folder instead. The pool is filled by hand or with the download functions, as
`setup_gracefoReading` prints; **nothing in CI and no setup downloads**.

*Correction, 2026-09-22:* the job table above said Linux + Windows with
an extra R2020b run. That has not been true since the suites moved to
the self-hosted Windows runner; `ci.yml` is the authority and it
defines exactly the two jobs listed. The reasoning that put two
platforms there still holds — the two defects that survived release
testing in this toolbox were platform-specific, an in-memory Java gzip
read that silently returned zeros and CRLF line endings from
`fopen(...,'wt')` on Windows — and R2020b remains the documented
minimum release because the toolbox uses `arguments` blocks. Neither is
covered by a CI job today.

---

## 2. Local use — same command as CI

```matlab
cd <toolboxRoot>
results = runTest_gracefoReading("fast", 'Coverage', true);   % reports in <toolboxRoot>/artifacts/
disp(table(results));
```

Without options, `runTest_gracefoReading` runs the fast tier and writes no report
files; `'Coverage', true` adds instrumentation and the reports,
`'OutputDir', "C:\temp\ci"` (an absolute path) redirects them, and
`runTest_gracefoReading("deep", 'DataPool', "E:\DATAPOOL")` adds the tests on the full
days in that folder.

Batch mode, exactly as CI invokes it:

```bash
matlab -batch "runTest_gracefoReading('fast', 'Coverage', true, 'Exit', true)"
echo $?      # 0 = all passed, 1 = failures
```

`'Exit'` exists because MATLAB in `-batch` mode returns status 0 even
when tests fail; without it a red build looks green. Do not use `'Exit'`
in an interactive session — it closes MATLAB.

Via the build tool: `buildtool test` (same runner), `buildtool release`
(audit + test + docs + check + zip).

---

## 3. GitHub-hosted runners

The workflow `.github/workflows/ci.yml` is ready to use. Requirements:

1. **Public repository** — `matlab-actions/setup-matlab@v2` installs
   MATLAB on GitHub-hosted runners and runs it without a licence for
   *public* repositories. This is the zero-configuration path.
2. **Private repository** — GitHub-hosted runners then need a licence.
   Two options:
   - a *batch licensing token*: obtain it from MathWorks
     (Licence Centre → batch licensing), store it as repository secret
     `MLM_LICENSE_TOKEN`, and add to the `setup-matlab` step:
     ```yaml
     - uses: matlab-actions/setup-matlab@v2
       with:
         release: R2024b
         products: MATLAB
       env:
         MLM_LICENSE_TOKEN: ${{ secrets.MLM_LICENSE_TOKEN }}
     ```
   - or use a self-hosted runner (section 4), which is usually the
     better fit for an institute with a network licence server.

Enabling: push the repository to GitHub — the workflow runs on every
pull request, and on demand via the Actions
tab ("Run workflow", from `workflow_dispatch`).

Artifacts: each matrix job uploads `artifacts/` (JUnit XML and Cobertura
coverage). Download them from the run summary page. To display results
inline, add a reporter action such as `dorny/test-reporter` reading
`artifacts/testresults.xml`.

---

## 4. Self-hosted runner (institute machine with campus licence)

This is the recommended setup when MATLAB is licensed through a network
licence server (`MLM` / FlexNet), as at most universities.

### 4.1 Prepare the machine

- MATLAB R2020b or newer installed, licence working for the *runner
  user account* (test: `matlab -batch "disp(version)"`).
- Python 3.9+ with `reportlab` if the machine should also run the
  documentation job.
- Git installed.

### 4.2 Install the runner

On the machine (Linux example; Windows uses the same steps with the
`.zip` package and `run.cmd`):

```bash
mkdir -p ~/actions-runner && cd ~/actions-runner
curl -o actions-runner-linux-x64.tar.gz -L \
  https://github.com/actions/runner/releases/latest/download/actions-runner-linux-x64.tar.gz
tar xzf actions-runner-linux-x64.tar.gz
./config.sh --url https://github.com/<org>/<repo> --token <REGISTRATION_TOKEN> \
            --labels self-hosted,linux,matlab
sudo ./svc.sh install && sudo ./svc.sh start     # run as a service
```

The registration token comes from the repository:
*Settings → Actions → Runners → New self-hosted runner*.

### 4.3 Point the workflow at it

```yaml
  matlab-tests:
    runs-on: [self-hosted, matlab]
    steps:
      - uses: actions/checkout@v4
      # no setup-matlab step: MATLAB is already installed
      - name: Run test suites
        run: matlab -batch "runTest_gracefoReading('fast', 'Coverage', true, 'Exit', true)"
```

If MATLAB is not on `PATH` for the service user, give the absolute
executable, e.g.
`/usr/local/MATLAB/R2024b/bin/matlab -batch "..."` or
`"C:\Program Files\MATLAB\R2024b\bin\matlab.exe" -batch "..."`.

### 4.4 Licence environment

Set the licence server for the runner service, not only for interactive
shells:

```bash
# Linux, in ~/actions-runner/.env
MLM_LICENSE_FILE=27000@licence.your-university.de
```

```powershell
# Windows, system environment variable
setx /M MLM_LICENSE_FILE 27000@licence.your-university.de
```

Restart the runner service afterwards. A licence checkout failure shows
as `License checkout failed` in the job log, not as a test failure.

### 4.5 Housekeeping

- The runner keeps the working directory between jobs. `runTest_gracefoReading` restores
  the MATLAB path on cleanup, and every test suite removes its temporary
  fixtures, so no state leaks between runs.
- `artifacts/` is overwritten each run; add it to `.gitignore`.
- Concurrency: one MATLAB licence seat is used per running job. Limit
  parallel jobs with `concurrency: {group: matlab-ci, cancel-in-progress: true}`
  if seats are scarce.

---

## 5. Other CI systems

`runTest_gracefoReading` is plain MATLAB, so any system can drive it:

**GitLab CI** (`.gitlab-ci.yml`):

```yaml
matlab-tests:
  tags: [matlab]
  script:
    - matlab -batch "runTest_gracefoReading('fast', 'Coverage', true, 'Exit', true)"
  artifacts:
    when: always
    reports:
      junit: artifacts/testresults.xml
    paths: [artifacts/]
```

**Jenkins** (declarative pipeline):

```groovy
stage('MATLAB tests') {
  steps { sh 'matlab -batch "runTest_gracefoReading(\'fast\', \'Exit\', true)"' }
  post  { always { junit 'artifacts/testresults.xml' } }
}
```

**Plain cron / institute scheduler**: the same `matlab -batch` line; mail
the exit status and attach `artifacts/testresults.xml`.

---

## 6. Troubleshooting

| Symptom | Cause and fix |
|---|---|
| Job green although tests failed | `'Exit'` not passed to `runTest_gracefoReading`; MATLAB `-batch` always exits 0 otherwise. |
| Real-data points skip on the runner | No pool resolved: `reportPool` says `no data pool is set`. Set `DATAPOOL` for the runner service (section 1) and restart it; `READING_DATA_POOL` is not read since 2.1.0. A file in the old `RawData\tests\realdata` or in an unpacked day folder is ABSENT: the Level-1B days are read from their archives as downloaded (`GRACEFO\L1B\RL04\2020\gracefo_1B_2020-01-01_RL04.ascii.<set>.tgz`, 2.2.0); the ITSG file is moved by hand into `ITSG\operational\GRACEFO-1\kinematicOrbit\2020` (`MovePool` is gone since 4.0.0). The fast tier never needs a pool. |
| `gracefoReading:ci:dataPoolMissing` | `DATAPOOL` names a folder that does not exist on the runner; fix the variable, do not unset it. |
| `License checkout failed` | `MLM_LICENSE_FILE` not visible to the runner service; set it in `.env` (Linux) or as a system variable (Windows) and restart the service. |
| `Undefined function 'runTest_gracefoReading'` | The job did not start in the repository root (the function lies there; no `addpath` is needed from the root). |
| Coverage step warns and is skipped | Release older than R2017b, or the package folder was moved; tests still run. |
| `documentation` job fails on `git diff` | `html/` was edited by hand or `generate_docs.py` was not rerun after editing `docsrc/functionSpecs.json`. Regenerate and commit. |
| Windows job fails on line endings | Repository checked out with `core.autocrlf=true` rewriting fixtures; set `.gitattributes` `* text=auto eol=lf` or disable autocrlf on the runner. |
| Tests pass locally, fail on the runner | Almost always a path or working-directory difference; `runTest_gracefoReading` prints the toolbox root it used at the start of the log. |

---

## 7. Before the first run

- [ ] Repository created and pushed (the workflow file is inert until then).
- [ ] Decided: GitHub-hosted (public repo) or self-hosted (licence server).
- [ ] `matlab -batch "runTest_gracefoReading('fast', 'Coverage', true, 'Exit', true)"` succeeds on the target machine, manually.
- [ ] `python3 docsrc/auditHelp.py` succeeds locally.
- [ ] `artifacts/` added to `.gitignore`.
