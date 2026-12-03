classdef testPoolResolver < matlab.unittest.TestCase
%TESTPOOLRESOLVER  gracefoReading.dataPool resolves the pool in the astrobayer order.
%
%   DESCRIPTION
%     docs/DATA_POOL.md section 1 fixes one order for every toolbox:
%     the DataPool argument, the environment variable DATAPOOL, the
%     preference astrobayer/dataPool; otherwise an error with an
%     identifier. Each point sets exactly the candidates it needs and
%     clears the others, so the result can only come from the one the
%     order says.
%
%     The environment variables are set through EnvironmentVariableFixture
%     and restored by it. The PREFERENCE is the user's own: every point
%     records whether astrobayer/dataPool exists and its value before it
%     runs and puts both back in a teardown, which runs also when the
%     point fails. A point removes or sets the preference only for its
%     own duration.
%
%     Run with:
%       results = runtests('testPoolResolver'); table(results)
%
%   COVERAGE
%     - the argument decides over DATAPOOL, DATAPOOL over the
%       preference
%     - READING_DATA_POOL, this toolbox's old name, is not read (2.1.0):
%       set alone it gives notSet, and it never changes the answer
%     - no candidate: notSet; a deciding candidate that is no folder:
%       notFolder, and it is NOT passed over for a later candidate
%     - a relative pool comes back absolute; the source output names
%       the candidate
%     - testRealDataFull.resolveFixture finds a Level-1B file inside its
%       day's archive as downloaded only (2.2.0), not in an unpacked day
%       folder, the old RawData/tests/realdata or at the root; the ITSG
%       file in its product folder, a kept .gz answering the plain name;
%       a bundled excerpt's name is never looked up
%
%   ACCURACY AND LIMITATIONS
%     - The preference file is written (and restored) by the points
%       that need a preference or its absence. A MATLAB that crashes
%       between a point and its teardown would leave the change behind;
%       the teardown is registered before the change is made.
%
%   EXAMPLE
%     results = runtests('testPoolResolver');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v2.5.2
%   Created:  2026-11-28
%   Updated:  2026-12-01
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties
        poolA string
        poolB string
        poolC string
    end

    methods (TestMethodSetup)
        function makeFolders(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            testCase.poolA = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.poolB = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.poolC = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
        end
    end

    methods (Access = private)
        function env(testCase, dataPool, legacy)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', dataPool));
            testCase.applyFixture(EnvironmentVariableFixture('READING_DATA_POOL', legacy));
        end

        function pref(testCase, value)
            % value "" removes the preference for this point
            had = ispref('astrobayer', 'dataPool');
            old = [];
            if had
                old = getpref('astrobayer', 'dataPool');
            end
            testCase.addTeardown(@() testPoolResolver.restorePref(had, old));
            if strlength(value) == 0
                if had
                    rmpref('astrobayer', 'dataPool');
                end
            else
                setpref('astrobayer', 'dataPool', char(value));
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
        function testArgumentDecides(testCase)
            testCase.env(testCase.poolB, testCase.poolC);
            [p, s] = gracefoReading.dataPool('DataPool', testCase.poolA);
            testCase.verifyEqual(p, testCase.poolA);
            testCase.verifyEqual(s, "argument");
        end

        function testDatapoolBeforePreference(testCase)
            testCase.env(testCase.poolA, testCase.poolC);
            testCase.pref(testCase.poolB);
            [p, s] = testCase.verifyWarningFree(@() gracefoReading.dataPool());
            testCase.verifyEqual(p, testCase.poolA);
            testCase.verifyEqual(s, "DATAPOOL");
        end

        function testPreferenceWhenNoDatapool(testCase)
            % READING_DATA_POOL is set too, and must not change the answer
            testCase.env("", testCase.poolC);
            testCase.pref(testCase.poolB);
            [p, s] = testCase.verifyWarningFree(@() gracefoReading.dataPool());
            testCase.verifyEqual(p, testCase.poolB);
            testCase.verifyEqual(s, "preference");
        end

        function testOldVariableIsNotRead(testCase)
            % 2.1.0: READING_DATA_POOL alone is no pool at all
            testCase.env("", testCase.poolC);
            testCase.pref("");
            testCase.verifyError(@() gracefoReading.dataPool(), ...
                'gracefoReading:dataPool:notSet');
            [p, s] = gracefoReading.internal.resolvePool("");
            testCase.verifyEqual([p, s], ["", ""]);
        end

        function testNothingSetIsAnError(testCase)
            testCase.env("", "");
            testCase.pref("");
            testCase.verifyError(@() gracefoReading.dataPool(), ...
                'gracefoReading:dataPool:notSet');
        end

        function testWrongCandidateIsNotPassedOver(testCase)
            missing = fullfile(testCase.poolA, "no such folder");
            testCase.env(missing, testCase.poolC);
            testCase.verifyError(@() gracefoReading.dataPool(), ...
                'gracefoReading:dataPool:notFolder');
            testCase.verifyError(@() gracefoReading.dataPool('DataPool', missing), ...
                'gracefoReading:dataPool:notFolder');
        end
    end

    methods (Test, TestTags = {'contract'})
        function testFixtureLookupPrefersProductFolder(testCase)
            % testRealDataFull.resolveFixture: a Level-1B file is a member
            % of its day's archive as downloaded, and only that (2.2.0);
            % an unpacked day folder, RawData/tests/realdata and the root
            % are not read; a bundled-only name never gets a candidate.
            testCase.env(testCase.poolA, "");
            name = "KBR1B_2020-01-01_Y_04.txt";
            year = fullfile(testCase.poolA, "GRACEFO", "L1B", "RL04", "2020");
            day = fullfile(year, "2020-01-01");
            old = fullfile(testCase.poolA, "RawData", "tests", "realdata");
            mkdir(day);
            mkdir(old);
            for f = [fullfile(day, name), fullfile(old, name), ...
                     fullfile(testCase.poolA, name), fullfile(day, "MAS1B_2020-01-01_C_04.txt")]
                fid = fopen(f, 'w');
                fprintf(fid, 'x');
                fclose(fid);
            end
            [f, where] = testRealDataFull.resolveFixture(name);
            testCase.verifyEqual([f, where], ["", ""], ...
                'unpacked copies (day folder, RawData, root) are not read');

            src = string(testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture).Folder);
            fid = fopen(fullfile(src, name), 'w');
            fprintf(fid, 'from the archive');
            fclose(fid);
            tar(fullfile(year, "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz"), ...
                cellstr(name), src);
            [f, where] = testRealDataFull.resolveFixture(name);
            testCase.verifyEqual(where, "archive");
            testCase.verifyTrue(startsWith(f, string(fullfile(testCase.poolA, ...
                "cache", "gracefoReading")) + filesep), f);
            testCase.verifyEqual(string(fileread(f)), "from the archive");
            testCase.verifyEqual(testRealDataFull.resolveFixture("MAS1B_2020-01-01_C_04.txt"), "", ...
                'a bundled excerpt is not shadowed by a full day');

            gz = "GRACEFO-1_kinematicOrbit_2020-01-01.txt";
            itsg = fullfile(testCase.poolA, "ITSG", "operational", "GRACEFO-1", ...
                "kinematicOrbit", "2020");
            mkdir(itsg);
            fid = fopen(fullfile(itsg, gz + ".gz"), 'w');
            fclose(fid);
            [f, where] = testRealDataFull.resolveFixture(gz);
            testCase.verifyEqual(f, string(fullfile(itsg, gz + ".gz")), ...
                'the kept .gz answers the plain name');
            testCase.verifyEqual(where, "product folder");
        end
    end

    methods (Test, TestTags = {'robustness'})
        function testRelativePoolBecomesAbsolute(testCase)
            import matlab.unittest.fixtures.CurrentFolderFixture
            testCase.applyFixture(CurrentFolderFixture(testCase.poolA));
            mkdir(fullfile(testCase.poolA, "sub"));
            p = gracefoReading.dataPool('DataPool', "sub");
            testCase.verifyEqual(p, string(fullfile(testCase.poolA, "sub")));
            p2 = gracefoReading.dataPool('DataPool', "./sub/../sub");
            testCase.verifyEqual(p2, p, '"." and ".." are folded away');
        end
    end
end
