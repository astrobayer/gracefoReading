classdef testDataPool < matlab.unittest.TestCase
%TESTDATAPOOL  Verification of a data pool against published checksums.
%
%   DESCRIPTION
%     Covers gracefoReading.verifyDataPool and the two internal units
%     it stands on, parseChecksumManifest and fileDigest (G-06, issue
%     #21). The pools are synthetic and tiny, but the digests they are
%     checked against are NOT computed by the code under test: the
%     expected values are the published FIPS-180 / RFC-1321 test
%     vectors for the byte string "abc" and the digests of the other
%     fixtures were produced independently, outside MATLAB. An
%     expectation derived from the code it tests proves nothing, and a
%     checksum tool that agrees with itself is exactly the failure
%     this suite has to exclude.
%
%     Run with:
%       results = runtests('testDataPool'); table(results)
%
%   COVERAGE
%     - fileDigest against the published MD5, SHA-1 and SHA-256 test
%       vectors, and against the digest of the empty file
%     - parseChecksumManifest: coreutils text and binary ("*name")
%       lines, BSD tagged lines, comments, blank lines, a leading
%       "./", the algorithm taken from the digest length, a tag that
%       disagrees with its own digest length, and the line numbers of
%       lines matching neither format
%     - verifyDataPool: OK, MISMATCH, MISSING, UNLISTED and
%       UNREADABLE rows; names resolved relative to their own
%       manifest, including a sub-folder; the summary counts and the
%       ok verdict; the verificationFailed warning on a bad pool and
%       its silence on a good one; 'Manifests', 'Recursive' and
%       'ReportUnlisted'; poolNotFound, manifestNotFound and
%       noManifest errors
%     - archives as downloaded (2.2.0): a .tgz verified against the
%       checksum list it holds (OK, MISMATCH, UNLISTED members, shown as
%       <archive>/<member>), an archive without a list UNLISTED, the
%       cache never read as data, the extraction reused, 'Archives';
%       a corrupt archive UNREADABLE with unreadableArchive
%     - 2.6.0 interface: the folder defaults to the pool
%       (testFolderDefaultsToThePool) and refuses as dataPool does
%       without one (testFolderDefaultFailsWithoutPool); 'Verbose' with
%       its deprecated alias 'Progress' (testVerboseAndDeprecatedProgress)
%       and 'OpenArchives' with 'Archives'
%       (testOpenArchivesAndDeprecatedArchives), each pair given together
%       raising conflictingOptions
%     - behaviour fix 2.6.0: paths compare case-insensitively on Windows
%       only (testPathCaseFollowsTheOs)
%
%   ACCURACY AND LIMITATIONS
%     - The fixtures are bytes written here, not real pool files; what
%       is verified is the verification, not any particular product.
%     - Hashing needs the JVM. Under -nojvm the digest points report
%       an assumption failure rather than a wrong answer.
%
%   EXAMPLE
%     results = runtests('testDataPool');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v6.0.2
%   Created:  2026-09-22
%   Updated:  2026-12-01
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties
        workDir
    end

    properties (Constant)
        % Published test vectors, not computed here (see DESCRIPTION).
        MD5_ABC    = "900150983cd24fb0d6963f7d28e17f72"
        SHA1_ABC   = "a9993e364706816aba3e25717850c26c9cd0d89d"
        MD5_ABCD   = "e2fc714c4727ee9395f324cd2e7f331f"
        SHA256_ABC = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        SHA256_EMPTY = "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
        SHA256_ABCD = "88d4266fd4e6338d13b845fcf289579d209c897823b9217da3e161936f031589"
        SHA256_XYZ = "3608bca1e44ea6c4d268eb6db02260269892c0b42b86bbf1e77a6fa16c3c9282"
    end

    methods (TestClassSetup)
        function addToPath(testCase)
            here = fileparts(mfilename('fullpath'));
            codeDir = fileparts(here);
            if ~any(strcmp(strsplit(path, pathsep), codeDir))
                addpath(codeDir);
                testCase.addTeardown(@() rmpath(codeDir));
            end
        end
    end

    methods (TestMethodSetup)
        function makeWorkDir(testCase)
            testCase.workDir = tempname;
            mkdir(testCase.workDir);
            testCase.addTeardown(@() rmdir(testCase.workDir, 's'));
        end
    end

    methods (Access = private)
        function f = writeBytes(testCase, relName, text)
            % Raw bytes, no newline translation: a published checksum
            % refers to the bytes on disk, so the fixture must control
            % them exactly.
            f = fullfile(testCase.workDir, relName);
            d = fileparts(f);
            if ~isfolder(d), mkdir(d); end
            fid = fopen(f, 'w');
            if ~isempty(text)
                fwrite(fid, text, 'char');
            end
            fclose(fid);
            f = string(f);
        end

        function f = writeLines(testCase, relName, lines)
            % lines(:)' : strjoin wants a row, and every caller here
            % writes its fixture as a column of lines.
            f = testCase.writeBytes(relName, char(strjoin(lines(:)', newline)));
        end
    end

    methods (Test)

        % ---- fileDigest against published vectors ----------------------

        function testDigestMatchesPublishedVectors(testCase)
            f = testCase.writeBytes('abc.bin', 'abc');
            testCase.verifyEqual( ...
                gracefoReading.internal.fileDigest(f, "MD5"), testCase.MD5_ABC);
            testCase.verifyEqual( ...
                gracefoReading.internal.fileDigest(f, "SHA-1"), testCase.SHA1_ABC);
            testCase.verifyEqual( ...
                gracefoReading.internal.fileDigest(f, "SHA-256"), testCase.SHA256_ABC);

            e = testCase.writeBytes('empty.bin', '');
            testCase.verifyEqual( ...
                gracefoReading.internal.fileDigest(e, "SHA-256"), testCase.SHA256_EMPTY);
        end

        function testDigestReportsRatherThanRaises(testCase)
            missing = fullfile(testCase.workDir, 'nothere.bin');
            [d, why] = gracefoReading.internal.fileDigest(missing, "SHA-256");
            testCase.verifyEqual(d, "");
            testCase.verifyGreaterThan(strlength(why), 0);

            f = testCase.writeBytes('abc.bin', 'abc');
            [d2, why2] = gracefoReading.internal.fileDigest(f, "NO-SUCH-DIGEST");
            testCase.verifyEqual(d2, "");
            testCase.verifyTrue(contains(why2, "NO-SUCH-DIGEST"));
        end

        % ---- manifest parsing ------------------------------------------

        function testManifestFormatsParse(testCase)
            m = testCase.writeLines('SHA256SUMS_2020-01.txt', [
                "# a comment line"
                ""
                testCase.SHA256_ABC + "  abc.bin"
                testCase.SHA256_ABCD + " *abcd.bin"
                testCase.SHA256_XYZ + "  ./sub/xyz.bin"
                "SHA256 (tagged.bin) = " + testCase.SHA256_ABC
                "MD5 (small.bin) = " + testCase.MD5_ABC]);

            [e, bad] = gracefoReading.internal.parseChecksumManifest(m);
            testCase.verifyEmpty(bad);
            testCase.verifyEqual(e.name, ["abc.bin"; "abcd.bin"; "sub/xyz.bin"; ...
                                          "tagged.bin"; "small.bin"]);
            testCase.verifyEqual(e.algorithm, ["SHA-256"; "SHA-256"; "SHA-256"; ...
                                               "SHA-256"; "MD5"]);
            testCase.verifyEqual(e.digest(1), testCase.SHA256_ABC);
        end

        function testManifestReportsWhatItCannotRead(testCase)
            m = testCase.writeLines('MANIFEST.sha256', [
                testCase.SHA256_ABC + "  abc.bin"
                "abc.bin 1234 sha256"                 % name-first, with a size
                "SHA256 (odd.bin) = " + testCase.MD5_ABC]);   % tag vs length

            [e, bad] = gracefoReading.internal.parseChecksumManifest(m);
            testCase.verifyEqual(bad, 2, ...
                'The name-first line is the only unparsable one.');
            % the mismatched tag parses but names no algorithm, so the
            % caller can refuse to verify it instead of guessing
            testCase.verifyEqual(e.algorithm(2), "");
        end

        % ---- verifyDataPool --------------------------------------------

        function testGoodPoolVerifiesSilently(testCase)
            testCase.writeBytes('abc.bin', 'abc');
            testCase.writeBytes('sub/xyz.bin', 'xyz');
            testCase.writeLines('SHA256SUMS_2020-01.txt', [
                testCase.SHA256_ABC + "  abc.bin"
                testCase.SHA256_XYZ + "  sub/xyz.bin"]);

            testCase.verifyWarningFree(@() gracefoReading.verifyDataPool( ...
                testCase.workDir, 'ReportUnlisted', false));
            [rep, s] = gracefoReading.verifyDataPool(testCase.workDir, ...
                'ReportUnlisted', false);

            testCase.verifyEqual(height(rep), 2);
            testCase.verifyTrue(all(rep.status == "OK"));
            testCase.verifyTrue(s.ok);
            testCase.verifyEqual(s.numOk, 2);
            testCase.verifyEqual(s.numChecked, 2);
            testCase.verifyEqual(s.numManifests, 1);
        end

        function testBadPoolIsReportedRowByRow(testCase)
            testCase.writeBytes('abc.bin', 'abc');
            testCase.writeBytes('abcd.bin', 'xyz');     % content does not match
            testCase.writeBytes('stray.bin', 'abc');    % no manifest lists it
            testCase.writeLines('SHA256SUMS_2020-01.txt', [
                testCase.SHA256_ABC  + "  abc.bin"
                testCase.SHA256_ABCD + "  abcd.bin"
                testCase.SHA256_XYZ  + "  gone.bin"]);

            testCase.verifyWarning(@() gracefoReading.verifyDataPool(testCase.workDir), ...
                'gracefoReading:verifyDataPool:verificationFailed');

            w = warning('off', 'gracefoReading:verifyDataPool:verificationFailed');
            c = onCleanup(@() warning(w)); %#ok<NASGU>
            [rep, s] = gracefoReading.verifyDataPool(testCase.workDir);

            st = @(n) rep.status(endsWith(rep.file, n));
            testCase.verifyEqual(st("abc.bin"), "OK");
            testCase.verifyEqual(st("abcd.bin"), "MISMATCH");
            testCase.verifyEqual(st("gone.bin"), "MISSING");
            testCase.verifyEqual(st("stray.bin"), "UNLISTED");
            % the manifest itself is data about data, never unlisted data
            testCase.verifyFalse(any(endsWith(rep.file, "SHA256SUMS_2020-01.txt")));

            testCase.verifyFalse(s.ok);
            testCase.verifyEqual([s.numOk, s.numMismatch, s.numMissing, ...
                                  s.numUnlisted], [1, 1, 1, 1]);
            % a mismatch row carries both digests, so the report can be
            % taken back to the source that made the claim
            row = rep(rep.status == "MISMATCH", :);
            testCase.verifyEqual(row.expected, testCase.SHA256_ABCD);
            testCase.verifyEqual(row.actual, testCase.SHA256_XYZ);
            testCase.verifyTrue(endsWith(row.manifest, "SHA256SUMS_2020-01.txt"));
        end

        function testUnknownAlgorithmIsNotVerified(testCase)
            testCase.writeBytes('abc.bin', 'abc');
            testCase.writeLines('SHA256SUMS_2020-01.txt', ...
                "abcdef0123456789abcd  abc.bin");     % 20 hex digits: no algorithm

            testCase.verifyWarning(@() gracefoReading.verifyDataPool( ...
                testCase.workDir, 'ReportUnlisted', false), ...
                'gracefoReading:verifyDataPool:unknownAlgorithm');

            w = warning('off', 'all');
            c = onCleanup(@() warning(w)); %#ok<NASGU>
            [rep, s] = gracefoReading.verifyDataPool(testCase.workDir, ...
                'ReportUnlisted', false);
            testCase.verifyEqual(rep.status, "UNREADABLE");
            testCase.verifyFalse(s.ok, ...
                'An unverifiable file must not count as verified.');
        end

        function testUnparsableManifestLineWarns(testCase)
            testCase.writeBytes('abc.bin', 'abc');
            testCase.writeLines('SHA256SUMS_2020-01.txt', [
                testCase.SHA256_ABC + "  abc.bin"
                "abc.bin 1234 sha256"]);
            testCase.verifyWarning(@() gracefoReading.verifyDataPool( ...
                testCase.workDir, 'ReportUnlisted', false), ...
                'gracefoReading:verifyDataPool:manifestLineUnparsable');
        end

        function testManifestsOptionAndRecursion(testCase)
            testCase.writeBytes('sub/abc.bin', 'abc');
            m = testCase.writeLines('sub/checksum.day.md5', ...
                testCase.MD5_ABC + "  abc.bin");

            % named explicitly: names still resolve against the manifest
            [rep, s] = gracefoReading.verifyDataPool(testCase.workDir, ...
                'Manifests', m, 'ReportUnlisted', false);
            testCase.verifyEqual(rep.status, "OK");
            testCase.verifyEqual(rep.algorithm, "MD5");
            testCase.verifyTrue(s.ok);

            % found by the recursive search as well
            [~, s2] = gracefoReading.verifyDataPool(testCase.workDir, ...
                'ReportUnlisted', false);
            testCase.verifyEqual(s2.numManifests, 1);

            % but not without recursion
            testCase.verifyError(@() gracefoReading.verifyDataPool( ...
                testCase.workDir, 'Recursive', false), ...
                'gracefoReading:verifyDataPool:noManifest');
        end

        % ---- archives as downloaded (2.2.0) -------------------------------

        function testArchiveIsVerifiedAgainstItsOwnList(testCase)
            % The pool keeps the archive; its checksum list is inside it,
            % under a name this suite does not assume (MD5SUM.txt here),
            % and names its members relative to its own folder.
            src = fullfile(testCase.workDir, 'src');
            mkdir(fullfile(src, 'day'));
            testCase.writeBytes('src/day/abc.bin', 'abc');
            testCase.writeBytes('src/day/abcd.bin', 'xyz');      % does not match its list
            testCase.writeBytes('src/day/stray.bin', 'abc');     % listed nowhere
            testCase.writeLines('src/day/MD5SUM.txt', [
                testCase.MD5_ABC + "  abc.bin"
                testCase.MD5_ABCD + "  abcd.bin"]);
            year = fullfile(testCase.workDir, 'GRACEFO', 'L1B', 'RL04', '2020');
            mkdir(year);
            a = string(fullfile(year, 'gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz'));
            tar(a, {'day/abc.bin', 'day/abcd.bin', 'day/stray.bin', 'day/MD5SUM.txt'}, src);
            b = string(fullfile(year, 'gracefo_1B_2020-01-01_RL04.ascii.ACX.tgz'));
            tar(b, {'day/abc.bin'}, src);                         % no list inside
            rmdir(src, 's');

            w = warning('off', 'gracefoReading:verifyDataPool:verificationFailed');
            c = onCleanup(@() warning(w)); %#ok<NASGU>
            [rep, s] = gracefoReading.verifyDataPool(testCase.workDir, 'DataPool', testCase.workDir);

            st = @(n) rep.status(rep.file == n);
            testCase.verifyEqual(st(a + "/day/abc.bin"), "OK");
            testCase.verifyEqual(st(a + "/day/abcd.bin"), "MISMATCH");
            testCase.verifyEqual(st(a + "/day/stray.bin"), "UNLISTED");
            testCase.verifyEqual(st(b), "UNLISTED", 'an archive without a list is unverified');
            testCase.verifyEmpty(st(a), 'an archive read through its list is covered');
            testCase.verifyEqual(rep.archive(rep.file == a + "/day/abc.bin"), a);
            testCase.verifyEqual(rep.manifest(rep.file == a + "/day/abc.bin"), ...
                a + "/day/MD5SUM.txt");
            testCase.verifyEqual(rep.algorithm(rep.file == a + "/day/abc.bin"), "MD5");
            testCase.verifyFalse(any(contains(rep.file, "MD5SUM.txt")), ...
                'the list itself is never data');
            cache = string(fullfile(testCase.workDir, 'cache'));
            testCase.verifyFalse(any(startsWith(rep.file, cache)), ...
                'the extraction cache is never read as pool data');
            testCase.verifyTrue(isfile(fullfile(cache, 'gracefoReading', 'GRACEFO', 'L1B', ...
                'RL04', '2020', 'gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz', 'day', ...
                'abc.bin')), 'extracted into <pool>/cache/gracefoReading/<archive path>/');
            testCase.verifyFalse(s.ok);
            testCase.verifyEqual([s.numOk, s.numMismatch, s.numUnlisted], [1, 1, 2]);
            testCase.verifyEqual(s.numManifests, 1);

            % a second run reuses the extraction and gives the same report
            rep2 = gracefoReading.verifyDataPool(testCase.workDir, 'DataPool', testCase.workDir);
            testCase.verifyEqual(rep2, rep);

            % without the archives there is nothing to verify against
            testCase.verifyError(@() gracefoReading.verifyDataPool(testCase.workDir, 'DataPool', testCase.workDir, ...
                'Archives', false), 'gracefoReading:verifyDataPool:noManifest');
        end

        function testUnreadableArchiveIsReported(testCase)
            testCase.writeBytes('abc.bin', 'abc');
            testCase.writeLines('SHA256SUMS_2020-01.txt', testCase.SHA256_ABC + "  abc.bin");
            bad = testCase.writeBytes('GRACE/L1B/JPL/RL02/2008/grace_1B_2008-01-01_02.tar.gz', ...
                char(0:255));
            testCase.verifyWarning(@() gracefoReading.verifyDataPool(testCase.workDir, 'DataPool', testCase.workDir), ...
                'gracefoReading:verifyDataPool:unreadableArchive');
            w = warning('off', 'all');
            c = onCleanup(@() warning(w)); %#ok<NASGU>
            [rep, s] = gracefoReading.verifyDataPool(testCase.workDir, 'DataPool', testCase.workDir);
            testCase.verifyEqual(rep.status(rep.file == bad), "UNREADABLE");
            testCase.verifyEqual(rep.status(endsWith(rep.file, "abc.bin")), "OK");
            testCase.verifyFalse(s.ok, 'an archive that cannot be opened is not verified');
        end

        function testErrorsForMissingPoolAndManifest(testCase)
            testCase.verifyError(@() gracefoReading.verifyDataPool( ...
                fullfile(testCase.workDir, 'nosuchfolder')), ...
                'gracefoReading:verifyDataPool:poolNotFound');

            testCase.writeBytes('abc.bin', 'abc');
            testCase.verifyError(@() gracefoReading.verifyDataPool( ...
                testCase.workDir, 'Manifests', ...
                fullfile(testCase.workDir, 'nosuch.sha256')), ...
                'gracefoReading:verifyDataPool:manifestNotFound');

            testCase.verifyError(@() gracefoReading.verifyDataPool( ...
                testCase.workDir), ...
                'gracefoReading:verifyDataPool:noManifest');
        end

        % ---- interface of 2.6.0 ---------------------------------------

        function testFolderIsRequiredAndAbsolute(testCase)
            % 4.0.0: no folder is looked up. DATAPOOL names the folder
            % here, and is not read; a relative folder is refused, also
            % for 'DataPool' and 'Manifests'.
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            import matlab.unittest.fixtures.CurrentFolderFixture
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', testCase.workDir));
            testCase.writeBytes('abc.bin', 'abc');
            m = testCase.writeLines('SHA256SUMS_2020-01.txt', testCase.SHA256_ABC + "  abc.bin");
            testCase.verifyError(@() gracefoReading.verifyDataPool(), 'MATLAB:minrhs');
            testCase.verifyError(@() gracefoReading.verifyDataPool(""), ...
                'gracefoReading:path:notAbsolute');
            testCase.applyFixture(CurrentFolderFixture(fileparts(testCase.workDir)));
            [~, leaf] = fileparts(testCase.workDir);
            testCase.verifyError(@() gracefoReading.verifyDataPool(leaf), ...
                'gracefoReading:path:notAbsolute');
            testCase.verifyError(@() gracefoReading.verifyDataPool(testCase.workDir, ...
                'DataPool', leaf), 'gracefoReading:path:notAbsolute');
            testCase.verifyError(@() gracefoReading.verifyDataPool(testCase.workDir, ...
                'Manifests', "SHA256SUMS_2020-01.txt"), 'gracefoReading:path:notAbsolute');
            testCase.verifyError(@() gracefoReading.verifyDataPool(testCase.workDir, ...
                'DataPool', fullfile(testCase.workDir, 'nosuchfolder')), ...
                'gracefoReading:dataPool:notFolder');
            [rep, s] = gracefoReading.verifyDataPool(testCase.workDir, 'Manifests', m);
            testCase.verifyEqual(rep.status, "OK");
            testCase.verifyTrue(s.ok);
        end

        function testArchivesGoBelowTempdirWithoutDataPool(testCase)
            % Without 'DataPool' nothing is written into the folder that
            % is verified, although DATAPOOL names it (4.0.0).
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', testCase.workDir));
            src = fullfile(testCase.workDir, 'src');
            testCase.writeBytes('src/day/abc.bin', 'abc');
            testCase.writeLines('src/day/MD5SUM.txt', testCase.MD5_ABC + "  abc.bin");
            a = fullfile(testCase.workDir, 'day.tgz');
            tar(a, {'day/abc.bin', 'day/MD5SUM.txt'}, src);
            rmdir(src, 's');
            [rep, s] = gracefoReading.verifyDataPool(testCase.workDir);
            testCase.verifyTrue(s.ok);
            testCase.verifyEqual(rep.status, "OK");
            testCase.verifyFalse(isfolder(fullfile(testCase.workDir, 'cache')), ...
                'no cache is written into the verified folder without ''DataPool''');
        end

        function testVerboseAndDeprecatedProgress(testCase)
            testCase.writeBytes('abc.bin', 'abc');
            testCase.writeLines('SHA256SUMS_2020-01.txt', testCase.SHA256_ABC + "  abc.bin");
            d = testCase.workDir;

            quiet = evalc('gracefoReading.verifyDataPool(d);');
            testCase.verifyEqual(strtrim(quiet), '', 'Verbose is false by default');
            loud = evalc('gracefoReading.verifyDataPool(d, ''Verbose'', true);');
            testCase.verifyTrue(contains(loud, "SHA256SUMS_2020-01.txt: 1 entry"));
            % 6.0.0: the old name warns (gracefoReading:options:deprecatedName);
            % checked here, then kept out of the printed output that is compared
            testCase.verifyWarning(@() gracefoReading.verifyDataPool(d, 'Progress', false), ...
                'gracefoReading:options:deprecatedName');
            testCase.applyFixture(matlab.unittest.fixtures.SuppressedWarningsFixture( ...
                'gracefoReading:options:deprecatedName'));
            old = evalc('gracefoReading.verifyDataPool(d, ''Progress'', true);');
            testCase.verifyEqual(old, loud, 'Progress is an alias of Verbose');

            testCase.verifyError(@() gracefoReading.verifyDataPool(d, ...
                'Verbose', true, 'Progress', true), ...
                'gracefoReading:options:duplicateName');
        end

        function testOpenArchivesAndDeprecatedArchives(testCase)
            % only an archive holds a checksum list: without opening it
            % there is nothing to verify against
            src = fullfile(testCase.workDir, 'src');
            testCase.writeBytes('src/day/abc.bin', 'abc');
            testCase.writeLines('src/day/MD5SUM.txt', testCase.MD5_ABC + "  abc.bin");
            a = fullfile(testCase.workDir, 'day.tgz');
            tar(a, {'day/abc.bin', 'day/MD5SUM.txt'}, src);
            rmdir(src, 's');
            d = testCase.workDir;

            testCase.verifyError(@() gracefoReading.verifyDataPool(d, ...
                'OpenArchives', false), 'gracefoReading:verifyDataPool:noManifest');
            testCase.verifyError(@() gracefoReading.verifyDataPool(d, ...
                'Archives', false), 'gracefoReading:verifyDataPool:noManifest');
            [~, s] = gracefoReading.verifyDataPool(d, 'OpenArchives', true);
            testCase.verifyEqual(s.numOk, 1);
            testCase.verifyError(@() gracefoReading.verifyDataPool(d, ...
                'OpenArchives', true, 'Archives', true), ...
                'gracefoReading:options:duplicateName');
        end

        function testPathCaseFollowsTheOs(testCase)
            % Behaviour fix 2.6.0: paths compare case-insensitively on
            % Windows only. A manifest lists DATA.BIN; the file on disk is
            % data.bin.
            testCase.writeBytes('data.bin', 'abc');
            testCase.writeLines('SHA256SUMS_2020-01.txt', testCase.SHA256_ABC + "  DATA.BIN");
            upperExists = isfile(fullfile(testCase.workDir, 'DATA.BIN'));
            w = warning('off', 'gracefoReading:verifyDataPool:verificationFailed');
            c = onCleanup(@() warning(w)); %#ok<NASGU>
            rep = gracefoReading.verifyDataPool(testCase.workDir);
            st = @(n) rep.status(endsWith(rep.file, filesep + n));
            if ispc
                % one file, found through the manifest's spelling
                testCase.verifyEqual(st("DATA.BIN"), "OK");
                testCase.verifyEmpty(st("data.bin"));
            else
                testCase.assumeFalse(upperExists, ...
                    'needs a case-sensitive file system (not macOS default)');
                % two names: the listed one is missing, the file on disk
                % is unlisted and must not be hidden by the listed name
                testCase.verifyEqual(st("DATA.BIN"), "MISSING");
                testCase.verifyEqual(st("data.bin"), "UNLISTED");
            end
        end

    end
end
