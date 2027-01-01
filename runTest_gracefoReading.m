function results = runTest_gracefoReading(tier, options)
%RUNTEST_GRACEFOREADING  Run the tests of gracefoReading: one entry point, two tiers.
%
%   SYNTAX
%     results = runTest_gracefoReading
%     results = runTest_gracefoReading(tier)
%     results = runTest_gracefoReading(tier, Name, Value)
%     matlab -batch "runTest_gracefoReading('fast', 'Exit', true)"
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for testing the toolbox. Every astrobayer
%     toolbox has exactly one test entry point, runTest_<reponame>.m in
%     the root of its repository, and it is what a developer, buildtool
%     and the CI job call (docs/DATA_POOL.md section 5, revised
%     2026-12-11). It runs the suites in tests/ of one tier:
%
%       "fast"  the development tier: every test but those tagged
%               "realdata" or "speed". It reads only files committed to
%               the repository, never a data folder or the network,
%               and is what every pull request runs (5 min or less on
%               the CI runner).
%       "deep"  the fast tier plus the tests tagged "realdata" (the
%               full published days) and "speed". A test whose data are
%               not available is filtered as Incomplete, and its message
%               says which file is missing and where it comes from; it
%               never fails for missing data.
%
%     The deep tests find their data below one folder, given as
%     'DataPool' (an absolute path) or, when that is left out, by the
%     environment variable DATAPOOL. This is the only place where the
%     toolbox's own code hands an environment variable on: the tests
%     build absolute paths from the folder and pass those to the
%     functions, which never look a data folder up themselves.
%
%     The function calls setup_gracefoReading('Save', false), so
%     nothing is written to pathdef.m, and restores the path and
%     DATAPOOL when it ends. With 'OutputDir' it writes JUnit XML
%     (testresults.xml) and, with 'Coverage', Cobertura XML
%     (coverage.xml) of the +gracefoReading package there.
%
%     In batch mode the process must fail when tests fail, which
%     MATLAB does not do by default; 'Exit' makes the function
%     terminate the process with status 0 (all passed) or 1 (any
%     failure), so a CI job turns red as expected. A test file that
%     MATLAB cannot read stops the run before its first test, in every
%     mode (6.2.1).
%
%   INPUT
%     tier - string | char, 1x1
%                Which tests run, see above.
%                Options: "fast" | "deep". Default: "fast". Optional,
%                positional.
%
%     'DataPool' - string | char, 1x1
%                Absolute path of the existing folder that holds the
%                data of the deep tier, in the layout
%                setup_gracefoReading prints (docs/DATA_POOL.md section
%                6.3 lists the files). It is set as DATAPOOL for the
%                duration of the run. Ignored by the fast tier.
%                Default: "" (the environment variable DATAPOOL; when
%                that is unset too, the deep tests are filtered).
%
%     'OutputDir' - string | char, 1x1
%                Absolute path of the folder for the reports; created
%                if it does not exist.
%                Default: "" (no report files; with 'Coverage' or
%                'Exit', "artifacts" below the toolbox root).
%
%     'Coverage' - logical, 1x1
%                Collect statement coverage of the +gracefoReading
%                package and write Cobertura XML.
%                Options: true | false. Default: false.
%
%     'Exit' - logical, 1x1
%                Terminate MATLAB with an exit status derived from the
%                test outcome. Use in -batch invocations only, since it
%                closes an interactive session.
%                Options: true | false. Default: false.
%
%     'Strict' - logical, 1x1
%                Count an Incomplete (filtered) test as a failure, for
%                a machine where the data must be there.
%                Options: true | false. Default: false.
%
%     'FileID' - double, 1x1
%                File identifier from fopen the printed lines also go
%                to (ci-admin R8, logbook). Default: -1, none.
%
%     'ShowOnScreen' - logical, 1x1
%                Print the lines on screen. Default: true.
%
%   OUTPUT
%     results - matlab.unittest.TestResult, [1 x T]
%                Result of every test executed. When 'Exit' is true the
%                function does not return. Without an output argument a
%                failed run raises gracefoReading:runTest:testsFailed.
%
%   ACCURACY AND LIMITATIONS
%     - Coverage is statement coverage of the package folder only;
%       tests/, examples/ and ci/ are deliberately excluded, and
%       statement coverage says nothing about whether the assertions
%       are meaningful.
%     - Coverage is requested first as package coverage and, if the
%       release rejects that, as folder coverage; if both fail the
%       suites still run and only a coverage warning is issued, so a
%       coverage problem can never hide a test result.
%     - The function restores the path it found, so it can be called
%       repeatedly in one session, but it does not isolate other path
%       changes made by the tests themselves.
%     - The first deep run extracts the day's archives into
%       <DataPool>/cache/gracefoReading (below tempdir where the folder
%       is not writable) and is slower than the following ones.
%     - Documentation consistency beyond MATLAB (the Python help audit
%       and the docs-in-sync check) runs as a separate CI step;
%       this function covers what MATLAB can verify.
%     - Changed in 4.0.0: replaces ci/runCI.m. Its 'Tier' option is the
%       positional tier; "realdata" became "deep", which runs the fast
%       tests as well; 'Coverage' defaults to false.
%
%   ERRORS
%     gracefoReading:runTest:testsFailed   a test failed (or, with
%                                          'Strict', was Incomplete)
%                                          and no output was asked for
%     gracefoReading:runTest:unreadable    a file tests/t*.m gave no
%                                          test, as with a syntax error
%     gracefoReading:runTest:poolNotFolder 'DataPool' is no existing
%                                          folder
%     gracefoReading:path:notAbsolute      'DataPool' or 'OutputDir' is
%                                          a relative path
%
%   WARNINGS
%     gracefoReading:runTest:coverageUnavailable  coverage could not be
%                                          instrumented; the tests ran
%                                          without it
%
%   EXAMPLE
%     % 1. the development tier (from anywhere, once the toolbox root
%     %    is on the path or is the current folder)
%     results = runTest_gracefoReading;
%     disp(table(results));
%
%     % 2. everything, on the full days in your data folder
%     %    (your own folder in place of E:\DATAPOOL)
%     %   results = runTest_gracefoReading("deep", 'DataPool', "E:\DATAPOOL");
%
%     % 3. exactly what the CI job executes
%     %   matlab -batch "runTest_gracefoReading('fast', 'Coverage', true, 'Exit', true)"
%
%   See also setup_gracefoReading, runtests, matlab.unittest.TestRunner,
%            buildfile
%
%   Toolbox:  gracefoReading v6.2.1
%   Created:  2026-08-14
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Fable 5.2, 2026-12-11)

