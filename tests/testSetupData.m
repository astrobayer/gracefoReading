classdef testSetupData < matlab.unittest.TestCase
%TESTSETUPDATA  setup_gracefoReading's data instructions, with and without a data folder.
%
%   DESCRIPTION
%     docs/DATA_POOL.md section 5 (revised 2026-12-11): the setup
%     downloads nothing, creates no folder and stores no data location.
%     For every product the toolbox reads it prints where to download
%     it, which files, in which format, and the folder below a data
%     folder of the user's choice where they are expected. Given
%     'DataPool' (an absolute, existing folder) it also prints [ok]
%     when the product's folder holds a file named like its downloads,
%     and [missing] otherwise. Missing data never make it fail. The
%     products and their lines come from
%     gracefoReading.internal.poolCatalogue, so this suite checks that
%     the report names every catalogue entry, not a list of its own.
%
%     The data folder is a temporary folder, and 'Save' is false in
%     every call, so pathdef.m is never written. DATAPOOL is set to
%     that folder as well (EnvironmentVariableFixture), to prove the
%     setup does not read it. One point sets the user's preference
%     astrobayer/dataPool for the same proof; it records the preference
%     first and restores it in a teardown registered before the change.
%
%     Run with:
%       results = runtests('testSetupData'); table(results)
%
%   COVERAGE
%     - the options removed in 4.0.0 ('MovePool', and 'TestData',
%       'Fetch', 'Downloader' of before 2.0.0) are unknown names
%     - an empty data folder: every product [missing], with its from,
%       file, format and to lines, the to line below the folder; no
%       warning; nothing is written into the folder
%     - a product whose folder holds a file named like its downloads
%       (an archive as downloaded) is [ok] and gets no download lines;
%       an unpacked day folder of the layout before 2.2.0 is not
%       (no fallback); AEI v54 in its year folder
%     - no 'DataPool': the instructions below <data folder> for every
%       product, no [ok] and no [missing], although DATAPOOL and the
%       preference both name a folder; no error, the toolbox on the path
%     - 'DataPool' is neither created nor stored: a folder that does
%       not exist is refused (poolNotFolder), a relative one too
%       (path:notAbsolute), and the preference stays as it was
%     - the "Try:" hint prints a readL1b call by absolute path, the
%       poolFiles call with 'DataPool', and runTest_gracefoReading
%     - the download functions are named, each with 'DataPool'
%
%   ACCURACY AND LIMITATIONS
%     - That the setup opens no network connection is checked
%       statically (testSourceIntegrity/testNoNetworkCallInShippedCode),
%       not here: a test cannot observe the absence of a request.
%     - The dependency check of the setup (step 1) has no row in
%       gracefoReading, which needs no other toolbox; its error path is
%       first exercised by a toolbox that has one.
%
%   EXAMPLE
%     results = runtests('testSetupData');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v6.0.1
%   Created:  2026-11-28
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Fable 5.2, 2026-12-11)

    properties
        pool string
    end

    methods (TestMethodSetup)
        function makePool(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.pool = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            % set, so that a setup that still read it would be caught
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', testCase.pool));
            p = path;
            testCase.addTeardown(@() path(p));
        end
    end

    methods (Access = private)
        function out = setup(~, varargin)
            % Save = false always: this suite never reaches savepath.
            args = [{'Save', false}, varargin]; %#ok<NASGU>
            out = string(evalc('setup_gracefoReading(args{:})'));
        end

        function out = report(testCase)
            % The setup with the temporary folder as 'DataPool'.
            out = testCase.setup('DataPool', testCase.pool);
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
            testCase.verifyTrue(contains(out, "            from    " + c.from), ...
                sprintf('%s: no "from" line', c.id));
            for f = c.files
                testCase.verifyTrue(contains(out, "            file    " + f), ...
                    sprintf('%s: no "file %s" line', c.id, f));
            end
            if strlength(c.unpack) > 0
                testCase.verifyTrue(contains(out, "            then    " + c.unpack), ...
                    sprintf('%s: no "then" line', c.id));
            end
            to = string(fullfile(root, replace(c.folder, "/", filesep)));
            testCase.verifyTrue(contains(out, "            to      " + to), ...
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
            for name = ["MovePool", "TestData", "Fetch", "Downloader"]
                testCase.verifyError( ...
                    @() setup_gracefoReading('Save', false, name, false), ...
                    'MATLAB:TooManyInputs', name);
            end
        end

        function testEmptyFolderReportsEveryProductMissing(testCase)
            out = testCase.verifyWarningFree(@() testCase.report());
            testCase.verifyTrue(contains(out, ...
                "Report for the data folder " + testCase.pool), out);
            for c = gracefoReading.internal.poolCatalogue()'
                testCase.verifyTrue(contains(out, "  [missing] " + c.name), ...
                    sprintf('%s is not reported missing:\n%s', c.id, out));
                testCase.verifyDownloadLines(out, c, testCase.pool);
            end
            testCase.verifyEqual(count(out, "            format  "), ...
                numel(gracefoReading.internal.poolCatalogue()), ...
                'every product names the format of its files');
            written = dir(fullfile(testCase.pool, '**', '*'));
            testCase.verifyEmpty(written(~[written.isdir]), ...
                'the setup writes nothing into the data folder');
            testCase.verifyEmpty(written(~ismember({written.name}, {'.', '..'})), ...
                'the setup creates no folder in the data folder');
        end

        function testPresentProductIsOk(testCase)
            c = gracefoReading.internal.poolCatalogue();
            l1b = c([c.id] == "GRACEFO-L1B");
            year = fullfile(testCase.pool, "GRACEFO", "L1B", "RL04", "2020");
            % an unpacked day folder (the layout before 2.2.0) is not read
            mkdir(fullfile(year, "2020-01-01"));
            fid = fopen(fullfile(year, "2020-01-01", "ACT1B_2020-01-01_C_04.txt"), 'w');
            fclose(fid);
            out = testCase.report();
            testCase.verifyTrue(contains(out, "  [missing] " + l1b.name), ...
                ['an unpacked day folder must not make the archives [ok]', newline, out]);

            % the archive as downloaded is (its bytes are not read here)
            fid = fopen(fullfile(year, "gracefo_1B_2020-01-01_RL04.ascii.LRI.tgz"), 'w');
            fclose(fid);
            out = testCase.report();
            here = string(year) + filesep;
            testCase.verifyTrue(contains(out, sprintf("  %-9s %s   %s", "[ok]", ...
                l1b.name, here)), out);
            testCase.verifyFalse(contains(out, "            from    " + l1b.from), ...
                'a product that is there gets no download lines');
            testCase.verifyTrue(contains(out, "  [missing] " + c(2).name));

            % AEI v54: a month's tgz in its year folder
            aei = c([c.id] == "AEI-LRI1B");
            v54 = fullfile(testCase.pool, "GRACEFO", "LRI1B", "AEI_v54", "2018");
            mkdir(v54);
            fid = fopen(fullfile(v54, "2018-month06_RL54_Level1B.tgz"), 'w');
            fclose(fid);
            out = testCase.report();
            testCase.verifyTrue(contains(out, sprintf("  %-9s %s   %s", "[ok]", ...
                aei.name, string(v54) + filesep)), out);

            % <sat> is followed down to the product: another ITSG product
            % of the satellite does not make the kinematic orbits [ok]
            mkdir(fullfile(testCase.pool, "ITSG", "operational", "GRACEFO-1", ...
                "attitude", "2020"));
            out = testCase.report();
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
            out = testCase.report();
            testCase.verifyTrue(contains(out, "[ok]") && contains(out, cov.name) && ...
                ~contains(out, "  [missing] " + cov.name), out);
            testCase.verifyTrue(contains(out, "  [missing] " + kin.name), out);
        end

        function testNoDataPoolPrintsInstructionsOnly(testCase)
            % DATAPOOL (method setup) and the preference both name the
            % temporary folder: neither is read (4.0.0)
            testCase.guardPref();
            setpref('astrobayer', 'dataPool', char(testCase.pool));
            out = testCase.verifyWarningFree(@() testCase.setup());
            testCase.verifyFalse(contains(out, "[ok]") || contains(out, "[missing]"), out);
            testCase.verifyFalse(contains(out, testCase.pool), ...
                'no folder is looked up from DATAPOOL or the preference');
            testCase.verifyTrue(contains(out, "<data folder> is any folder of your choice"), out);
            for c = gracefoReading.internal.poolCatalogue()'
                testCase.verifyTrue(contains(out, "  [product] " + c.name), c.id);
                testCase.verifyDownloadLines(out, c, "<data folder>");
            end
            testCase.verifyNotEmpty(which('gracefoReading.version'), ...
                'the path step runs without a data folder');
        end

        function testDataPoolIsNeitherCreatedNorStored(testCase)
            testCase.guardPref();
            if ispref('astrobayer', 'dataPool')
                rmpref('astrobayer', 'dataPool');
            end
            target = fullfile(testCase.pool, "new pool");
            testCase.verifyError(@() testCase.setup('DataPool', target), ...
                'gracefoReading:setup:poolNotFolder');
            testCase.verifyFalse(isfolder(target), 'the setup creates no folder');
            testCase.verifyError(@() testCase.setup('DataPool', "new pool"), ...
                'gracefoReading:path:notAbsolute');
            testCase.report();
            testCase.verifyFalse(ispref('astrobayer', 'dataPool'), ...
                'the setup stores no data location');
        end
    end

    methods (Test, TestTags = {'robustness'})
        function testTryHintUsesAbsolutePaths(testCase)
            out = testCase.setup();
            testCase.verifyTrue(contains(out, "Try:" + newline + ...
                "  [t, acc, aux] = gracefoReading.readL1b(""<absolute path of an ACT1B file>"");" + newline + ...
                "  f = gracefoReading.poolFiles(""GRACEFO-L1B"", ""2020-01-01"", " + ...
                "'DataPool', ""<data folder>"", 'Pattern', ""ACT1B_*_C_04.txt"");" + newline + ...
                "  results = runTest_gracefoReading(""fast"");"), out);
            testCase.verifyFalse(contains(out, "readL1b('ACT1B"), ...
                'no bare file name: a relative path is refused');
        end

        function testDownloadFunctionsAreNamedNotCalled(testCase)
            out = testCase.report();
            for f = ["downloadL1b", "downloadL1a", "downloadItsg"]
                testCase.verifyTrue(contains(out, "  gracefoReading." + f + ...
                    "('DataPool', ""<data folder>"", 'DateRange', ...)"), f);
            end
            testCase.verifyTrue(contains(out, "which run only when you call them"), out);
        end
    end
end
