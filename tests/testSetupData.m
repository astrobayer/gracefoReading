classdef testSetupData < matlab.unittest.TestCase
%TESTSETUPDATA  setupGraceFOReading's data steps, against an injected downloader.
%
%   DESCRIPTION
%     docs/DATA_POOL.md section 5: with no arguments a setup downloads
%     its test data and its bulk data into the pool, states the size
%     first, skips what is there, and refuses (here: warns and skips)
%     when no pool is set. NOTHING IS DOWNLOADED in this suite: every
%     call passes a 'Downloader' that records the URL, prints a marker
%     and raises, so every item ends as a reported failure and the
%     pool stays empty; the pool is a temporary folder set through
%     DATAPOOL (EnvironmentVariableFixture), and 'Save' is false in
%     every call, so pathdef.m is never written.
%
%     The URLs the setup asks for are compared with what
%     tests/data/SOURCES.json lists and what the catalogue's fetches
%     compose (gracefoReading.internal.poolCatalogue and l1bArchive),
%     so this suite checks that the setup fetches EVERYTHING, not a
%     list of its own.
%
%     Two points touch the user's preference astrobayer/dataPool (one
%     needs it absent, one has the setup write it); both record it
%     first and restore it in a teardown registered before the change.
%
%     Run with:
%       results = runtests('testSetupData'); table(results)
%
%   COVERAGE
%     - the defaults ask for every test-data source and every bulk
%       archive of the catalogue, each once, and a failed download warns
%       fetchFailed and lets the others go on
%     - the size is printed before the first download, and it is the
%       sum of the recorded sizes
%     - 'TestData' and 'Fetch' switch their step off; with both off
%       nothing is asked for
%     - an item whose files are already in the pool is not asked for
%     - no pool: the noPool warning, no download, the toolbox on the path
%     - 'DataPool' creates the folder and stores it in the preference
%     - 'MovePool' moves an old RawData/tests/realdata file into its
%       product folder only when asked, and never over an existing one
%
%   ACCURACY AND LIMITATIONS
%     - A successful download through the setup is not exercised here:
%       the recorded SHA-256 values belong to the real archives, which a
%       test may not fetch. The engine that does the downloading is the
%       one testFetchL1b exercises with real archives it builds itself.
%     - builddocsearchdb runs for real in every call, which makes each
%       point take seconds.
%
%   EXAMPLE
%     results = runtests('testSetupData');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v1.6.0
%   Created:  2026-11-28
%   Updated:  2026-11-28
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties
        pool string
        root string
        log string = strings(0, 1)
    end

    methods (TestMethodSetup)
        function makePool(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.root = string(fileparts(fileparts(mfilename('fullpath'))));
            testCase.pool = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', testCase.pool));
            testCase.applyFixture(EnvironmentVariableFixture('READING_DATA_POOL', ""));
            testCase.log = strings(0, 1);
            p = path;
            testCase.addTeardown(@() path(p));
        end
    end

    methods (Access = private)
        function out = setup(testCase, varargin)
            % Save = false always: this suite never reaches savepath.
            args = [{'Save', false, 'Downloader', @(u, f) testCase.refuse(u, f)}, varargin]; %#ok<NASGU>
            out = string(evalc('setupGraceFOReading(args{:})'));
        end

        function refuse(testCase, url, ~)
            testCase.log(end+1, 1) = string(url);
            fprintf('DOWNLOAD %s\n', url);
            error('gracefoReading:testSetupData:offline', 'no downloads in tests');
        end

        function guardPref(testCase)
            had = ispref('astrobayer', 'dataPool');
            old = [];
            if had
                old = getpref('astrobayer', 'dataPool');
            end
            testCase.addTeardown(@() testSetupData.restorePref(had, old));
        end

        function [urls, mb] = expected(testCase, testData, bulk)
            urls = strings(0, 1);
            mb = 0;
            if testData
                s = gracefoReading.internal.readSources(fullfile(testCase.root, ...
                    'tests', 'data', 'SOURCES.json'));
                urls = [s.url]';
                mb = sum([s.MB]);
            end
            if bulk
                for c = gracefoReading.internal.poolCatalogue()'
                    if isempty(c.fetch)
                        continue
                    end
                    for k = 1:numel(c.fetch.archives)
                        a = gracefoReading.internal.l1bArchive(c.fetch.days, ...
                            c.fetch.mission, c.fetch.level, c.fetch.release, ...
                            c.fetch.archives(k));
                        if ~any(urls == a.url)
                            urls(end+1, 1) = a.url; %#ok<AGROW>
                            mb = mb + c.MB(k);
                        end
                    end
                end
            end
        end
    end

    methods (Static, Access = private)
        function restorePref(had, old)
            if had
                setpref('astrobayer', 'dataPool', old);
            elseif ispref('astrobayer', 'dataPool')
                rmpref('astrobayer', 'dataPool');
            end
        end
    end

    methods (Test, TestTags = {'contract'})
        function testDefaultsAskForEverythingOnce(testCase)
            testCase.verifyWarning(@() testCase.setup(), ...
                'gracefoReading:setup:fetchFailed');
            want = testCase.expected(true, true);
            testCase.verifyEqual(sort(testCase.log), sort(want), ...
                'test data and the catalogue''s bulk days, each asked for once');
            testCase.verifyEqual(numel(want), 7, ...
                '3 test sources + ACX + 2 L1A archives + 1 GRACE archive');
            testCase.verifyEmpty(dir(fullfile(testCase.pool, '**', '*.txt')), ...
                'a refused download leaves nothing in the pool');
        end

        function testSizeIsStatedBeforeDownloading(testCase)
            out = testCase.verifyWarning(@() testCase.setup(), ...
                'gracefoReading:setup:fetchFailed');
            [~, mb] = testCase.expected(true, true);
            total = sprintf('%.1f MB in total', mb);
            iTotal = strfind(out, total);
            iFirst = strfind(out, "DOWNLOAD ");
            testCase.assertNotEmpty(iTotal, sprintf('"%s" is not printed:\n%s', total, out));
            testCase.assertNotEmpty(iFirst);
            testCase.verifyLessThan(iTotal(1), iFirst(1), ...
                'the size comes before the first download');
        end

        function testSwitchesTurnTheirStepOff(testCase)
            testCase.setup('TestData', false, 'Fetch', "none");
            testCase.verifyEmpty(testCase.log, 'both off: nothing is asked for');

            testCase.verifyWarning(@() testCase.setup('Fetch', "none"), ...
                'gracefoReading:setup:fetchFailed');
            testCase.verifyEqual(sort(testCase.log), sort(testCase.expected(true, false)));

            testCase.log = strings(0, 1);
            testCase.verifyWarning(@() testCase.setup('TestData', false), ...
                'gracefoReading:setup:fetchFailed');
            testCase.verifyEqual(sort(testCase.log), sort(testCase.expected(false, true)));
            testCase.verifyEqual(numel(testCase.log), 6, ...
                'without the test data, the bulk step brings noLRI and LRI itself');
        end

        function testPresentItemIsNotAskedFor(testCase)
            s = gracefoReading.internal.readSources(fullfile(testCase.root, ...
                'tests', 'data', 'SOURCES.json'));
            first = s(1);
            day = fullfile(testCase.pool, first.folder);
            mkdir(day);
            for f = first.files'
                fid = fopen(fullfile(day, f), 'w');
                fprintf(fid, 'present');
                fclose(fid);
            end
            testCase.verifyWarning(@() testCase.setup('Fetch', "none"), ...
                'gracefoReading:setup:fetchFailed');
            testCase.verifyFalse(any(testCase.log == first.url), ...
                'a source whose files are there is not downloaded again');
            testCase.verifyEqual(numel(testCase.log), numel(s) - 1);
        end

        function testNoPoolWarnsAndDownloadsNothing(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', ""));
            testCase.guardPref();
            if ispref('astrobayer', 'dataPool')
                rmpref('astrobayer', 'dataPool');
            end
            testCase.verifyWarning(@() testCase.setup(), 'gracefoReading:setup:noPool');
            testCase.verifyEmpty(testCase.log);
            testCase.verifyNotEmpty(which('gracefoReading.version'), ...
                'the path step runs without a pool');
        end

        function testDataPoolIsCreatedAndStored(testCase)
            testCase.guardPref();
            target = fullfile(testCase.pool, "new pool");
            testCase.setup('DataPool', target, 'TestData', false, 'Fetch', "none");
            testCase.verifyTrue(isfolder(target));
            testCase.verifyEqual(string(getpref('astrobayer', 'dataPool')), ...
                string(target));
            testCase.verifyEmpty(testCase.log);
        end
    end

    methods (Test, TestTags = {'robustness'})
        function testMovePoolOnlyWhenAsked(testCase)
            old = fullfile(testCase.pool, "RawData", "tests", "realdata");
            mkdir(old);
            names = ["ACT1B_2020-01-01_C_04.txt", "GNV1B_2020-01-01_C_04.txt"];
            for n = names
                fid = fopen(fullfile(old, n), 'w');
                fprintf(fid, 'old %s', n);
                fclose(fid);
            end
            day = fullfile(testCase.pool, "GRACEFO", "L1B", "RL04", "2020", "2020-01-01");
            mkdir(day);
            fid = fopen(fullfile(day, names(2)), 'w');
            fprintf(fid, 'already in the product folder');
            fclose(fid);

            testCase.setup('TestData', false, 'Fetch', "none");
            testCase.verifyTrue(isfile(fullfile(old, names(1))), ...
                'nothing moves by default');

            testCase.setup('TestData', false, 'Fetch', "none", 'MovePool', true);
            testCase.verifyFalse(isfile(fullfile(old, names(1))));
            testCase.verifyEqual(string(fileread(fullfile(day, names(1)))), ...
                "old " + names(1), 'moved, bytes unchanged');
            testCase.verifyTrue(isfile(fullfile(old, names(2))), ...
                'not moved over a file the product folder already holds');
            testCase.verifyEqual(string(fileread(fullfile(day, names(2)))), ...
                "already in the product folder");
            testCase.verifyEmpty(testCase.log);
        end
    end
end
