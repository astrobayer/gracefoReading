function report = reportPool()
%REPORTPOOL  Name every real-data file the suite looks for, and where it was found.
%
%   SYNTAX
%     report = reportPool()
%
%   DESCRIPTION
%     A missing pool and a pool with the wrong layout produce the same
%     skipped points in the suite and are otherwise indistinguishable
%     (G-07). The CI job therefore runs this before the suite, in the
%     same MATLAB session, and it prints for every file the real-data
%     tests look for whether it was FOUND - and which candidate
%     answered: the product folder (docs/DATA_POOL.md, 1.6.0), the old
%     RawData\tests\realdata, or the pool root - or is ABSENT.
%
%     The lookup is testRealData.resolveFixture's, the one authority
%     for the fixture layout, and the pool is testRealData.resolvePool's,
%     so this report and the suite cannot look in different places. The
%     tests folder is added to the path for the lookup and removed
%     again, because setupGraceFOReading deliberately keeps it off. The
%     list of names is the one the workflow step carried until 1.5.0.
%
%     Only the configuration is asserted: a pool that is set but names
%     no folder is refused. With no pool at all the function says so and
%     returns a report with nothing found. It is a report, not an
%     acceptance point.
%
%   INPUT
%     (none)
%
%   OUTPUT
%     report - table, [F x 4]
%                name (string), found (logical), where (string: "product
%                folder", "RawData legacy", "root legacy" or ""), and
%                file (string, the path that answered, or "")
%
%   ACCURACY AND LIMITATIONS
%     - The names are the pool files of testRealData and
%       testItsgProducts as of 1.6.0; a new pool fixture appears here
%       only when it is added to the list below. testDataSources is what
%       keeps tests/data/SOURCES.json complete, not this report.
%     - A file counts as found when it exists; its content is not
%       checked (gracefoReading.verifyDataPool does that).
%
%   ERRORS
%     gracefoReading:ci:dataPoolMissing   the pool candidate that decides
%                                         (DATAPOOL, the preference or
%                                         READING_DATA_POOL) is no folder
%
%   EXAMPLE
%     addpath('ci'); reportPool();
%
%   See also benchmarkParse, runCI, gracefoReading.dataPool
%
%   Toolbox:  gracefoReading v1.7.0
%   Created:  2026-11-28
%   Updated:  2026-11-28
%   Author:   Matthias Weigelt with support of Anthropic Claude

want = ["ACT1B_2020-01-01_C_04.txt"
        "GNV1B_2020-01-01_C_04.txt"
        "SCA1B_2020-01-01_C_04.txt"
        "KBR1B_2020-01-01_Y_04.txt"
        "LRI1B_2020-01-01_Y_04.txt"
        "MAS1B_2020-01-01_C_04.txt"
        "THR1B_2020-01-01_C_04.txt"
        "ACH1B_2020-01-01_D_04.txt"
        "AHK1B_2020-01-01_C_04.txt"
        "LHK1B_2020-01-01_C_04.txt"
        "GRACEFO-1_kinematicOrbit_2020-01-01.txt"];

here = fileparts(mfilename('fullpath'));
testsDir = fullfile(fileparts(here), 'tests');
if ~any(strcmp(strsplit(path, pathsep), testsDir))
    addpath(testsDir);
    restore = onCleanup(@() rmpath(testsDir)); %#ok<NASGU>
end

report = table(want, false(size(want)), strings(size(want)), ...
    strings(size(want)), 'VariableNames', {'name', 'found', 'where', 'file'});
% A pool that is SET but names no folder is a misconfigured runner, not
% an absent pool: refuse, as the workflow step did until 1.5.0, rather
% than let every real-data point skip in silence.
[given, source] = gracefoReading.internal.resolvePool("");
if strlength(given) > 0 && ~isfolder(given)
    error('gracefoReading:ci:dataPoolMissing', ...
        'The data pool from %s is %s, which is not a folder.', source, given);
end
pool = testRealData.resolvePool();
if strlength(pool) == 0
    fprintf('reportPool: no data pool is set (or it is no folder); real-data points will skip.\n');
    return
end
fprintf('pool root : %s\n', pool);
for k = 1:numel(want)
    [f, where] = testRealData.resolveFixture(want(k));
    if strlength(f) == 0
        fprintf('  ABSENT  %s\n', want(k));
        continue
    end
    report.found(k) = true;
    report.where(k) = where;
    report.file(k) = f;
    d = dir(f);
    fprintf('  FOUND   %-42s %10d B  [%s]\n', want(k), d.bytes, where);
end
fprintf('%d of %d found; %d in product folders, %d via an old layout (read for 1.6.0 and 1.7.0 only)\n', ...
    sum(report.found), numel(want), sum(report.where == "product folder"), ...
    sum(report.found & report.where ~= "product folder"));
end