arguments
    tier (1,1) string {mustBeMember(tier, ["fast", "deep"])} = "fast"
    options.DataPool (1,1) string = ""
    options.OutputDir (1,1) string = ""
    options.Coverage (1,1) logical = false
    options.Exit (1,1) logical = false
    options.Strict (1,1) logical = false
    options.FileID (1,1) double {mustBeInteger} = -1
    options.ShowOnScreen (1,1) logical = true
end
say = @(varargin) gracefoReading.internal.logbook(sprintf(varargin{:}), ...
    options.FileID, options.ShowOnScreen);                 % R8

import matlab.unittest.TestRunner
import matlab.unittest.TestSuite
import matlab.unittest.plugins.XMLPlugin
import matlab.unittest.plugins.CodeCoveragePlugin
import matlab.unittest.plugins.codecoverage.CoberturaFormat
import matlab.unittest.selectors.HasTag

root = fileparts(mfilename('fullpath'));

% the toolbox on the path for this run only: setup with Save = false
% writes nothing to disk, and the path found is put back at the end
oldPath = path();
cleanupPath = onCleanup(@() path(oldPath));
addpath(root);                                  % so that the setup is found
evalc('setup_gracefoReading(''Save'', false)');  % its report is not repeated here

outDir = options.OutputDir;
if strlength(outDir) > 0
    gracefoReading.internal.mustBeAbsolutePath(outDir);
