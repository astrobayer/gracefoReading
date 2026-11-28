classdef testPoolResolver < matlab.unittest.TestCase
%TESTPOOLRESOLVER  gracefoReading.dataPool resolves the pool in the astrobayer order.
%
%   DESCRIPTION
%     docs/DATA_POOL.md section 1 fixes one order for every toolbox:
%     the DataPool argument, the environment variable DATAPOOL, the
%     preference astrobayer/dataPool, then (for this toolbox, for 1.6.0
%     only) READING_DATA_POOL with a warning; otherwise an error with an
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
%       preference, the preference over READING_DATA_POOL
%     - READING_DATA_POOL is read, and warns legacyVariable
%     - no candidate: notSet; a deciding candidate that is no folder:
%       notFolder, and it is NOT passed over for a later candidate
%     - a relative pool comes back absolute; the source output names
%       the candidate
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
%   Toolbox:  gracefoReading v1.6.0
%   Created:  2026-11-28
%   Updated:  2026-11-28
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

        function testPreferenceBeforeLegacy(testCase)
            testCase.env("", testCase.poolC);
            testCase.pref(testCase.poolB);
            [p, s] = testCase.verifyWarningFree(@() gracefoReading.dataPool());
            testCase.verifyEqual(p, testCase.poolB);
            testCase.verifyEqual(s, "preference");
        end

        function testLegacyVariableWarns(testCase)
            testCase.env("", testCase.poolC);
            testCase.pref("");
            [p, s] = testCase.verifyWarning(@() gracefoReading.dataPool(), ...
                'gracefoReading:dataPool:legacyVariable');
            testCase.verifyEqual(p, testCase.poolC);
            testCase.verifyEqual(s, "READING_DATA_POOL");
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
