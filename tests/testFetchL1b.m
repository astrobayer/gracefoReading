classdef testFetchL1b < matlab.unittest.TestCase
%TESTFETCHL1B  gracefoReading.fetchL1b and its engine, against an injected downloader.
%
%   DESCRIPTION
%     NOTHING IS DOWNLOADED. Every point passes a 'Downloader' that
%     copies an archive the test built itself (with MATLAB's tar, the
%     same format and gzip compression the ISDC serves) and records
%     every URL it was asked for; the pool is a temporary folder given
%     as 'DataPool'. The fake archives are byte-for-byte real archives,
%     so untar, the MD5 list, the SHA-256 and the moves run exactly as
%     they do against the server.
%
%     The URLs and folders the downloader is asked for are compared
%     with gracefoReading.internal.l1bArchive, and that composer is
%     compared with the URLs recorded in tests/data/SOURCES.json by
%     testDataSources: the oracle for the names is the ISDC listing they
%     were read off (2026-11-28), not this code.
%
%     Run with:
%       results = runtests('testFetchL1b'); table(results)
%
%   COVERAGE
%     - a GRACE-FO archive is unpacked into its day folder, its MD5 list
%       checked and kept as checksum.<kind>.md5, the archive not kept;
%       the report says downloaded and which digests were checked
%     - a second call finds the day present and downloads nothing
%       (idempotence)
%     - an MD5 mismatch and a SHA-256 'Digests' mismatch are refused and
%       leave the day folder empty; a matching 'Digests' is reported
%     - a GRACE archive without a checksum list gets a SHA256SUMS manifest
%       with the right digests, and is present on the next call
%     - an existing file with different bytes is never overwritten
%       (conflict warning, bytes kept)
%     - a .gz product (not an archive) is kept compressed, and is present
%       again only with the recorded SHA-256
%     - several days in one call equal one call per day; repeated days
%       are fetched once
%     - every documented argument error, and a failing downloader
%
%   ACCURACY AND LIMITATIONS
%     - The archive members are synthetic text, not Level-1B products:
%       what is tested is the transport (names, digests, folders), not
%       the reading, which the other suites cover.
%     - An archive member with ".." in its path cannot be built with
%       MATLAB's tar, so the unsafeMember refusal is not exercised here
%       (robustness exemption: the construction is impossible with the
%       tools the suite may use, not inconvenient).
%
%   EXAMPLE
%     results = runtests('testFetchL1b');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v1.7.0
%   Created:  2026-11-28
%   Updated:  2026-11-28
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties
        pool string
        work string
        log string = strings(0, 1)
    end

    methods (TestMethodSetup)
        function makeFolders(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            testCase.pool = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.work = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.log = strings(0, 1);
        end
    end

    methods (Access = private)
        function tgz = buildArchive(testCase, name, members, withChecksum, badMd5)
            % members: [M x 2] string, name and text. The archive is
            % written to the work folder under its upstream name.
            src = fullfile(testCase.work, "src_" + name);
            mkdir(src);
            lines = strings(0, 1);
            for k = 1:size(members, 1)
                f = fullfile(src, members(k, 1));
                fid = fopen(f, 'w');
                fprintf(fid, '%s', members(k, 2));
                fclose(fid);
                md5 = gracefoReading.internal.fileDigest(f, "MD5");
                if badMd5 && k == 1
                    md5 = string(repmat('0', 1, 32));
                end
                lines(end+1) = md5 + "  " + members(k, 1); %#ok<AGROW>
            end
            list = cellstr(members(:, 1));
            if withChecksum
                fid = fopen(fullfile(src, 'checksum'), 'w');
                fprintf(fid, '%s\n', lines);
                fclose(fid);
                list{end+1} = 'checksum';
            end
            tgz = fullfile(testCase.work, name);
            tar(char(tgz + ".tar"), list, char(src));
            gzip(char(tgz + ".tar"), char(testCase.work));
            movefile(tgz + ".tar.gz", tgz);
        end

        function d = downloader(testCase, served)
            % served: the file every request receives
            d = @(url, file) testCase.serve(url, file, served);
        end

        function serve(testCase, url, file, served)
            testCase.log(end+1, 1) = string(url);
            copyfile(served, file);
        end

        function n = count(testCase)
            n = numel(testCase.log);
        end

        function f = dayFolder(testCase, varargin)
            f = fullfile(testCase.pool, varargin{:});
        end
    end

    methods (Static, Access = private)
        function members = l1bMembers()
            members = ["ACT1B_2020-01-01_C_04.txt", "accelerometer" + newline
                       "SCA1B_2020-01-01_C_04.txt", "star camera" + newline];
        end
    end

    methods (Test, TestTags = {'contract'})
        function testUnpacksVerifiesAndKeepsChecksum(testCase)
            name = "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz";
            tgz = testCase.buildArchive(name, testFetchL1b.l1bMembers(), true, false);
            r = gracefoReading.fetchL1b(datetime(2020, 1, 1), 'Archives', "noLRI", ...
                'DataPool', testCase.pool, 'Downloader', testCase.downloader(tgz));
            a = gracefoReading.internal.l1bArchive(datetime(2020, 1, 1), ...
                "GRACE-FO", "L1B", "RL04", "noLRI");
            testCase.verifyEqual(testCase.log, a.url);
            day = testCase.dayFolder("GRACEFO", "L1B", "RL04", "2020", "2020-01-01");
            testCase.verifyEqual(r.folder, string(day));
            testCase.verifyEqual(r.status, "downloaded");
            testCase.verifyEqual(sort(r.files{1}), sort(["ACT1B_2020-01-01_C_04.txt"; ...
                "SCA1B_2020-01-01_C_04.txt"; "checksum.noLRI.md5"]));
            testCase.verifyTrue(contains(r.verified, "MD5 of 2 member(s)"));
            d = dir(day);
            testCase.verifyEqual(sort(string({d(~[d.isdir]).name}')), ...
                sort(r.files{1}), 'the day folder holds the members and the list only');
            testCase.verifyEqual(string(fileread(fullfile(day, ...
                "SCA1B_2020-01-01_C_04.txt"))), "star camera" + newline);
            testCase.verifyEqual(r.Properties.VariableNames, ...
                {'day', 'archive', 'url', 'folder', 'status', 'files', 'verified'});
        end

        function testDefaultArchivesPerLevel(testCase)
            tgz = testCase.buildArchive("any.tgz", testFetchL1b.l1bMembers(), true, false);
            r = gracefoReading.fetchL1b("2020-01-01", 'DataPool', testCase.pool, ...
                'Downloader', testCase.downloader(tgz));
            testCase.verifyEqual(height(r), 3);
            testCase.verifyTrue(all(endsWith(r.archive, ...
                [".noLRI.tgz"; ".LRI.tgz"; ".ACX.tgz"])));
            r1a = gracefoReading.fetchL1b("2020-01-01", 'Level', "L1A", ...
                'DataPool', testCase.pool, 'Downloader', testCase.downloader(tgz));
            testCase.verifyEqual(r1a.archive, ...
                ["gracefo_1A_2020-01-01_RL04.ascii.noLRI.tgz"; ...
                 "gracefo_1A_2020-01-01_RL04.ascii.LRI.tgz"]);
            testCase.verifyEqual(r1a.folder(1), string(testCase.dayFolder( ...
                "GRACEFO", "L1A", "RL04", "2020", "2020-01-01")));
        end

        function testDigestMismatchIsRefused(testCase)
            name = "gracefo_1B_2020-01-01_RL04.ascii.LRI.tgz";
            tgz = testCase.buildArchive(name, testFetchL1b.l1bMembers(), true, false);
            wrong = [name, string(repmat('a', 1, 64))];
            testCase.verifyError(@() gracefoReading.fetchL1b("2020-01-01", ...
                'Archives', "LRI", 'Digests', wrong, 'DataPool', testCase.pool, ...
                'Downloader', testCase.downloader(tgz)), ...
                'gracefoReading:fetchArchive:digestMismatch');
            testCase.verifyEmpty(dir(fullfile(testCase.pool, "**", "*.txt")), ...
                'nothing reaches the pool from a refused download');
            right = [name, gracefoReading.internal.fileDigest(tgz, "SHA-256")];
            r = gracefoReading.fetchL1b("2020-01-01", 'Archives', "LRI", ...
                'Digests', right, 'DataPool', testCase.pool, ...
                'Downloader', testCase.downloader(tgz));
            testCase.verifyTrue(startsWith(r.verified, "SHA-256 of the download"));
        end

        function testMemberMismatchIsRefused(testCase)
            tgz = testCase.buildArchive("bad.tgz", testFetchL1b.l1bMembers(), true, true);
            testCase.verifyError(@() gracefoReading.fetchL1b("2020-01-01", ...
                'Archives', "noLRI", 'DataPool', testCase.pool, ...
                'Downloader', testCase.downloader(tgz)), ...
                'gracefoReading:fetchArchive:memberDigestMismatch');
            testCase.verifyEmpty(dir(fullfile(testCase.pool, "**", "*.txt")), ...
                'nothing reaches the pool from an archive that fails its own list');
        end

        function testArgumentErrors(testCase)
            p = {'DataPool', testCase.pool, 'Downloader', @(u, f) error('t:t', 'no')};
            testCase.verifyError(@() gracefoReading.fetchL1b("2008-01-01", ...
                'Mission', "GRACE", 'Level', "L1A", p{:}), ...
                'gracefoReading:fetchL1b:unsupportedLevel');
            testCase.verifyError(@() gracefoReading.fetchL1b("2008-01-01", ...
                'Mission', "GRACE", 'Release', "RL03", p{:}), ...
                'gracefoReading:fetchL1b:unsupportedRelease');
            testCase.verifyError(@() gracefoReading.fetchL1b("2020-01-01", ...
                'Release', "R4", p{:}), 'gracefoReading:fetchL1b:unsupportedRelease');
            testCase.verifyError(@() gracefoReading.fetchL1b("2020-01-01", ...
                'Level', "L1A", 'Archives', "ACX", p{:}), ...
                'gracefoReading:fetchL1b:unknownArchive');
            testCase.verifyError(@() gracefoReading.fetchL1b("2008-01-01", ...
                'Mission', "GRACE", 'Archives', "noLRI", p{:}), ...
                'gracefoReading:fetchL1b:unknownArchive');
            testCase.verifyError(@() gracefoReading.fetchL1b("2020-13-01", p{:}), ...
                'gracefoReading:fetchL1b:badDay');
            testCase.verifyError(@() gracefoReading.fetchL1b("2020/01/01", p{:}), ...
                'gracefoReading:fetchL1b:badDay');
            testCase.verifyError(@() gracefoReading.fetchL1b("2020-01-01", ...
                'Mission', "CHAMP", p{:}), 'MATLAB:validators:mustBeMember');
        end

        function testFailingDownloaderIsReported(testCase)
            testCase.verifyError(@() gracefoReading.fetchL1b("2020-01-01", ...
                'Archives', "ACX", 'DataPool', testCase.pool, ...
                'Downloader', @(u, f) error('t:offline', 'offline')), ...
                'gracefoReading:fetchArchive:downloadFailed');
            testCase.verifyError(@() gracefoReading.fetchL1b("2020-01-01", ...
                'Archives', "ACX", 'DataPool', testCase.pool, ...
                'Downloader', @(u, f) []), ...
                'gracefoReading:fetchArchive:downloadFailed');
        end
    end

    methods (Test, TestTags = {'metamorphic'})
        function testSecondCallIsPresent(testCase)
            tgz = testCase.buildArchive("a.tgz", testFetchL1b.l1bMembers(), true, false);
            args = {'Archives', "noLRI", 'DataPool', testCase.pool, ...
                    'Downloader', testCase.downloader(tgz)};
            r1 = gracefoReading.fetchL1b("2020-01-01", args{:});
            r2 = gracefoReading.fetchL1b("2020-01-01", args{:});
            testCase.verifyEqual(testCase.count(), 1, 'the second call downloads nothing');
            testCase.verifyEqual(r2.status, "present");
            testCase.verifyEqual(sort(r2.files{1}), sort(r1.files{1}));
        end

        function testNoChecksumWritesManifest(testCase)
            tgz = testCase.buildArchive("g.tgz", ...
                ["ACC1B_2008-01-01_A_02.dat", "binary A"; ...
                 "ACC1B_2008-01-01_B_02.dat", "binary B"], false, false);
            args = {'Mission', "GRACE", 'DataPool', testCase.pool, ...
                    'Downloader', testCase.downloader(tgz)};
            r = gracefoReading.fetchL1b(datetime(2008, 1, 1), args{:});
            day = testCase.dayFolder("GRACE", "L1B", "JPL", "RL02", "2008", "2008-01-01");
            testCase.verifyEqual(r.archive, "grace_1B_2008-01-01_02.tar.gz");
            man = fullfile(day, "SHA256SUMS_grace_1B_2008-01-01_02.txt");
            testCase.assertTrue(isfile(man));
            e = gracefoReading.internal.parseChecksumManifest(man);
            testCase.verifyEqual(e.name, ["ACC1B_2008-01-01_A_02.dat"; ...
                                          "ACC1B_2008-01-01_B_02.dat"]);
            testCase.verifyEqual(e.digest(2), gracefoReading.internal.fileDigest( ...
                fullfile(day, "ACC1B_2008-01-01_B_02.dat"), "SHA-256"));
            testCase.verifyTrue(contains(r.verified, "manifest written"));
            r2 = gracefoReading.fetchL1b(datetime(2008, 1, 1), args{:});
            testCase.verifyEqual(r2.status, "present");
            testCase.verifyEqual(testCase.count(), 1);
        end
    end

    methods (Test, TestTags = {'vectorisation'})
        function testManyDaysEqualOneCallPerDay(testCase)
            tgz = testCase.buildArchive("v.tgz", testFetchL1b.l1bMembers(), true, false);
            days = datetime(2020, 1, [3 1 3 2]);
            r = gracefoReading.fetchL1b(days, 'Archives', "ACX", ...
                'DataPool', testCase.pool, 'Downloader', testCase.downloader(tgz));
            testCase.verifyEqual(r.day, datetime(2020, 1, [3; 1; 2], 'Format', 'yyyy-MM-dd'), ...
                'repeated days are fetched once, in the order given');
            for k = 1:3
                one = gracefoReading.fetchL1b(r.day(k), 'Archives', "ACX", ...
                    'DataPool', testCase.pool, 'Downloader', testCase.downloader(tgz));
                testCase.verifyEqual(one.url, r.url(k));
                testCase.verifyEqual(one.folder, r.folder(k));
                testCase.verifyEqual(one.status, "present");
            end
            testCase.verifyEqual(testCase.count(), 3);
        end
    end

    methods (Test, TestTags = {'robustness'})
        function testExistingFileIsNeverOverwritten(testCase)
            day = testCase.dayFolder("GRACEFO", "L1B", "RL04", "2020", "2020-01-01");
            mkdir(day);
            fid = fopen(fullfile(day, "ACT1B_2020-01-01_C_04.txt"), 'w');
            fprintf(fid, 'the user''s own bytes');
            fclose(fid);
            tgz = testCase.buildArchive("o.tgz", testFetchL1b.l1bMembers(), true, false);
            r = testCase.verifyWarning(@() gracefoReading.fetchL1b("2020-01-01", ...
                'Archives', "noLRI", 'DataPool', testCase.pool, ...
                'Downloader', testCase.downloader(tgz)), ...
                'gracefoReading:fetchArchive:conflict');
            testCase.verifyEqual(string(fileread(fullfile(day, ...
                "ACT1B_2020-01-01_C_04.txt"))), "the user's own bytes");
            testCase.verifyTrue(isfile(fullfile(day, "SCA1B_2020-01-01_C_04.txt")), ...
                'the other member still arrives');
            testCase.verifyEqual(r.status, "downloaded");
        end

        function testKeptGzFileAndItsDigest(testCase)
            served = fullfile(testCase.work, "GRACEFO-1_kinematicOrbit_2020-01-01.txt.gz");
            fid = fopen(fullfile(testCase.work, "k.txt"), 'w');
            fprintf(fid, 'orbit\n');
            fclose(fid);
            gzip(char(fullfile(testCase.work, "k.txt")));
            movefile(fullfile(testCase.work, "k.txt.gz"), served);
            sha = gracefoReading.internal.fileDigest(served, "SHA-256");
            folder = fullfile(testCase.pool, "ITSG", "operational", "GRACEFO-1", ...
                "kinematicOrbit", "2020");
            url = "https://example.invalid/GRACEFO-1_kinematicOrbit_2020-01-01.txt.gz";
            args = {'Sha256', sha, 'Expect', "GRACEFO-1_kinematicOrbit_2020-01-01.txt.gz", ...
                    'Downloader', testCase.downloader(served)};
            rec = gracefoReading.internal.fetchArchive(url, folder, args{:});
            testCase.verifyEqual(rec.status, "downloaded");
            testCase.verifyEqual(gracefoReading.internal.fileDigest(fullfile(folder, ...
                "GRACEFO-1_kinematicOrbit_2020-01-01.txt.gz"), "SHA-256"), sha, ...
                'kept compressed, as served');
            rec2 = gracefoReading.internal.fetchArchive(url, folder, args{:});
            testCase.verifyEqual(rec2.status, "present");
            other = args;
            other{2} = string(repmat('b', 1, 64));
            check = gracefoReading.internal.fetchArchive(url, folder, other{:}, ...
                'CheckOnly', true);
            testCase.verifyEqual(check.status, "missing", ...
                'a kept file counts as present only with its recorded digest');
            testCase.verifyEqual(testCase.count(), 1);
        end
    end
end
