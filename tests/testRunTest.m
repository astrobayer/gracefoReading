classdef testRunTest < matlab.unittest.TestCase
%TESTRUNTEST  runTest_gracefoReading: its arguments, and that it leaves no trace.
%
%   DESCRIPTION
%     runTest_gracefoReading is the one test entry point of the toolbox
%     (docs/DATA_POOL.md section 5, revised 2026-12-11). It cannot run
%     the suites from inside a suite (it would start this class again),
%     so the points here stop it before the run, with arguments it
%     refuses after its preparation: by then it has called
%     setup_gracefoReading('Save', false) and, given 'DataPool', would
%     set DATAPOOL. What is checked is the refusal and that the path
%     and DATAPOOL are as they were afterwards.
%
%     savepath is shadowed by a stub that fails the point when called:
%     the runner must never save the path.
%
%     Run with:
%       results = runtests('testRunTest'); table(results)
%
%   COVERAGE
%     - an unknown tier is refused by the arguments block
%     - a relative 'DataPool' or 'OutputDir' is refused
%       (gracefoReading:path:notAbsolute), a 'DataPool' that is no
%       folder too (gracefoReading:runTest:poolNotFolder)
%     - after each refusal the path is the one found, DATAPOOL is
%       unchanged and savepath was not called
%     - the tier selection the runner applies: no fast test is tagged
%       "realdata" or "speed", and the deep tier holds more tests than
%       the fast one
%     - a test file that gives no test is refused, by name and reason
%       (gracefoReading.internal.checkTestFiles)
%
%   ACCURACY AND LIMITATIONS
%     - A full run of either tier is not started here; the CI job is
%       that run (.github/workflows/ci.yml calls the function).
%     - The tier selection is rebuilt here with the selector the
%       function uses, not observed from a run.
%
%   EXAMPLE
%     results = runtests('testRunTest');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v6.2.1
%   Created:  2026-12-11
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Fable 5.2, 2026-12-11)

    properties (Constant)
        KEY = 'gracefoReadingTestRunTestSavepathCalls'
    end

    properties
        codeDir string
        workDir string
    end

    methods (TestClassSetup)
        function addToPathAndStubSavepath(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            import matlab.unittest.fixtures.PathFixture
            here = fileparts(mfilename('fullpath'));
            testCase.codeDir = string(fileparts(here));
            if ~any(strcmp(strsplit(path, pathsep), testCase.codeDir))
                addpath(testCase.codeDir);
                testCase.addTeardown(@() rmpath(testCase.codeDir));
            end
            tmp = testCase.applyFixture(TemporaryFolderFixture);
            stub = string(fullfile(tmp.Folder, 'savepath.m'));
            fid = fopen(stub, 'w');
            testCase.fatalAssertGreaterThan(fid, 0, 'cannot write the stub');
            fprintf(fid, '%s\n', ...
                'function status = savepath(varargin)', ...
                '% test stub (tests/testRunTest.m): counts calls, never writes pathdef.m', ...
                ['setappdata(0, ''' testRunTest.KEY ''', getappdata(0, ''' ...
                 testRunTest.KEY ''') + 1);'], ...
                'status = 0;', ...
                'end');
            fclose(fid);
            setappdata(0, testRunTest.KEY, 0);
            testCase.addTeardown(@() rmappdata(0, testRunTest.KEY));
            testCase.applyFixture(PathFixture(tmp.Folder));
            testCase.fatalAssertEqual(string(which('savepath')), stub, ...
                'savepath does not resolve to the stub; refusing to run.');
        end
    end

    methods (TestMethodSetup)
        function makeWorkDir(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            testCase.workDir = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            setappdata(0, testRunTest.KEY, 0);
        end
    end

    methods (Access = private)
        function verifyRefusedWithoutTrace(testCase, id, varargin)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', "kept as it is"));
            before = path;
            args = varargin; %#ok<NASGU>
            try
                evalc('runTest_gracefoReading(args{:})');
                testCase.verifyFail('runTest_gracefoReading did not refuse');
            catch err
                testCase.verifyEqual(err.identifier, id, err.message);
            end
            testCase.verifyEqual(path, before, 'the path is restored');
            testCase.verifyEqual(string(getenv('DATAPOOL')), "kept as it is", ...
                'DATAPOOL is restored');
            testCase.verifyEqual(getappdata(0, testRunTest.KEY), 0, ...
                'savepath must never be called by the test runner');
        end
    end

    methods (Test, TestTags = {'contract'})
        function testUnknownTierRefused(testCase)
            testCase.verifyRefusedWithoutTrace('MATLAB:validators:mustBeMember', "realdata");
        end

        function testRelativeDataPoolRefused(testCase)
            testCase.verifyRefusedWithoutTrace('gracefoReading:path:notAbsolute', ...
                "deep", 'DataPool', "pool");
        end

        function testMissingDataPoolRefused(testCase)
            testCase.verifyRefusedWithoutTrace('gracefoReading:runTest:poolNotFolder', ...
                "deep", 'DataPool', fullfile(testCase.workDir, "absent"));
        end

        function testRelativeOutputDirRefused(testCase)
            testCase.verifyRefusedWithoutTrace('gracefoReading:path:notAbsolute', ...
                "fast", 'OutputDir', "artifacts");
        end

        function testFileThatCannotBeReadRefused(testCase)
            % By construction: a good file and a helper pass; a file with a
            % syntax error and one without a test are named, the good one is not.
            folder = testCase.workDir;
            write = @(name, line) writelines( ...
                ["classdef " + name + " < matlab.unittest.TestCase"
                 "methods (Test)"; line; "end"; "end"], fullfile(folder, name + ".m"));
            function check()
                [~, suite] = evalc('matlab.unittest.TestSuite.fromFolder(folder)');
                gracefoReading.internal.checkTestFiles(folder, suite);
            end
            write("tGood", "function one(t), t.verifyTrue(true); end");
            writelines("x = 1;", fullfile(folder, "helper.m"));
            testCase.verifyWarningFree(@check);
            write("tBroken", "function one(t), t.verifyTrue(a = 1, 2); end");
            testCase.verifyError(@check, 'gracefoReading:runTest:unreadable');
            write("tNone", "");
            try
                check();
            catch err
                testCase.verifySubstring(err.message, '2 test file(s)');
                testCase.verifySubstring(err.message, 'tBroken.m: ');
                testCase.verifySubstring(err.message, 'tNone.m: it holds no test');
                testCase.verifyFalse(contains(err.message, 'tGood'));
            end
        end

        function testTiers(testCase)
            import matlab.unittest.TestSuite
            import matlab.unittest.selectors.HasTag
            whole = TestSuite.fromFolder(fullfile(testCase.codeDir, 'tests'));
            deepOnly = whole.selectIf(HasTag('realdata') | HasTag('speed'));
            fast = whole.selectIf(~HasTag('realdata') & ~HasTag('speed'));
            testCase.verifyNotEmpty(deepOnly, 'the deep tier adds tests');
            testCase.verifyEqual(numel(fast) + numel(deepOnly), numel(whole));
            testCase.verifyGreaterThan(numel(fast), numel(deepOnly), ...
                'the development tier is the larger one');
        end
    end
end
