classdef testSetupData < matlab.unittest.TestCase
%TESTSETUPDATA  setupGraceFOReading's data report, with and without a pool.
%
%   DESCRIPTION
%     docs/DATA_POOL.md section 5, step 3 (2.0.0): the setup downloads
%     nothing. For every product the toolbox reads it prints [ok] when
%     the product's folder holds something, and for each missing one
%     where to download it, which files, what to do with them and the
%     folder below the pool where they go; without a pool it prints how
%     to set DATAPOOL. Missing data never make it fail. The products and
%     their lines come from gracefoReading.internal.poolCatalogue, so
%     this suite checks that the report names every catalogue entry,
%     not a list of its own.
%
%     The pool is a temporary folder set through DATAPOOL
%     (EnvironmentVariableFixture), and 'Save' is false in every call,
%     so pathdef.m is never written. Two points touch the user's
%     preference astrobayer/dataPool (one needs it absent, one has the
%     setup write it); both record it first and restore it in a
%     teardown registered before the change.
%
%     Run with:
%       results = runtests('testSetupData'); table(results)
%
%   COVERAGE
%     - the options removed in 2.0.0 ('TestData', 'Fetch',
%       'Downloader') raise gracefoReading:setup:optionRemoved
%     - an empty pool: every product [missing], with its from, file,
%       then and to lines, the to line below the pool; no warning
%     - a product whose folder holds a file named like its downloads
%       (an archive as downloaded) is [ok] and gets no download lines;
%       an unpacked day folder of the layout before 2.2.0 is not
%       (no fallback); AEI v54 in its year folder
%     - no pool: how to set DATAPOOL, every product below <pool>, no
%       error, the toolbox on the path
%     - 'DataPool' creates the folder and stores it in the preference
%     - the "Try:" hint (2.6.0) prints the poolFiles -> readL1b lines,
%       not a bare file name (testTryHintReadsFromThePool)
%     - 'MovePool' without a pool is ignored silently, no error
%       (testMovePoolWithoutPoolIsIgnored)
%     - 'MovePool' moves the old RawData/tests/realdata ITSG file into
%       its product folder only when asked, never over an existing one,
%       and never moves a loose Level-1B file (read from archives only)
%
%   ACCURACY AND LIMITATIONS
%     - That the setup opens no network connection is checked
%       statically (testSourceIntegrity/testNoNetworkCallInShippedCode),
%       not here: a test cannot observe the absence of a request.
%     - builddocsearchdb runs for real in every call, which makes each
%       point take seconds.
%
%   EXAMPLE
%     results = runtests('testSetupData');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v3.1.1
%   Created:  2026-11-28
%   Updated:  2026-12-01
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties
        pool string
    end

    methods (TestMethodSetup)
        function makePool(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.pool = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', testCase.pool));
            p = path;
            testCase.addTeardown(@() path(p));
        end
    end

    methods (Access = private)
        function out = setup(~, varargin)
            % Save = false always: this suite never reaches savepath.
            args = [{'Save', false}, varargin]; %#ok<NASGU>
            out = string(evalc('setupGraceFOReading(args{:})'));
        end

        function guardPref(testCase)
            had = ispref('astrobayer', 'dataPool');
            old = [];
            if had
                old = getpref('astrobayer', 'dataPool');
            end
            testCase.addTeardown(@() testSetupData.restorePref(had, old));
        end

        function verifyDownloadLines(testCase, out, c, root)
            % The block the report prints for one product it lacks.
            testCase.verifyTrue(contains(out, "            from  " + c.from), ...
                sprintf('%s: no "from" line', c.id));
            for f = c.files
                testCase.verifyTrue(contains(out, "            file  " + f), ...
                    sprintf('%s: no "file %s" line', c.id, f));
            end
            if strlength(c.unpack) > 0
                testCase.verifyTrue(contains(out, "            then  " + c.unpack), ...
                    sprintf('%s: no "then" line', c.id));
            end
            to = string(fullfile(root, replace(c.folder, "/", filesep)));
            testCase.verifyTrue(contains(out, "            to    " + to), ...
                sprintf('%s: no "to %s" line', c.id, to));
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
        function testRemovedOptionsRefused(testCase)
            testCase.verifyError(@() setupGraceFOReading('Save', false, 'TestData', false), ...
                'gracefoReading:setup:optionRemoved');
            testCase.verifyError(@() setupGraceFOReading('Save', false, 'Fetch', "none"), ...
                'gracefoReading:setup:optionRemoved');
            testCase.verifyError(@() setupGraceFOReading('Save', false, 'Downloader', []), ...
                'gracefoReading:setup:optionRemoved');
        end

        function testEmptyPoolReportsEveryProductMissing(testCase)
            out = testCase.verifyWarningFree(@() testCase.setup());
            testCase.verifyTrue(contains(out, "Data (pool " + testCase.pool + ")"), out);
            for c = gracefoReading.internal.poolCatalogue()'
                testCase.verifyTrue(contains(out, "  [missing] " + c.name), ...
                    sprintf('%s is not reported missing:\n%s', c.id, out));
                testCase.verifyDownloadLines(out, c, testCase.pool);
            end
            written = dir(fullfile(testCase.pool, '**', '*'));
            testCase.verifyEmpty(written(~[written.isdir]), ...
                'the setup writes nothing into the pool');
        end

        function testPresentProductIsOk(testCase)
            c = gracefoReading.internal.poolCatalogue();
            l1b = c([c.id] == "GRACEFO-L1B");
            year = fullfile(testCase.pool, "GRACEFO", "L1B", "RL04", "2020");
            % an unpacked day folder (the layout before 2.2.0) is not read
            mkdir(fullfile(year, "2020-01-01"));
            fid = fopen(fullfile(year, "2020-01-01", "ACT1B_2020-01-01_C_04.txt"), 'w');
            fclose(fid);
            out = testCase.setup();
            testCase.verifyTrue(contains(out, "  [missing] " + l1b.name), ...
                ['an unpacked day folder must not make the archives [ok]', newline, out]);

            % the archive as downloaded is (its bytes are not read here)
            fid = fopen(fullfile(year, "gracefo_1B_2020-01-01_RL04.ascii.LRI.tgz"), 'w');
            fclose(fid);
            out = testCase.setup();
            here = string(year) + filesep;
            testCase.verifyTrue(contains(out, sprintf("  %-9s %s   %s", "[ok]", ...
                l1b.name, here)), out);
            testCase.verifyFalse(contains(out, "            from  " + l1b.from), ...
                'a product that is there gets no download lines');
            testCase.verifyTrue(contains(out, "  [missing] " + c(2).name));

            % AEI v54: a month's tgz in its year folder
            aei = c([c.id] == "AEI-LRI1B");
            v54 = fullfile(testCase.pool, "GRACEFO", "LRI1B", "AEI_v54", "2018");
            mkdir(v54);
            fid = fopen(fullfile(v54, "2018-month06_RL54_Level1B.tgz"), 'w');
            fclose(fid);
            out = testCase.setup();
            testCase.verifyTrue(contains(out, sprintf("  %-9s %s   %s", "[ok]", ...
                aei.name, string(v54) + filesep)), out);

            % <sat> is followed down to the product: another ITSG product
            % of the satellite does not make the kinematic orbits [ok]
            mkdir(fullfile(testCase.pool, "ITSG", "operational", "GRACEFO-1", ...
                "attitude", "2020"));
            out = testCase.setup();
            kin = c([c.id] == "ITSG-kinematic");
            other = c([c.id] == "ITSG-other");
            testCase.verifyTrue(contains(out, "  [missing] " + kin.name), out);
            testCase.verifyTrue(contains(out, sprintf("  %-9s %s   %s", "[ok]", other.name, ...
                string(fullfile(testCase.pool, "ITSG", "operational", "GRACEFO-1", ...
                "attitude")) + filesep)), out);

            % 3.1.0: the covariance folder is its own product; its file
            % makes it [ok] and still not the kinematic orbits
            cov = c([c.id] == "ITSG-covariance");
            covDir = fullfile(testCase.pool, "ITSG", "operational", "GRACEFO-1", ...
                "covariance", "2020");
            mkdir(covDir);
            fid = fopen(fullfile(covDir, ...
                "GRACEFO-1_kinematicOrbitCovariance_2020-01-01.txt.gz"), 'w');
            fclose(fid);
            out = testCase.setup();
            testCase.verifyTrue(contains(out, "[ok]") && contains(out, cov.name) && ...
                ~contains(out, "  [missing] " + cov.name), out);
            testCase.verifyTrue(contains(out, "  [missing] " + kin.name), out);
        end

        function testNoPoolSaysHowToSetIt(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', ""));
            testCase.guardPref();
            if ispref('astrobayer', 'dataPool')
                rmpref('astrobayer', 'dataPool');
            end
            out = testCase.verifyWarningFree(@() testCase.setup());
            testCase.verifyTrue(contains(out, "Data (no pool set: setx DATAPOOL <folder>"), out);
            for c = gracefoReading.internal.poolCatalogue()'
                testCase.verifyTrue(contains(out, "  [no pool] " + c.name), c.id);
                testCase.verifyDownloadLines(out, c, "<pool>");
            end
            testCase.verifyNotEmpty(which('gracefoReading.version'), ...
                'the path step runs without a pool');
        end

        function testDataPoolIsCreatedAndStored(testCase)
            testCase.guardPref();
            target = fullfile(testCase.pool, "new pool");
            out = testCase.setup('DataPool', target);
            testCase.verifyTrue(isfolder(target));
            testCase.verifyEqual(string(getpref('astrobayer', 'dataPool')), ...
                string(target));
            testCase.verifyTrue(contains(out, "Data (pool " + target + ")"), out);
        end
    end

    methods (Test, TestTags = {'robustness'})
        function testTryHintReadsFromThePool(testCase)
            out = testCase.setup();
            testCase.verifyTrue(contains(out, "Try:" + newline + ...
                "  f = gracefoReading.poolFiles(""GRACEFO-L1B"", ""2020-01-01"", " + ...
                "'Pattern', ""ACT1B_*_C_04.txt"");" + newline + ...
                "  [t, acc, aux] = gracefoReading.readL1b(f);"), out);
            testCase.verifyFalse(contains(out, "readL1b('ACT1B"), ...
                'no bare file name: it is not on the path');
        end

        function testMovePoolWithoutPoolIsIgnored(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', ""));
            testCase.guardPref();
            if ispref('astrobayer', 'dataPool')
                rmpref('astrobayer', 'dataPool');
            end
            out = testCase.verifyWarningFree(@() testCase.setup('MovePool', true));
            testCase.verifyFalse(contains(out, "MovePool:"), out);
        end

        function testMovePoolOnlyWhenAsked(testCase)
            old = fullfile(testCase.pool, "RawData", "tests", "realdata");
            mkdir(old);
            kin = "GRACEFO-1_kinematicOrbit_2020-01-01.txt.gz";
            l1b = "ACT1B_2020-01-01_C_04.txt";
            for n = [kin, l1b]
                fid = fopen(fullfile(old, n), 'w');
                fprintf(fid, 'old %s', n);
                fclose(fid);
            end
            to = fullfile(testCase.pool, "ITSG", "operational", "GRACEFO-1", ...
                "kinematicOrbit", "2020");

            testCase.setup();
            testCase.verifyTrue(isfile(fullfile(old, kin)), 'nothing moves by default');

            testCase.setup('MovePool', true);
            testCase.verifyFalse(isfile(fullfile(old, kin)));
            testCase.verifyEqual(string(fileread(fullfile(to, kin))), ...
                "old " + kin, 'moved, bytes unchanged');
            % a loose Level-1B file is not moved: only the archives are read
            testCase.verifyTrue(isfile(fullfile(old, l1b)), ...
                'a Level-1B file is not moved (read from its archive only)');
            testCase.verifyEmpty(dir(fullfile(testCase.pool, "GRACEFO", "**", l1b)));

            % never over a file the product folder already holds
            fid = fopen(fullfile(old, kin), 'w');
            fprintf(fid, 'second copy');
            fclose(fid);
            testCase.setup('MovePool', true);
            testCase.verifyTrue(isfile(fullfile(old, kin)), ...
                'not moved over a file the product folder already holds');
            testCase.verifyEqual(string(fileread(fullfile(to, kin))), "old " + kin);
        end
    end
end
