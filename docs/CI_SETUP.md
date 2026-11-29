# Continuous integration — setup guide

Toolbox: gracefoReading v1.7.0
Developed by Matthias Weigelt with the help of Anthropic Claude Opus 5, 2026-08-14;
the data-pool sections updated 2026-11-28 (Claude Opus 5.5).

This document explains how to run the toolbox test suites automatically:
locally, on GitHub-hosted runners, and on a self-hosted runner at the
institute. Everything routes through one entry point, `ci/runCI.m`, so
the command is identical in all three places.

---

## 1. What CI runs

| Job | What it does | Where |
|---|---|---|
| `matlab-tests` | `runCI('Exit', true)` → all suites in `tests/`, JUnit + Cobertura reports in `artifacts/` | self-hosted Windows runner |
| `documentation` | `docsrc/sourceIntegrity.py`, `docsrc/auditHelp.py` (help-text standard) and regeneration of `html/` with a `git diff --exit-code` check | `ubuntu-latest`, Python 3.11 |

Before the suite, in the same MATLAB session, the job runs
`ci/reportPool.m`, and the weekly or manual `benchmark` job measures the
parse time:

| Step | What it does | Can it fail the run? |
|---|---|---|
| `reportPool()` (before `runCI`) | names every real-data file the suite looks for as FOUND or ABSENT, and for a found one which layout answered: the **product folder** of `docs/DATA_POOL.md` (1.6.0), or one of the old layouts read for 1.6.0 and 1.7.0 only (`RawData\tests\realdata`, the pool root). It uses `testRealData.resolveFixture`, the suite's own lookup | yes: it refuses (`gracefoReading:ci:dataPoolMissing`) a pool that is set but names no folder |
| `benchmarkParse` (benchmark job) | `readL1b` on one real ACT1B day, printing the per-day and per-year figures that O-7 is decided from | no: it asserts nothing |

**The pool on the runner.** The suite resolves the pool as every
astrobayer toolbox does (`gracefoReading.dataPool`, `docs/DATA_POOL.md`
section 1): `DATAPOOL`, then the MATLAB preference `astrobayer/dataPool`
of the runner's user, then — for 1.6.0 and 1.7.0 only — `READING_DATA_POOL`, the
variable the workflow used to pass. Set `DATAPOOL` as a system variable
for the runner service (`setx /M DATAPOOL E:\DATAPOOL`, then restart the
service); a runner with no pool still runs every suite, and the
real-data points skip (9 of them at 1.6.0 and 1.7.0). The pool on the runner is
filled by `setupGraceFOReading` run once by hand as the runner user, or
copied; **CI itself never downloads**: the suite job does not call the
setup (`runCI` adds the root and restores the path), and the benchmark
job calls `setupGraceFOReading('Save', false, 'TestData', false,
'Fetch', "none")`. Every test that exercises a download injects its
downloader (`testFetchL1b`, `testSetupData`).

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
addpath('ci');
results = runCI();          % reports in <toolboxRoot>/artifacts/
disp(table(results));
```

Options: `runCI('Coverage', false)` skips instrumentation (faster),
`runCI('OutputDir', "C:\temp\ci")` redirects the reports.

Batch mode, exactly as CI invokes it:

```bash
matlab -batch "addpath('ci'); runCI('Exit', true)"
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
push and pull request, weekly on Mondays, and on demand via the Actions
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
        run: matlab -batch "addpath('ci'); runCI('Exit', true)"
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

- The runner keeps the working directory between jobs. `runCI` restores
  the MATLAB path on cleanup, and every test suite removes its temporary
  fixtures, so no state leaks between runs.
- `artifacts/` is overwritten each run; add it to `.gitignore`.
- Concurrency: one MATLAB licence seat is used per running job. Limit
  parallel jobs with `concurrency: {group: matlab-ci, cancel-in-progress: true}`
  if seats are scarce.

---

## 5. Other CI systems

`runCI` is plain MATLAB, so any system can drive it:

**GitLab CI** (`.gitlab-ci.yml`):

```yaml
matlab-tests:
  tags: [matlab]
  script:
    - matlab -batch "addpath('ci'); runCI('Exit', true)"
  artifacts:
    when: always
    reports:
      junit: artifacts/testresults.xml
    paths: [artifacts/]
```

**Jenkins** (declarative pipeline):

```groovy
stage('MATLAB tests') {
  steps { sh 'matlab -batch "addpath(\'ci\'); runCI(\'Exit\', true)"' }
  post  { always { junit 'artifacts/testresults.xml' } }
}
```

**Plain cron / institute scheduler**: the same `matlab -batch` line; mail
the exit status and attach `artifacts/testresults.xml`.

---

## 6. Troubleshooting

| Symptom | Cause and fix |
|---|---|
| Job green although tests failed | `'Exit'` not passed to `runCI`; MATLAB `-batch` always exits 0 otherwise. |
| Real-data points skip on the runner | No pool resolved: `reportPool` says `no data pool is set`. Set `DATAPOOL` for the runner service (section 1) and restart it; `READING_DATA_POOL` still works for 1.6.0 and warns. |
| `gracefoReading:ci:dataPoolMissing` | `DATAPOOL` (or the preference) names a folder that does not exist on the runner; fix the variable, do not unset it. |
| `License checkout failed` | `MLM_LICENSE_FILE` not visible to the runner service; set it in `.env` (Linux) or as a system variable (Windows) and restart the service. |
| `Undefined function 'runCI'` | `addpath('ci')` missing, or the job did not start in the repository root. |
| Coverage step warns and is skipped | Release older than R2017b, or the package folder was moved; tests still run. |
| `documentation` job fails on `git diff` | `html/` was edited by hand or `generate_docs.py` was not rerun after editing `docsrc/functionSpecs.json`. Regenerate and commit. |
| Windows job fails on line endings | Repository checked out with `core.autocrlf=true` rewriting fixtures; set `.gitattributes` `* text=auto eol=lf` or disable autocrlf on the runner. |
| Tests pass locally, fail on the runner | Almost always a path or working-directory difference; `runCI` prints the toolbox root it used at the start of the log. |

---

## 7. Before the first run

- [ ] Repository created and pushed (the workflow file is inert until then).
- [ ] Decided: GitHub-hosted (public repo) or self-hosted (licence server).
- [ ] `matlab -batch "addpath('ci'); runCI('Exit', true)"` succeeds on the target machine, manually.
- [ ] `python3 docsrc/auditHelp.py` succeeds locally.
- [ ] `artifacts/` added to `.gitignore`.
