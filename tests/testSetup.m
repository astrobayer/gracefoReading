classdef testSetup < matlab.unittest.TestCase
%TESTSETUP  setupGraceFOReading's 'Save' option, against a stub savepath.
%
%   DESCRIPTION
%     setupGraceFOReading adds the toolbox root to the path and, unless
%     'Save' is false, calls savepath. A test must never write the
%     user's real pathdef.m, so every point here runs with a STUB
%     savepath first on the path: a function file in a temporary folder
%     that counts its calls and returns the status (or raises the
%     error) the test asks for, through application data. A fatal
%     assertion in the class setup checks that which('savepath') IS the
%     stub before any point runs, so a stub that does not shadow the
%     real savepath stops the class instead of saving the path.
%
%     Each point restores the path it found (path(), which never
%     writes pathdef.m), so setupGraceFOReading's addpath does not leak
%     into the suites that follow.
%
%     Run with:
%       results = runtests('testSetup'); table(results)
%
%   COVERAGE
%     - Save = false never calls savepath
%     - the default (no 'Save' given) calls savepath exactly once; the
%       data steps are off in every point here (testSetupData)
%     - a nonzero savepath status warns gracefoReading:setup:savepath,
%       does not error, and leaves the toolbox on the path
%     - a savepath that raises is reported by the same warning
%     - a non-scalar Save, a Save that is not convertible to logical
%       and an unknown option name are refused by the arguments block,
%       each with its documented identifier, before savepath is reached
%
%   ACCURACY AND LIMITATIONS
%     - The real savepath is never called, so whether it can write
%       pathdef.m on this machine is not tested; that is MATLAB's
%       behaviour, and the warning path is what this toolbox owns.
%     - builddocsearchdb runs for real in every call (it writes the
%       ignored html/helpsearch-v4_en index), which is what makes these
%       points take seconds rather than milliseconds.
%
%   EXAMPLE
%     results = runtests('testSetup');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v1.6.0
%   Created:  2026-11-28
%   Updated:  2026-11-28
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties (Constant)
        KEY = 'gracefoReadingTestSavepathStub'
    end

    properties
        stubFile string
    end

    methods (TestClassSetup)
        function installStub(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            import matlab.unittest.fixtures.PathFixture
            tmp = testCase.applyFixture(TemporaryFolderFixture);
            testCase.stubFile = string(fullfile(tmp.Folder, 'savepath.m'));
            fid = fopen(testCase.stubFile, 'w');
            testCase.fatalAssertGreaterThan(fid, 0, 'cannot write the stub');
            fprintf(fid, '%s\n', ...
                'function status = savepath(varargin)', ...
                '% test stub (tests/testSetup.m): never writes pathdef.m', ...
                ['s = getappdata(0, ''' testSetup.KEY ''');'], ...
                's.calls = s.calls + 1;', ...
                ['setappdata(0, ''' testSetup.KEY ''', s);'], ...
                'if s.raise', ...
                '    error(''gracefoReading:testSetup:stubRaised'', ''stub raised'');', ...
                'end', ...
                'status = s.status;', ...
                'end');
            fclose(fid);
            testCase.applyFixture(PathFixture(tmp.Folder));
            % The guard: no point may run unless savepath is the stub.
            testCase.fatalAssertEqual(string(which('savepath')), ...
                testCase.stubFile, ...
                'savepath does not resolve to the stub; refusing to run.');
            testCase.addTeardown(@() rmappdata(0, testSetup.KEY));
        end
    end

    methods (TestMethodSetup)
        function resetStubAndPath(testCase)
            testCase.arm(0, false);
            p = path;
            testCase.addTeardown(@() path(p));
        end
    end

    methods (Access = private)
        function arm(~, status, raise)
            setappdata(0, testSetup.KEY, ...
                struct('calls', 0, 'status', status, 'raise', raise));
        end

        function n = calls(~)
            s = getappdata(0, testSetup.KEY);
            n = s.calls;
        end

        function callSetup(testCase, varargin)
            % Confirmation output is captured so the log stays readable.
            % The stub guard is re-checked: a point's own path changes
            % must not have un-shadowed it.
            % The data steps are switched off here (testSetupData owns
            % them): these points are about 'Save' alone and must never
            % reach a download, whatever pool the machine has.
            testCase.fatalAssertEqual(string(which('savepath')), testCase.stubFile);
            args = [varargin, {'TestData', false, 'Fetch', "none"}]; %#ok<NASGU>
            evalc('setupGraceFOReading(args{:})');
        end
    end

    methods (Test, TestTags = {'contract'})
        function testSaveFalseDoesNotSave(testCase)
            testCase.callSetup('Save', false);
            testCase.verifyEqual(testCase.calls(), 0);
            testCase.verifyNotEmpty(which('gracefoReading.version'));
        end

        function testDefaultSavesOnce(testCase)
            testCase.callSetup();
            testCase.verifyEqual(testCase.calls(), 1, ...
                'Save defaults to true: savepath is called exactly once.');
        end

        function testSavepathFailureWarns(testCase)
            testCase.arm(1, false);
            testCase.verifyWarning(@() testCase.callSetup('Save', true), ...
                'gracefoReading:setup:savepath');
            testCase.verifyEqual(testCase.calls(), 1);
            testCase.verifyNotEmpty(which('gracefoReading.version'), ...
                'the toolbox stays on the path when saving fails');
        end

        function testSavepathErrorWarns(testCase)
            testCase.arm(0, true);
            testCase.verifyWarning(@() testCase.callSetup(), ...
                'gracefoReading:setup:savepath');
            testCase.verifyEqual(testCase.calls(), 1);
        end

        function testSaveMustBeScalar(testCase)
            testCase.verifyError(@() setupGraceFOReading('Save', [true false]), ...
                'MATLAB:validation:IncompatibleSize');
            testCase.verifyEqual(testCase.calls(), 0);
        end

        function testInvalidOptionsRefused(testCase)
            testCase.verifyError(@() setupGraceFOReading('Save', "yes"), ...
                'MATLAB:validation:UnableToConvert');
            testCase.verifyError(@() setupGraceFOReading('Saev', true), ...
                'MATLAB:TooManyInputs');
            testCase.verifyEqual(testCase.calls(), 0);
        end
    end
end
