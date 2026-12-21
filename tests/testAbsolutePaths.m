classdef testAbsolutePaths < matlab.unittest.TestCase
%TESTABSOLUTEPATHS  Every function takes absolute paths and looks no folder up.
%
%   DESCRIPTION
%     docs/DATA_POOL.md section 1 (revised 2026-12-11, toolbox 4.0.0):
%     no function of gracefoReading resolves a file or a folder against
%     the current folder, an environment variable or a preference. The
%     rule has one implementation, the argument validator
%     gracefoReading.internal.mustBeAbsolutePath, and this suite checks
%     the validator itself and that every public function which takes
%     a file or a folder applies it.
%
%     For the second part the current folder is made the folder of the
%     committed excerpts (CurrentFolderFixture), so that every bare
%     name used here DOES exist relative to it: a function that still
%     resolved against the current folder would read the file and the
%     point would fail. The same file by absolute path must be read.
%
%     Run with:
%       results = runtests('testAbsolutePaths'); table(results)
%
%   COVERAGE
%     - the validator: absolute paths of this platform pass (drive
%       root and UNC on Windows, "/" elsewhere), also as char, cellstr
%       and array; relative names, "", "." and "~" are refused with
%       gracefoReading:path:notAbsolute; an empty array passes
%     - readL1b, readL1bMulti, readItsgProduct, readItsgProductMulti,
%       readEventList, readGroopsInstrument read a BARE file name which()
%       finds on the MATLAB path (here the current folder) exactly as
%       its absolute path (since 4.1.0, the owner's amendment of
%       2026-12-11), and refuse a name with a folder part or one
%       nowhere on the path (gracefoReading.internal.mustBeFilePath)
%     - writeGroopsInstrument, findL1bFiles, findItsgFiles refuse a
%       relative name: a file to write and a folder stay absolute
%     - 'CacheDir' of readL1b and readL1bMulti must be absolute
%     - no package function reads an environment variable or a
%       preference, except the optional helper's resolver
%       (+internal/resolvePool.m), checked on the source text
%
%   ACCURACY AND LIMITATIONS
%     - poolFiles, verifyDataPool and the download functions have their
%       own points (testPoolFiles/testDataPoolIsRequiredAndAbsolute,
%       testDataPool/testFolderIsRequiredAndAbsolute,
%       testDownloadL1 and testDownloadItsg).
%     - The source check finds getenv, getpref and ispref as words in
%       code lines; a call built at run time (feval of a text) would
%       escape it.
%
%   EXAMPLE
%     results = runtests('testAbsolutePaths');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v6.1.0
%   Created:  2026-12-11
%   Updated:  2026-12-11 (bare file names on the path, 4.1.0)
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Fable 5.2, 2026-12-11)

    properties (Constant)
        ID = 'gracefoReading:path:notAbsolute'
    end

    properties
        codeDir string
        dataDir string
        workDir string
    end

    methods (TestClassSetup)
        function addToPath(testCase)
            here = fileparts(mfilename('fullpath'));
            testCase.codeDir = string(fileparts(here));
            testCase.dataDir = string(fullfile(here, 'data', 'realdata'));
            if ~any(strcmp(strsplit(path, pathsep), testCase.codeDir))
                addpath(testCase.codeDir);
                testCase.addTeardown(@() rmpath(testCase.codeDir));
            end
        end
    end

    methods (TestMethodSetup)
        function standInTheData(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            import matlab.unittest.fixtures.CurrentFolderFixture
            testCase.workDir = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.applyFixture(CurrentFolderFixture(testCase.dataDir));
        end
    end

    methods (Test, TestTags = {'contract'})
        function testValidatorAcceptsAbsolute(testCase)
            v = @gracefoReading.internal.mustBeAbsolutePath;
            testCase.verifyWarningFree(@() v(testCase.dataDir));
            testCase.verifyWarningFree(@() v(char(testCase.dataDir)));
            testCase.verifyWarningFree(@() v(fullfile(testCase.dataDir, ["a.txt"; "b.txt"])));
            testCase.verifyWarningFree(@() v(cellstr(fullfile(testCase.dataDir, "a.txt"))));
            testCase.verifyWarningFree(@() v(fullfile(testCase.dataDir, "..", "x")));
            testCase.verifyWarningFree(@() v(strings(0, 1)));
            if ispc
                testCase.verifyWarningFree(@() v(["C:\data", "c:/data", "\\server\share\x", ...
                    "//server/share/x"]));
            else
                testCase.verifyWarningFree(@() v("/data/x"));
            end
        end

        function testValidatorRefusesRelative(testCase)
            v = @gracefoReading.internal.mustBeAbsolutePath;
            bad = ["ACT1B_2020-01-01_C_04.txt", "", ".", "..", "sub/a.txt", ...
                   "./a.txt", "~/a.txt"];
            if ispc
                bad = [bad, "\data", "C:data", "sub\a.txt"];
            else
                bad = [bad, "C:\data"];
            end
            for b = bad
                testCase.verifyError(@() v(b), testCase.ID, b);
            end
            % one relative element among absolute ones is enough
            testCase.verifyError(@() v([testCase.dataDir, "a.txt"]), testCase.ID);
            try
                v("a.txt");
            catch err
                testCase.verifyTrue(contains(err.message, '"a.txt"'), ...
                    'the message names the offending path');
            end
        end

        function testReadersTakeBareNamesOnThePath(testCase)
            % every name exists in the current folder (method setup), so
            % which() finds it: since 4.1.0 a BARE file name on the MATLAB
            % path is read, from the full path which() names, and gives
            % exactly what the absolute path gives
            l1b = "ACT1B_2020-01-01_C_04.txt";
            itsg = "GRACEFO-1_kinematicOrbit_2020-01-01.txt";
            soe = "TN-01_SOE.txt";
            for n = [l1b, itsg, soe]
                testCase.assertTrue(isfile(n), n + " is not in the current folder");
            end
            abs = @(n) fullfile(testCase.dataDir, n);
            testCase.verifyEqual(gracefoReading.readL1b(l1b), gracefoReading.readL1b(abs(l1b)));
            testCase.verifyEqual(gracefoReading.readL1bMulti(l1b), ...
                gracefoReading.readL1bMulti(abs(l1b)));
            testCase.verifyEqual(gracefoReading.readL1bMulti([abs(l1b), l1b]), ...
                gracefoReading.readL1bMulti([abs(l1b), abs(l1b)]));
            testCase.verifyEqual(gracefoReading.readItsgProduct(itsg), ...
                gracefoReading.readItsgProduct(abs(itsg)));
            testCase.verifyEqual(gracefoReading.readItsgProductMulti(itsg), ...
                gracefoReading.readItsgProductMulti(abs(itsg)));
            testCase.verifyEqual(gracefoReading.readEventList(soe), ...
                gracefoReading.readEventList(abs(soe)));
            testCase.verifyEqual(gracefoReading.readGroopsInstrument(itsg), ...
                gracefoReading.readGroopsInstrument(abs(itsg)));
            % the full path is the one which() names
            testCase.verifyEqual(gracefoReading.internal.resolveFilePath(l1b), ...
                string(which(l1b)));
        end

        function testReadersRefuseOtherRelativeNames(testCase)
            % a name with a folder part, and a bare name nowhere on the
            % path, are refused - also when the current folder holds it
            l1b = "ACT1B_2020-01-01_C_04.txt";
            soe = "TN-01_SOE.txt";
            for n = ["./" + l1b, "../realdata/" + l1b, "zz_no_such_ACT1B.txt", ""]
                testCase.verifyError(@() gracefoReading.readL1b(n), testCase.ID, n);
                testCase.verifyError(@() gracefoReading.readL1bMulti(n), testCase.ID, n);
            end
            testCase.verifyError(@() gracefoReading.readEventList("./" + soe), testCase.ID);
            testCase.verifyError(@() gracefoReading.readItsgProduct( ...
                "zz_no_such_kinematicOrbit.txt"), testCase.ID);
            v = @gracefoReading.internal.mustBeFilePath;
            bad = ["./a.txt", "sub/a.txt", "~/a.txt", "", ".", "..", "zz_no_such.txt"];
            if ispc, bad = [bad, "C:a.txt", "sub\a.txt", "\a.txt"]; end
            for b = bad
                testCase.verifyError(@() v(b), testCase.ID, b);
            end
            % an absolute name must exist where the reader asks for it
            testCase.verifyError(@() v(fullfile(testCase.dataDir, "zz.txt"), "exist"), ...
                'MATLAB:validators:mustBeFile');
            testCase.verifyWarningFree(@() v(fullfile(testCase.dataDir, "zz.txt")));
        end

        function testWriterAndFindersRefuseRelativeNames(testCase)
            t = [58849 0; 58849 1];
            testCase.verifyError(@() gracefoReading.writeGroopsInstrument( ...
                "out.txt", t, [1; 2]), testCase.ID);
            testCase.verifyFalse(isfile(fullfile(testCase.dataDir, "out.txt")), ...
                'nothing is written into the current folder');
            out = fullfile(testCase.workDir, "out.txt");
            gracefoReading.writeGroopsInstrument(out, t, [1; 2]);
            testCase.verifyTrue(isfile(out));

            testCase.verifyError(@() gracefoReading.findL1bFiles(".", "ACT1B"), testCase.ID);
            testCase.verifyError(@() gracefoReading.findItsgFiles(".", "kinematicOrbit"), ...
                testCase.ID);
            f = gracefoReading.findL1bFiles(testCase.dataDir, "ACT1B", 'Recursive', false);
            testCase.verifyNotEmpty(f);
            f = gracefoReading.findItsgFiles(testCase.dataDir, "kinematicOrbit", ...
                'Recursive', false);
            testCase.verifyNotEmpty(f);
        end

        function testCacheDirMustBeAbsolute(testCase)
            f = fullfile(testCase.dataDir, "MAS1B_2020-01-01_C_04.txt");
            testCase.verifyError(@() gracefoReading.readL1b(f, 'CacheDir', "l1bcache"), ...
                testCase.ID);
            testCase.verifyError(@() gracefoReading.readL1bMulti(f, 'CacheDir', "l1bcache"), ...
                testCase.ID);
            testCase.verifyFalse(isfolder(fullfile(testCase.dataDir, "l1bcache")), ...
                'no cache folder is created in the current folder');
            cache = fullfile(testCase.workDir, "l1bcache");
            t1 = gracefoReading.readL1b(f, 'CacheDir', cache);
            t2 = gracefoReading.readL1b(f, 'CacheDir', cache);
            testCase.verifyEqual(t2, t1);
        end

        function testNoFunctionLooksAFolderUp(testCase)
            % getenv / getpref / ispref in code lines of the package:
            % only the optional helper's resolver may read the environment
            files = dir(fullfile(testCase.codeDir, '+gracefoReading', '**', '*.m'));
            testCase.assertNotEmpty(files);
            allowed = string(fullfile('+internal', 'resolvePool.m'));
            for k = 1:numel(files)
                file = string(fullfile(files(k).folder, files(k).name));
                lines = splitlines(string(fileread(file)));
                code = lines(~startsWith(strtrim(lines), "%"));
                code = regexprep(code, '%.*$', '');
                hit = ~cellfun(@isempty, regexp(cellstr(code), ...
                    '\<(getenv|getpref|ispref|setpref|setenv)\>', 'once'));
                if endsWith(file, allowed)
                    testCase.verifyTrue(any(contains(code(hit), "getenv('DATAPOOL')")), ...
                        'the resolver reads DATAPOOL');
                    testCase.verifyFalse(any(contains(code, "pref")), ...
                        'the resolver reads no preference');
                    continue
                end
                testCase.verifyFalse(any(hit), sprintf( ...
                    '%s reads the environment or a preference: %s', file, ...
                    strjoin(strtrim(code(hit)), ' | ')));
            end
        end
    end
end