elseif options.Coverage || options.Exit
    outDir = string(fullfile(root, 'artifacts'));
end
if strlength(outDir) > 0 && ~isfolder(outDir)
    mkdir(outDir);
end

% the data folder of the deep tier, handed to the tests as DATAPOOL
if strlength(options.DataPool) > 0
    gracefoReading.internal.mustBeAbsolutePath(options.DataPool);
    if ~isfolder(options.DataPool)
        error('gracefoReading:runTest:poolNotFolder', ...
            'DataPool "%s" is not an existing folder.', options.DataPool);
    end
    oldPool = getenv('DATAPOOL');
    cleanupPool = onCleanup(@() setenv('DATAPOOL', oldPool));
    setenv('DATAPOOL', char(options.DataPool));
end
pool = string(getenv('DATAPOOL'));

say('gracefoReading tests\n');
say('  toolbox root : %s\n', root);
say('  version      : %s\n', gracefoReading.version());
say('  MATLAB       : %s (%s)\n', version('-release'), computer);

suite = TestSuite.fromFolder(fullfile(root, 'tests'));
gracefoReading.internal.checkTestFiles(fullfile(root, 'tests'), suite);
if tier == "fast"
    suite = suite.selectIf(~HasTag('realdata') & ~HasTag('speed'));
end
say('  tier         : %s (%d tests)\n', tier, numel(suite));
if tier == "deep"
    if strlength(pool) > 0
        say('  data folder  : %s\n', pool);
    else
        say(['  data folder  : none (no ''DataPool'', no DATAPOOL): the tests that ', ...
            'need the full days are filtered;\n                 ', ...
            'setup_gracefoReading prints where the data come from\n']);
    end
end

runner = TestRunner.withTextOutput('OutputDetail', 'Concise');
if strlength(outDir) > 0
    say('  output dir   : %s\n', outDir);
    runner.addPlugin(XMLPlugin.producingJUnitFormat( ...
        fullfile(outDir, 'testresults.xml')));
end

if options.Coverage
    covFile = fullfile(outDir, 'coverage.xml');
    added = false;
    % Package coverage is the correct instrument for a +namespace folder;
    % forFolder is kept as a fallback for releases that reject a package
    % path, and both are optional so a coverage problem never hides a
    % test result.
    try
        runner.addPlugin(CodeCoveragePlugin.forPackage('gracefoReading', ...
            'IncludingSubpackages', true, ...
            'Producing', CoberturaFormat(covFile)));
        added = true;
    catch
        try
            runner.addPlugin(CodeCoveragePlugin.forFolder( ...
                fullfile(root, '+gracefoReading'), ...
                'IncludingSubfolders', true, ...
                'Producing', CoberturaFormat(covFile)));
            added = true;
        catch err
            warning('gracefoReading:runTest:coverageUnavailable', ...
                'Coverage instrumentation unavailable (%s); running without it.', ...
                err.identifier);
        end
    end
    if added
        say('  coverage     : %s\n', covFile);
    end
end

results = runner.run(suite);

summary = table(results);
gracefoReading.internal.logbook(formattedDisplayText(summary), options.FileID, ...
    options.ShowOnScreen);                                        % R8
nFail = nnz([results.Failed]);
nInc  = nnz([results.Incomplete]);
say('Test summary (%s): %d passed, %d failed, %d incomplete, %.1f s total\n', ...
    tier, nnz([results.Passed]), nFail, nInc, sum([results.Duration]));

failed = nFail > 0 || (options.Strict && nInc > 0);
if options.Exit
    exit(double(failed));   %#ok<EXIT> intentional: CI batch mode
end
if failed && nargout == 0
    error('gracefoReading:runTest:testsFailed', ...
        '%d test(s) failed, %d incomplete in the %s tier.', nFail, nInc, tier);
end
end
