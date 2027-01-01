classdef testPoolFiles < matlab.unittest.TestCase
%TESTPOOLFILES  gracefoReading.poolFiles reads the pool's archives as downloaded.
%
%   DESCRIPTION
%     docs/DATA_POOL.md section 2 (revised 2026-12-01): every file of the
%     pool stays as it was downloaded, and the readers open the archives
%     themselves. This suite builds a tiny pool in a temporary folder:
%     the archives are made here with tar and zip from the excerpts
%     committed in tests/data/realdata, under the upstream names and in the
%     folders of section 6, and gracefoReading.poolFiles,
%     gracefoReading.findL1bFiles and the cache behind them are checked
%     against it. The pool is passed as DataPool (or set through
%     DATAPOOL for findL1bFiles), so the user's pool is never touched.
%
%     Run with:
%       results = runtests('testPoolFiles'); table(results)
%
%   COVERAGE
%     - a GRACE-FO Level-1B day spread over its noLRI and LRI archives:
%       the members found by name, recursively, in
%       <pool>/cache/gracefoReading/<archive path>/, sorted, and read by
%       readL1b; the product folder holds only the archives afterwards
%     - the cache is reused while the archive is unchanged and
%       extracted again when it changes
%     - Missing: no archive of a day, and no match while one of the
%       day's archives is absent; no error when the absent archive
%       cannot matter
%     - a corrupt archive is refused (unreadableArchive) naming it, and
%       leaves no cache behind
%     - AEI LRI1B v54: the month's tgz in its year folder, members found
%       by "LRI1B_*" below a folder of the archive, filtered by the day
%     - day inputs: datetime, "yyyy-mm-dd", vectors, repeats; badDay and
%       an unknown product refused
%     - findL1bFiles on a folder of archives: members found, archives
%       outside 'DateRange' not opened
%     - concurrent callers (2.3.1, lgdToolbox F423): a half-written cache
%       folder is replaced, nothing is left beside the cache folder, and
%       eight process workers opening one archive of a fresh cache at once
%       each get every member and see no warning (skipped, with the
%       reason, where no parallel pool can be started)
%
%   ACCURACY AND LIMITATIONS
%     - The real archives could not be inspected from where this suite
%       was written; their internal folders are not assumed, and the
%       fixtures put members both at the top and in a sub-folder.
%     - The tempdir fallback for a pool that cannot be written is not
%       exercised: making a folder unwritable is not portable across
%       the runners.
%
%   EXAMPLE
%     results = runtests('testPoolFiles');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v6.2.0
%   Created:  2026-12-01
%   Updated:  2026-12-02
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties
        pool string
        realdata string
        year string
    end

    methods (TestClassSetup)
        function addToPath(testCase)
            here = fileparts(mfilename('fullpath'));
            codeDir = fileparts(here);
            testCase.realdata = string(fullfile(here, 'data', 'realdata'));
            if ~any(strcmp(strsplit(path, pathsep), codeDir))
                addpath(codeDir);
                testCase.addTeardown(@() rmpath(codeDir));
            end
        end
    end

    methods (TestMethodSetup)
        function makePool(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            testCase.pool = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.year = string(fullfile(testCase.pool, "GRACEFO", "L1B", "RL04", "2020"));
            mkdir(testCase.year);
        end
    end

    methods (Access = private)
        function a = makeArchive(testCase, archive, members)
            % members: [N x 2] string, name inside the archive and the
            % committed excerpt (or "text:<content>") it is made from.
            import matlab.unittest.fixtures.TemporaryFolderFixture
            src = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            for k = 1:size(members, 1)
                to = fullfile(src, replace(members(k, 1), "/", filesep));
                if ~isfolder(fileparts(to))
                    mkdir(fileparts(to));
                end
                if startsWith(members(k, 2), "text:")
                    fid = fopen(to, 'w');
                    fwrite(fid, char(extractAfter(members(k, 2), "text:")), 'char');
                    fclose(fid);
                else
                    copyfile(fullfile(testCase.realdata, members(k, 2)), to);
                end
            end
            a = string(archive);
            if ~isfolder(fileparts(a))
                mkdir(fileparts(a));
            end
            if endsWith(a, ".zip")
                zip(a, cellstr(members(:, 1)), src);
            else
                tar(a, cellstr(members(:, 1)), src);
            end
        end

        function makeL1bDay(testCase)
            testCase.makeArchive(fullfile(testCase.year, ...
                "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz"), [
                "ACT1B_2020-01-01_C_04.txt", "ACT1B_2020-01-01_C_04.txt"
                "GNV1B_2020-01-01_C_04.txt", "GNV1B_2020-01-01_C_04.txt"]);
            testCase.makeArchive(fullfile(testCase.year, ...
                "gracefo_1B_2020-01-01_RL04.ascii.LRI.tgz"), [
                "LRI/LRI1B_2020-01-01_Y_04.txt", "LRI1B_2020-01-01_Y_04.txt"]);
        end

        function p = cached(testCase)
            % the products in the day's two cache folders
            d = dir(fullfile(testCase.pool, "cache", "**", "*.txt"));
            n = string({d.name});
            p = unique(extractBefore(n(~startsWith(n, ".")), "_"));
        end

        function f = files(testCase, product, day, varargin)
            f = gracefoReading.poolFiles(product, day, 'DataPool', testCase.pool, varargin{:});
        end
    end

    methods (Test, TestTags = {'contract'})
        function testDayIsTakenFromItsArchives(testCase)
            testCase.makeL1bDay();
            f = testCase.files("GRACEFO-L1B", "2020-01-01", 'Pattern', "*1B_*");
            names = regexprep(f, '^.*[\\/]', '');
            testCase.verifyEqual(sort(names), [
                "ACT1B_2020-01-01_C_04.txt"; "GNV1B_2020-01-01_C_04.txt"; ...
                "LRI1B_2020-01-01_Y_04.txt"], 'the members of both archives');
            testCase.verifyEqual(f, sort(f), 'sorted');
            cache = string(fullfile(testCase.pool, "cache", "gracefoReading", ...
                "GRACEFO", "L1B", "RL04", "2020"));
            testCase.verifyTrue(any(f == string(fullfile(cache, ...
                "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz", "ACT1B_2020-01-01_C_04.txt"))), ...
                'extracted below <pool>/cache/gracefoReading/<archive path>/');
            testCase.verifyTrue(any(f == string(fullfile(cache, ...
                "gracefo_1B_2020-01-01_RL04.ascii.LRI.tgz", "LRI", ...
                "LRI1B_2020-01-01_Y_04.txt"))), 'found below a folder of the archive');

            act = f(endsWith(f, "ACT1B_2020-01-01_C_04.txt"));
            [t, ~, aux] = gracefoReading.readL1b(act);
            testCase.verifySize(t, [120, 2]);
            testCase.verifyEqual(aux.product, 'ACT1B');

            one = testCase.files("GRACEFO-L1B", datetime(2020, 1, 1, 13, 0, 0), ...
                'Pattern', "ACT1B_*_C_04.txt");
            testCase.verifyEqual(one, act);

            left = dir(testCase.year);
            testCase.verifyEqual(sort(string({left(~[left.isdir]).name}')), [
                "gracefo_1B_2020-01-01_RL04.ascii.LRI.tgz"
                "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz"], ...
                'nothing is written into the product folder');
            testCase.verifyEmpty(left([left.isdir] & ~ismember({left.name}, {'.', '..'})));
        end

        function testMissingArchivesAreNamed(testCase)
            try
                testCase.files("GRACEFO-L1B", "2020-01-02");
                testCase.verifyFail('no archive of the day must raise Missing');
            catch err
                testCase.verifyEqual(err.identifier, 'gracefoReading:poolFiles:missingArchive');
                for set = ["noLRI", "LRI", "ACX", "ACX2"]
                    testCase.verifyTrue(contains(err.message, ...
                        "gracefo_1B_2020-01-02_RL04.ascii." + set + ".tgz"), err.message);
                end
            end

            % only noLRI: a file it holds needs nothing else ...
            testCase.makeArchive(fullfile(testCase.year, ...
                "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz"), ...
                ["ACT1B_2020-01-01_C_04.txt", "ACT1B_2020-01-01_C_04.txt"]);
            testCase.verifyNumElements(testCase.files("GRACEFO-L1B", "2020-01-01", ...
                'Pattern', "ACT1B_*"), 1);
            % ... one it does not hold may be in an absent archive
            try
                testCase.files("GRACEFO-L1B", "2020-01-01", 'Pattern', "LRI1B_*");
                testCase.verifyFail('a match missing while an archive is absent is Missing');
            catch err
                testCase.verifyEqual(err.identifier, 'gracefoReading:poolFiles:missingArchive');
                testCase.verifyTrue(contains(err.message, "ascii.LRI.tgz"), err.message);
                testCase.verifyTrue(contains(err.message, "ascii.ACX.tgz"), err.message);
                testCase.verifyTrue(contains(err.message, "ascii.ACX2.tgz"), err.message);
                testCase.verifyFalse(contains(err.message, "ascii.noLRI.tgz"), err.message);
            end
            % an unpacked day folder is not read (no fallback)
            mkdir(fullfile(testCase.year, "2020-01-03"));
            copyfile(fullfile(testCase.realdata, "ACT1B_2020-01-01_C_04.txt"), ...
                fullfile(testCase.year, "2020-01-03", "ACT1B_2020-01-03_C_04.txt"));
            testCase.verifyError(@() testCase.files("GRACEFO-L1B", "2020-01-03"), ...
                'gracefoReading:poolFiles:missingArchive');
        end

        function testAeiV54MonthArchive(testCase)
            v54 = fullfile(testCase.pool, "GRACEFO", "LRI1B", "AEI_v54", "2020");
            testCase.makeArchive(fullfile(v54, "2020-month01_RL54_Level1B.tgz"), [
                "2020-01/LRI1B_2020-01-01_Y_04.txt", "LRI1B_2020-01-01_Y_04.txt"
                "2020-01/LRI1B_2020-01-02_Y_04.txt", "LRI1B_2020-01-01_Y_04.txt"
                "2020-01/README.txt", "text:not a product"]);
            f = testCase.files("AEI-LRI1B", datetime(2020, 1, 2), 'Pattern', "LRI1B_*");
            testCase.verifyNumElements(f, 1, 'the day, not the whole month');
            testCase.verifyTrue(endsWith(f, "LRI1B_2020-01-02_Y_04.txt"));
            testCase.verifyTrue(startsWith(f, string(fullfile(testCase.pool, "cache", ...
                "gracefoReading", "GRACEFO", "LRI1B", "AEI_v54", "2020", ...
                "2020-month01_RL54_Level1B.tgz")) + filesep));
            both = testCase.files("AEI-LRI1B", ["2020-01-02", "2020-01-01", "2020-01-02"], ...
                'Pattern', "LRI1B_*");
            testCase.verifyNumElements(both, 2, 'repeated days count once');
            testCase.verifyTrue(issorted(both));
            testCase.verifyError(@() testCase.files("AEI-LRI1B", "2020-02-01"), ...
                'gracefoReading:poolFiles:missingArchive');
        end

        function testFindL1bFilesOpensArchives(testCase)
            testCase.makeL1bDay();
            testCase.makeArchive(fullfile(testCase.year, ...
                "gracefo_1B_2020-01-05_RL04.ascii.noLRI.tgz"), ...
                ["ACT1B_2020-01-05_C_04.txt", "ACT1B_2020-01-01_C_04.txt"]);

            [f, rep] = gracefoReading.findL1bFiles(testCase.year, "ACT1B", ...
                'DataPool', testCase.pool, ...
                'Satellite', "C", 'DateRange', [datetime(2020,1,1) datetime(2020,1,2)]);
            testCase.verifyTrue(startsWith(f, string(fullfile(testCase.pool, "cache", ...
                "gracefoReading")) + filesep), 'extracted into the cache of ''DataPool''');
            testCase.verifyNumElements(f, 1);
            testCase.verifyEqual(rep.dates, datetime(2020,1,1));
            testCase.verifyFalse(isfolder(fullfile(testCase.pool, "cache", "gracefoReading", ...
                "GRACEFO", "L1B", "RL04", "2020", "gracefo_1B_2020-01-05_RL04.ascii.noLRI.tgz")), ...
                'an archive outside DateRange is not opened');

            [f, rep] = gracefoReading.findL1bFiles(testCase.pool, "ACT1B", ...
                'DataPool', testCase.pool, 'Satellite', "C");
            testCase.verifyNumElements(f, 2, 'the cache is not searched a second time');
            testCase.verifyEqual(rep.missingDates, datetime(2020,1,2) + caldays(0:2)');
            [t, ~, aux] = gracefoReading.readL1bMulti(f(1));
            testCase.verifySize(t, [120, 2]);
            testCase.verifyEqual(aux.recordsPerFile, 120);
        end

        function testDataPoolIsRequiredAndAbsolute(testCase)
            % 4.0.0: the pool is not looked up. DATAPOOL names it here
            % and is not read.
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            import matlab.unittest.fixtures.CurrentFolderFixture
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', testCase.pool));
            testCase.makeL1bDay();
            testCase.verifyError(@() gracefoReading.poolFiles("GRACEFO-L1B", "2020-01-01"), ...
                'gracefoReading:poolFiles:dataPoolRequired');
            testCase.applyFixture(CurrentFolderFixture(fileparts(testCase.pool)));
            [~, leaf, ext] = fileparts(testCase.pool);
            testCase.verifyError(@() gracefoReading.poolFiles("GRACEFO-L1B", "2020-01-01", ...
                'DataPool', string(leaf) + ext), 'gracefoReading:path:notAbsolute');
            % the helper is the explicit way to use DATAPOOL
            f = gracefoReading.poolFiles("GRACEFO-L1B", "2020-01-01", ...
                'DataPool', gracefoReading.dataPool(), 'Pattern', "ACT1B_*");
            testCase.verifyNumElements(f, 1);
        end

        function testFindL1bFilesWithoutDataPoolUsesTempdir(testCase)
            % Without 'DataPool' the archives are extracted below
            % tempdir, although DATAPOOL names the pool (4.0.0); nothing
            % is written into the folder that is searched.
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', testCase.pool));
            testCase.makeL1bDay();
            f = gracefoReading.findL1bFiles(testCase.year, "ACT1B", 'Satellite', "C");
            testCase.verifyNumElements(f, 1);
            testCase.verifyTrue(startsWith(f, string(fullfile(tempdir, ...
                "astrobayer-cache", "gracefoReading"))), f);
            testCase.verifyFalse(isfolder(fullfile(testCase.pool, "cache")), ...
                'no cache below the pool without ''DataPool''');
            import matlab.unittest.fixtures.CurrentFolderFixture
            testCase.applyFixture(CurrentFolderFixture(fileparts(testCase.pool)));
            [~, leaf, ext] = fileparts(testCase.pool);
            testCase.verifyError(@() gracefoReading.findL1bFiles(string(leaf) + ext, "ACT1B"), ...
                'gracefoReading:path:notAbsolute');
        end
    end

    methods (Test, TestTags = {'robustness'})
        function testHalfWrittenExtractionIsReplaced(testCase)
            % A cache folder without a marker (a caller killed mid-way, or
            % another caller's work in 2.3.0) is not trusted: it is replaced.
            testCase.makeL1bDay();
            cached = fullfile(testCase.pool, "cache", "gracefoReading", "GRACEFO", "L1B", ...
                "RL04", "2020", "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz");
            mkdir(cached);
            fid = fopen(fullfile(cached, "ACT1B_2020-01-01_C_04.txt"), 'w');
            fwrite(fid, 'half written', 'char');
            fclose(fid);
            f = testCase.files("GRACEFO-L1B", "2020-01-01", 'Pattern', "ACT1B_*");
            testCase.verifyNumElements(f, 1);
            testCase.verifyNotEqual(string(fileread(f)), "half written", ...
                'the unmarked folder was used instead of being replaced');
            testCase.verifyTrue(isfile(fullfile(cached, ...
                ".gracefoReading-extracted.txt")));
        end

        function testNothingIsLeftBesideTheCache(testCase)
            % The private extraction, the folder moved aside and the write
            % probe all go: the year folder of the cache holds the two
            % installed extractions and nothing else.
            testCase.makeL1bDay();
            testCase.files("GRACEFO-L1B", "2020-01-01");
            yearCache = fullfile(testCase.pool, "cache", "gracefoReading", "GRACEFO", "L1B", ...
                "RL04", "2020");
            d = dir(yearCache);
            names = sort(string({d(~ismember({d.name}, {'.', '..'})).name}));
            testCase.verifyEqual(names, ["gracefo_1B_2020-01-01_RL04.ascii.LRI.tgz", ...
                "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz"]);
        end

        function testConcurrentCallersSeeNoWarning(testCase)
            % lgdToolbox F423: parallel workers that open the same archive of
            % a fresh cache at once each extract privately; the first to finish
            % installs. Every worker gets the day's three members and no warning; 2.3.0
            % gave OverwriteOpenFile on every worker (HANDOVER, 2026-12-02).
            testCase.assumeTrue(exist('parpool', 'file') == 2 && canUseParallelPool, ...
                'no parallel pool can be started here (Parallel Computing Toolbox)');
            testCase.makeL1bDay();
            pool = gcp('nocreate');
            if isempty(pool)
                pool = parpool('Processes', 4);
                testCase.addTeardown(@() delete(pool));
            end
            codeDir = fileparts(fileparts(mfilename('fullpath')));
            dataPool = testCase.pool;
            out = strings(1, 8);
            parfor k = 1:8
                addpath(codeDir); %#ok<PFBNS>
                warning('on', 'all');
                lastwarn('');
                msg = "ok";
                try
                    f = gracefoReading.poolFiles("GRACEFO-L1B", "2020-01-01", ...
                        'DataPool', dataPool);
                    if numel(f) ~= 3
                        msg = "members " + numel(f);
                    end
                catch err
                    msg = string(err.identifier);
                end
                [~, wid] = lastwarn;
                out(k) = msg + "|" + string(wid);
            end
            testCase.verifyEqual(out, repmat("ok|", 1, 8));
        end
        function testCacheIsReusedUntilTheArchiveChanges(testCase)
            testCase.makeL1bDay();
            f = testCase.files("GRACEFO-L1B", "2020-01-01", 'Pattern', "ACT1B_*");
            folder = fileparts(f);
            sentinel = fullfile(folder, "sentinel.txt");
            fid = fopen(sentinel, 'w');
            fclose(fid);
            testCase.files("GRACEFO-L1B", "2020-01-01", 'Pattern', "ACT1B_*");
            testCase.verifyTrue(isfile(sentinel), 'an unchanged archive is not extracted again');

            % a different archive under the same name (other size)
            testCase.makeArchive(fullfile(testCase.year, ...
                "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz"), [
                "ACT1B_2020-01-01_C_04.txt", "ACT1B_2020-01-01_C_04.txt"
                "SCA1B_2020-01-01_C_04.txt", "SCA1B_2020-01-01_C_04.txt"]);
            f2 = testCase.files("GRACEFO-L1B", "2020-01-01", 'Pattern', "SCA1B_*");
            testCase.verifyNumElements(f2, 1, 'the new member is there');
            testCase.verifyFalse(isfile(sentinel), 'the old extraction was replaced');
            testCase.verifyFalse(isfile(fullfile(folder, "GNV1B_2020-01-01_C_04.txt")), ...
                'no member of the old archive survives');
        end

        function testOnlyWhatIsAskedForStaysInTheCache(testCase)
            % The disk of matthiaspc held 365 GB of extracted archives, 314 of
            % them products nobody had asked for (HANDOVER, 2027-01-01). ACT1B is asked
            % for: GNV1B stays as its companion, the camera's file does not.
            testCase.makeArchive(fullfile(testCase.year, ...
                "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz"), [
                "ACT1B_2020-01-01_C_04.txt", "ACT1B_2020-01-01_C_04.txt"
                "GNV1B_2020-01-01_C_04.txt", "GNV1B_2020-01-01_C_04.txt"
                "x/IMU1B_2020-01-01_C_04.txt", "text:of the gyros"
                "x/AHK1B_2020-01-01_C_04.txt", "text:housekeeping"]);
            testCase.makeArchive(fullfile(testCase.year, ...
                "gracefo_1B_2020-01-01_RL04.ascii.LRI.tgz"), [
                "LHK1B_2020-01-01_C_04.txt", "text:of the laser"
                "LRI/LRI1B_2020-01-01_Y_04.txt", "LRI1B_2020-01-01_Y_04.txt"]);
            f = testCase.files("GRACEFO-L1B", "2020-01-01", 'Pattern', "ACT1B_*");
            testCase.verifyNumElements(f, 1);
            testCase.verifyEqual(testCase.cached(), ["ACT1B" "GNV1B" "LRI1B"]);

            % another product is added; what was there is not written again
            old = dir(f);
            g = testCase.files("GRACEFO-L1B", "2020-01-01", 'Products', ["imu1b" "ACT1B"]);
            testCase.verifyEqual(sort(extractBefore(regexprep(g, '^.*[\\/]', ''), "_"))', ...
                ["ACT1B" "IMU1B"]);
            testCase.verifyEqual(string(fileread(g(contains(g, "IMU1B")))), "of the gyros");
            testCase.verifyEqual(testCase.cached(), ["ACT1B" "GNV1B" "IMU1B" "LRI1B"]);
            testCase.verifyEqual(dir(f).datenum, old.datenum);

            % both are still known: a file put there by hand survives the next calls
            sentinel = fullfile(fileparts(f), "GNV1B_sentinel.txt");
            fclose(fopen(sentinel, 'w'));
            testCase.files("GRACEFO-L1B", "2020-01-01", 'Pattern', "IMU1B_*");
            testCase.files("GRACEFO-L1B", "2020-01-01", 'Pattern', "GNV1B_*");
            testCase.verifyTrue(isfile(sentinel));
            delete(sentinel);

            % no product named: everything, and everything from then on
            all = testCase.files("GRACEFO-L1B", "2020-01-01");
            testCase.verifyNumElements(all, 6);
            testCase.verifyEqual(testCase.cached(), ...
                ["ACT1B" "AHK1B" "GNV1B" "IMU1B" "LHK1B" "LRI1B"]);
            testCase.files("GRACEFO-L1B", "2020-01-01", 'Pattern', "ACT1B_*");
            testCase.verifyNumElements(testCase.cached(), 6);
        end

        function testACacheMadeBeforeIsUsedAsItIs(testCase)
            % The marker of 6.1.1 is the archive's size and time alone: everything is
            % there, nothing is extracted again or deleted.
            testCase.makeL1bDay();
            f = testCase.files("GRACEFO-L1B", "2020-01-01");
            folder = fileparts(f(contains(f, "ACT1B")));
            marker = string(fileread(fullfile(folder, ".gracefoReading-extracted.txt")));
            a = dir(fullfile(testCase.year, "*.noLRI.tgz"));
            testCase.verifyEqual(marker, string(sprintf('bytes=%d\ndatenum=%.10f\n', ...
                a.bytes, a.datenum)));
            sentinel = fullfile(folder, "TIM1B_sentinel.txt");
            fclose(fopen(sentinel, 'w'));
            testCase.files("GRACEFO-L1B", "2020-01-01", 'Pattern', "ACT1B_*");
            testCase.verifyTrue(isfile(sentinel));
        end

        function testCorruptArchiveIsRefused(testCase)
            bad = fullfile(testCase.year, "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz");
            fid = fopen(bad, 'w');
            fwrite(fid, uint8(0:255));
            fclose(fid);
            try
                testCase.files("GRACEFO-L1B", "2020-01-01");
                testCase.verifyFail('a corrupt archive must be refused');
            catch err
                testCase.verifyEqual(err.identifier, ...
                    'gracefoReading:poolFiles:unreadableArchive');
                testCase.verifyTrue(contains(err.message, ...
                    "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz"), err.message);
            end
            testCase.verifyEmpty(dir(fullfile(testCase.pool, "cache", "**", ...
                ".gracefoReading-extracted.txt")), 'no extraction is recorded');
        end

        function testDayInputsAndRefusals(testCase)
            testCase.makeL1bDay();
            a = testCase.files("GRACEFO-L1B", '2020-01-01', 'Pattern', "GNV1B_*");
            b = testCase.files("GRACEFO-L1B", {'2020-01-01'}, 'Pattern', "GNV1B_*");
            c = testCase.files("GRACEFO-L1B", [datetime(2020,1,1); datetime(2020,1,1)], ...
                'Pattern', "GNV1B_*");
            testCase.verifyEqual(a, b);
            testCase.verifyEqual(a, c);
            testCase.verifySize(a, [1, 1]);
            testCase.verifyError(@() testCase.files("GRACEFO-L1B", "2020/01/01"), ...
                'gracefoReading:poolFiles:badDay');
            testCase.verifyError(@() testCase.files("GRACEFO-L1B", 20200101), ...
                'gracefoReading:poolFiles:badDay');
            testCase.verifyError(@() testCase.files("GRACEFO-L1B", strings(0, 1)), ...
                'gracefoReading:poolFiles:badDay');
            testCase.verifyError(@() testCase.files("AEI-LRI1B-v52", "2020-01-01"), ...
                'MATLAB:validators:mustBeMember');
        end
    end
end
