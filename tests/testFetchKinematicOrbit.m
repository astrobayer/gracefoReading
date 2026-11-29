classdef testFetchKinematicOrbit < matlab.unittest.TestCase
%TESTFETCHKINEMATICORBIT  gracefoReading.fetchKinematicOrbit against an injected downloader.
%
%   DESCRIPTION
%     NOTHING IS DOWNLOADED. Every point passes a 'Downloader' that
%     copies a gzip file the test built itself and records every URL it
%     was asked for; the pool is a temporary folder given as 'DataPool'.
%     The URLs are compared with gracefoReading.internal.
%     itsgKinematicFile, which testDataSources compares with the URL
%     tests/data/SOURCES.json records (read off the ITSG server listing,
%     2026-11-28): the oracle for the names is that listing.
%
%     Run with:
%       results = runtests('testFetchKinematicOrbit'); table(results)
%
%   COVERAGE
%     - one file per day and satellite, kept compressed and byte-equal to
%       what was served, in ITSG/operational/<sat>/kinematicOrbit/<yyyy>/
%     - a second call finds the files present and downloads nothing
%     - a file that does not decode as gzip is refused (corruptGzip) and
%       nothing is written; a 'Digests' mismatch is refused
%     - several days in one call equal one call per day
%     - every documented argument error
%
%   ACCURACY AND LIMITATIONS
%     - The served bytes are synthetic text, gzip-compressed with
%       MATLAB's gzip: what is tested is the transport, not the reading
%       (testItsgProducts reads the real file).
%
%   EXAMPLE
%     results = runtests('testFetchKinematicOrbit');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v1.7.0
%   Created:  2026-11-29
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties
        pool string
        work string
        served string
        log string = strings(0, 1)
    end

    methods (TestMethodSetup)
        function makeFolders(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            testCase.pool = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.work = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.log = strings(0, 1);
            txt = fullfile(testCase.work, "orbit.txt");
            fid = fopen(txt, 'w');
            fprintf(fid, '# synthetic kinematic orbit\n');
            fclose(fid);
            gzip(char(txt));
            testCase.served = txt + ".gz";
        end
    end

    methods (Access = private)
        function d = downloader(testCase, served)
            d = @(url, file) testCase.serve(url, file, served);
        end

        function serve(testCase, url, file, served)
            testCase.log(end+1, 1) = string(url);
            copyfile(served, file);
        end

        function r = fetch(testCase, days, varargin)
            r = gracefoReading.fetchKinematicOrbit(days, 'DataPool', testCase.pool, ...
                'Downloader', testCase.downloader(testCase.served), varargin{:});
        end
    end

    methods (Test, TestTags = {'contract'})
        function testKeptCompressedInTheOwnersFolder(testCase)
            r = testCase.fetch(datetime(2020, 1, 1));
            testCase.verifyEqual(r.satellite, ["GRACEFO-1"; "GRACEFO-2"]);
            testCase.verifyEqual(r.status, ["downloaded"; "downloaded"]);
            want = strings(2, 1);
            for k = 1:2
                f = gracefoReading.internal.itsgKinematicFile(datetime(2020, 1, 1), ...
                    r.satellite(k));
                want(k) = f.url;
                testCase.verifyEqual(r.folder(k), string(fullfile(testCase.pool, ...
                    "ITSG", "operational", r.satellite(k), "kinematicOrbit", "2020")));
                kept = fullfile(r.folder(k), r.satellite(k) + ...
                    "_kinematicOrbit_2020-01-01.txt.gz");
                testCase.verifyEqual(gracefoReading.internal.fileDigest(kept, "SHA-256"), ...
                    gracefoReading.internal.fileDigest(testCase.served, "SHA-256"), ...
                    'kept as served, compressed');
            end
            testCase.verifyEqual(testCase.log, want);
            testCase.verifyEqual(r.verified, repmat("gzip stream decodes", 2, 1));
        end

        function testSecondCallIsPresent(testCase)
            testCase.fetch("2020-01-01", 'Satellites', "GRACEFO-1");
            r = testCase.fetch("2020-01-01", 'Satellites', "GRACEFO-1");
            testCase.verifyEqual(r.status, "present");
            testCase.verifyEqual(numel(testCase.log), 1, 'downloaded once');
        end

        function testArgumentErrors(testCase)
            testCase.verifyError(@() testCase.fetch("2020/01/01"), ...
                'gracefoReading:fetchKinematicOrbit:badDay');
            testCase.verifyError(@() testCase.fetch("2020-01-01", ...
                'Satellites', "CHAMP"), ...
                'gracefoReading:fetchKinematicOrbit:unknownSatellite');
            testCase.verifyEmpty(testCase.log);
        end
    end

    methods (Test, TestTags = {'robustness'})
        function testCorruptGzipIsRefused(testCase)
            bad = fullfile(testCase.work, "bad.gz");
            fid = fopen(bad, 'w');
            fprintf(fid, 'not gzip');
            fclose(fid);
            testCase.verifyError(@() gracefoReading.fetchKinematicOrbit("2020-01-01", ...
                'Satellites', "GRACEFO-2", 'DataPool', testCase.pool, ...
                'Downloader', testCase.downloader(bad)), ...
                'gracefoReading:fetchArchive:corruptGzip');
            testCase.verifyEmpty(dir(fullfile(testCase.pool, '**', '*.gz')), ...
                'nothing written');
        end

        function testDigestMismatchIsRefused(testCase)
            name = "GRACEFO-1_kinematicOrbit_2020-01-01.txt.gz";
            testCase.verifyError(@() testCase.fetch("2020-01-01", ...
                'Satellites', "GRACEFO-1", 'Digests', [name, string(repmat('a', 1, 64))]), ...
                'gracefoReading:fetchArchive:digestMismatch');
            sha = gracefoReading.internal.fileDigest(testCase.served, "SHA-256");
            r = testCase.fetch("2020-01-01", 'Satellites', "GRACEFO-1", ...
                'Digests', [name, sha]);
            testCase.verifyEqual(r.verified, ...
                "SHA-256 of the download; gzip stream decodes");
        end
    end

    methods (Test, TestTags = {'metamorphic'})
        function testManyDaysEqualOneCallPerDay(testCase)
            days = datetime(2020, 1, 1) + caldays([0 1 1 2]);
            r = testCase.fetch(days, 'Satellites', "GRACEFO-1");
            testCase.verifyEqual(height(r), 3, 'a repeated day is fetched once');
            many = testCase.log;
            testCase.log = strings(0, 1);
            other = string(fullfile(testCase.work, "pool2"));
            mkdir(other);
            for d = unique(days)
                gracefoReading.fetchKinematicOrbit(d, 'Satellites', "GRACEFO-1", ...
                    'DataPool', other, 'Downloader', testCase.downloader(testCase.served));
            end
            testCase.verifyEqual(testCase.log, many, 'bitwise the same requests');
        end
    end
end
