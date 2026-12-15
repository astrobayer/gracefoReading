function report = reportPool()
%REPORTPOOL  Name every real-data file the suite looks for, and where it was found.
%
%   SYNTAX
%     report = reportPool()
%
%   DESCRIPTION
%     A missing pool and a pool with the wrong layout produce the same
%     skipped points in the suite and are otherwise indistinguishable
%     (G-07). The realdata CI job therefore runs this before the suite, in
%     the same MATLAB session, and it prints for every file the realdata
%     tier (testRealDataFull) looks for whether it was FOUND - and which candidate
%     found: inside its day's archive as downloaded ("archive", extracted
%     into the pool's cache by gracefoReading.poolFiles) or in its
%     product folder ("product folder"), the places of docs/DATA_POOL.md
%     section 6.3 - or is ABSENT.
%
%     The lookup is testRealDataFull.resolveFixture's, the one authority
%     for the fixture layout, and the pool is testRealDataFull.resolvePool's,
%     so this report and the suite cannot look in different places. The
%     tests folder is added to the path for the lookup and removed
%     again, because setup_gracefoReading deliberately keeps it off. The
%     names are the catalogue's (gracefoReading.internal.poolCatalogue,
%     testFiles), the same list testRealDataFull.resolveFixture uses.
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
%                name (string), found (logical), where (string:
%                "archive", "product folder" or ""), and
%                file (string, the path that answered, in the cache for
%                an archive member, or "")
%
%   ACCURACY AND LIMITATIONS
%     - A realdata test that reads a file the catalogue does not list
%       is not reported here; such a file also has no product folder in
%       testRealDataFull.resolveFixture.
%     - A file counts as found when it exists; its content is not
%       checked (gracefoReading.verifyDataPool does that). The first
%       run extracts the 2020-01-01 archives into the pool's cache.
%
%   ERRORS
%     gracefoReading:ci:dataPoolMissing   the pool candidate that decides
%                                         (the environment variable DATAPOOL) is
%                                         no folder
%
%   EXAMPLE
%     addpath('tools'); reportPool();
%
%   See also benchmarkParse, runTest_gracefoReading, gracefoReading.dataPool
%
%   Toolbox:  gracefoReading v4.2.0
%   Created:  2026-11-28
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude

c = gracefoReading.internal.poolCatalogue();
want = [c.testFiles]';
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
pool = testRealDataFull.resolvePool();
if strlength(pool) == 0
    fprintf('reportPool: no data pool is set (or it is no folder); real-data points will skip.\n');
    return
end
fprintf('pool root : %s\n', pool);
for k = 1:numel(want)
    [f, where] = testRealDataFull.resolveFixture(want(k));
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
fprintf('%d of %d found (in their archives or product folders)\n', ...
    sum(report.found), numel(want));
end
