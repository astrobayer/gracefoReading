classdef testFetchAeiLri1b < matlab.unittest.TestCase
%TESTFETCHAEILRI1B  gracefoReading.fetchAeiLri1b against an injected downloader.
%
%   DESCRIPTION
%     NOTHING IS DOWNLOADED. Every point builds a CKAN listing (the
%     package_show JSON, with the field names the real listing of
%     aei-lri1b-v52 has, read 2026-11-29), a quarterly zip holding
%     monthly .tgz archives of synthetic LRI1B day files, and a
%     'Downloader' that serves the listing for the package_show URL and
%     the zip for any other, recording every URL. The pool is a
%     temporary folder given as 'DataPool'. The zip and tgz are real
%     archives (MATLAB's zip and tar), so unzip, untar, the size check
%     and the manifest run exactly as against the server.
%
%     Run with:
%       results = runtests('testFetchAeiLri1b'); table(results)
%
%   COVERAGE
%     - a month is unpacked into GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/ with a
%       SHA256SUMS manifest whose digests are the files'; the archives
%       are not kept; the quarter URL comes from the listing
%     - a present month reads no listing and downloads nothing
%     - two months of one quarter share one download
%     - the hyphenated 2018 Q4 resource name is matched
%     - a size that differs from the listing, a 'Digests' mismatch, a
%       quarter the listing lacks, a zip without the month, an
%       unreadable listing, and a zip member with ".." are refused, with
%       nothing written to the pool
%     - every documented argument error
%
%   ACCURACY AND LIMITATIONS
%     - The day files are synthetic text: what is tested is the
%       transport, not the reading.
%
%   EXAMPLE
%     results = runtests('testFetchAeiLri1b');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v1.7.0
%   Created:  2026-11-29
%   Updated:  2026-11-29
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
        function zipFile = buildQuarter(testCase, name, months)
            % a quarter zip holding one .tgz of two day files per month
            members = {};
            for m = months
                tag = string(datetime(m, 'Format', 'yyyy-MM'));
                src = fullfile(testCase.work, "src_" + tag);
                mkdir(src);
                days = tag + ["-01", "-02"];
                files = "LRI1B_" + days + "_Y_52.txt";
                for f = files
                    fid = fopen(fullfile(src, f), 'w');
                    fprintf(fid, 'synthetic %s\n', f);
                    fclose(fid);
                end
                tgz = "AEI-LRI1B_v52_" + tag + ".tgz";
                tar(char(fullfile(testCase.work, tgz)), cellstr(files), char(src));
                members{end+1} = char(tgz); %#ok<AGROW>
            end
            zipFile = fullfile(testCase.work, name);
            zip(char(zipFile), members, char(testCase.work));
        end

        function listing = buildListing(testCase, names, sizes)
            res = {struct('name', 'AEI_LRI1B_release_notes.pdf', ...
                'url', 'https://example.invalid/notes.pdf', 'size', 10)};
            for k = 1:numel(names)
                res{end+1} = struct('name', char(names(k)), ...
                    'url', char("https://example.invalid/resource/" + k + ...
                    "/download/" + lower(names(k))), 'size', sizes(k)); %#ok<AGROW>
            end
            j.success = true;
            j.result.resources = res;
            listing = fullfile(testCase.work, "listing.json");
            fid = fopen(listing, 'w');
            fprintf(fid, '%s', jsonencode(j));
            fclose(fid);
        end

        function d = downloader(testCase, listing, zipFile)
            d = @(url, file) testCase.serve(url, file, listing, zipFile);
        end

        function serve(testCase, url, file, listing, zipFile)
            testCase.log(end+1, 1) = string(url);
            if contains(url, "package_show")
                copyfile(listing, file);
            else
                copyfile(zipFile, file);
            end
        end

        function [d, zipFile] = quarter2020(testCase, sizeDelta)
            name = "AEI-LRI1B_v52_2020_q1.zip";
            zipFile = testCase.buildQuarter(name, datetime(2020, 1:2, 1));
            info = dir(zipFile);
            listing = testCase.buildListing(name, info.bytes + sizeDelta);
            d = testCase.downloader(listing, zipFile);
        end

        function r = fetch(testCase, months, d, varargin)
            r = gracefoReading.fetchAeiLri1b(months, 'DataPool', testCase.pool, ...
                'Downloader', d, varargin{:});
        end

        function verifyPoolEmpty(testCase)
            testCase.verifyEmpty(dir(fullfile(testCase.pool, '**', '*.txt')), ...
                'nothing written to the pool');
        end
    end

    methods (Test, TestTags = {'contract'})
        function testUnpacksMonthAndWritesManifest(testCase)
            d = testCase.quarter2020(0);
            r = testCase.fetch("2020-01", d);
            folder = string(fullfile(testCase.pool, "GRACEFO", "LRI1B", "AEI_v52", "2020-01"));
            testCase.verifyEqual(r.folder, folder);
            testCase.verifyEqual(r.status, "downloaded");
            testCase.verifyEqual(r.archive, "AEI-LRI1B_v52_2020_q1.zip");
            testCase.verifyEqual(r.url, ...
                "https://example.invalid/resource/1/download/aei-lri1b_v52_2020_q1.zip", ...
                'the quarter URL is the listing''s');
            testCase.verifyEqual(testCase.log(2), r.url);
            testCase.verifySubstring(r.verified, "size of the quarter against the listing");
            manifest = fullfile(folder, "SHA256SUMS_AEI-LRI1B_v52_2020-01.txt");
            e = gracefoReading.internal.parseChecksumManifest(manifest);
            testCase.verifyEqual(sort(e.name), ...
                ["LRI1B_2020-01-01_Y_52.txt"; "LRI1B_2020-01-02_Y_52.txt"]);
            for k = 1:numel(e.name)
                testCase.verifyEqual(gracefoReading.internal.fileDigest( ...
                    fullfile(folder, e.name(k)), "SHA-256"), e.digest(k));
            end
            testCase.verifyEmpty(dir(fullfile(testCase.pool, '**', '*.zip')), 'zip not kept');
            testCase.verifyEmpty(dir(fullfile(testCase.pool, '**', '*.tgz')), 'tgz not kept');
            testCase.verifyFalse(isfolder(fullfile(testCase.pool, "GRACEFO", "LRI1B", ...
                "AEI_v52", "2020-02")), 'a month not asked for is not unpacked');
        end

        function testPresentMonthReadsNoListing(testCase)
            d = testCase.quarter2020(0);
            testCase.fetch("2020-01", d);
            n = numel(testCase.log);
            r = testCase.fetch(datetime(2020, 1, 20), d);
            testCase.verifyEqual(r.status, "present");
            testCase.verifyEqual(r.archive, "");
            testCase.verifyEqual(numel(testCase.log), n, 'nothing asked for');
        end

        function testArgumentErrors(testCase)
            d = testCase.quarter2020(0);
            testCase.verifyError(@() testCase.fetch("2020-01-01", d), ...
                'gracefoReading:fetchAeiLri1b:badMonth');
            testCase.verifyError(@() testCase.fetch("2020/01", d), ...
                'gracefoReading:fetchAeiLri1b:badMonth');
            testCase.verifyEmpty(testCase.log);
        end
    end

    methods (Test, TestTags = {'robustness'})
        function testSizeMismatchIsRefused(testCase)
            d = testCase.quarter2020(1);
            testCase.verifyError(@() testCase.fetch("2020-01", d), ...
                'gracefoReading:fetchAeiLri1b:sizeMismatch');
            testCase.verifyPoolEmpty();
        end

        function testDigestMismatchIsRefused(testCase)
            [d, zipFile] = testCase.quarter2020(0);
            name = "AEI-LRI1B_v52_2020_q1.zip";
            testCase.verifyError(@() testCase.fetch("2020-01", d, ...
                'Digests', [name, string(repmat('c', 1, 64))]), ...
                'gracefoReading:fetchArchive:digestMismatch');
            testCase.verifyPoolEmpty();
            r = testCase.fetch("2020-01", d, 'Digests', ...
                [name, gracefoReading.internal.fileDigest(zipFile, "SHA-256")]);
            testCase.verifySubstring(r.verified, "SHA-256 of the download");
        end

        function testMissingQuarterOrMonthIsRefused(testCase)
            d = testCase.quarter2020(0);
            testCase.verifyError(@() testCase.fetch("2020-04", d), ...
                'gracefoReading:fetchAeiLri1b:notPublished');
            testCase.verifyError(@() testCase.fetch("2020-03", d), ...
                'gracefoReading:fetchAeiLri1b:memberMissing');
            testCase.verifyPoolEmpty();
        end

        function testUnreadableListingIsRefused(testCase)
            junk = fullfile(testCase.work, "junk.json");
            fid = fopen(junk, 'w');
            fprintf(fid, '<html>maintenance</html>');
            fclose(fid);
            testCase.verifyError(@() testCase.fetch("2020-01", ...
                testCase.downloader(junk, junk)), ...
                'gracefoReading:fetchAeiLri1b:listingUnreadable');
            testCase.verifyPoolEmpty();
        end

        function testUnsafeZipMemberIsRefused(testCase)
            % MATLAB's zip cannot write "..", java.util.zip can
            name = "AEI-LRI1B_v52_2020_q1.zip";
            zipFile = fullfile(testCase.work, name);
            out = java.util.zip.ZipOutputStream(java.io.FileOutputStream(char(zipFile)));
            out.putNextEntry(java.util.zip.ZipEntry('../evil.txt'));
            out.write(uint8('evil'));
            out.closeEntry();
            out.close();
            info = dir(zipFile);
            d = testCase.downloader(testCase.buildListing(name, info.bytes), zipFile);
            testCase.verifyError(@() testCase.fetch("2020-01", d), ...
                'gracefoReading:fetchAeiLri1b:unsafeMember');
            testCase.verifyFalse(isfile(fullfile(fileparts(testCase.work), "evil.txt")));
            testCase.verifyPoolEmpty();
        end

        function testHyphenatedQuarterNameIsMatched(testCase)
            name = "AEI-LRI1B_v52_2018-q4.zip";
            zipFile = testCase.buildQuarter(name, datetime(2018, 12, 1));
            info = dir(zipFile);
            d = testCase.downloader(testCase.buildListing(name, info.bytes), zipFile);
            r = testCase.fetch("2018-12", d);
            testCase.verifyEqual(r.archive, name);
            testCase.verifyEqual(r.status, "downloaded");
        end
    end

    methods (Test, TestTags = {'metamorphic'})
        function testMonthsOfOneQuarterShareOneDownload(testCase)
            d = testCase.quarter2020(0);
            r = testCase.fetch(["2020-02", "2020-01", "2020-02"], d);
            testCase.verifyEqual(height(r), 2, 'a repeated month is fetched once');
            testCase.verifyEqual(r.month, datetime(2020, [2; 1], 1, 'Format', 'yyyy-MM'));
            testCase.verifyEqual(numel(testCase.log), 2, 'one listing, one zip');
            one = string(fullfile(testCase.work, "pool2"));
            mkdir(one);
            for m = ["2020-01", "2020-02"]
                gracefoReading.fetchAeiLri1b(m, 'DataPool', one, 'Downloader', d);
                a = gracefoReading.internal.aeiMonth(datetime(m, 'InputFormat', 'yyyy-MM'));
                f = "SHA256SUMS_AEI-LRI1B_v52_" + m + ".txt";
                testCase.verifyEqual(fileread(fullfile(one, a.folder, f)), ...
                    fileread(fullfile(testCase.pool, a.folder, f)), ...
                    'the same month, bitwise, whether fetched alone or with its quarter');
            end
        end
    end
end
