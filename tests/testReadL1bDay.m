classdef testReadL1bDay < matlab.unittest.TestCase
%TESTREADL1BDAY  gracefoReading.readL1bDay: one .mat file per day and satellite.
%
%   DESCRIPTION
%     readL1bDay reads every Level-1B product of a day and satellite
%     from the day's archives and keeps them as one .mat file. This
%     suite builds a tiny pool in a temporary folder, as testPoolFiles
%     does: the day's archives are made here with tar from the excerpts
%     committed in tests/data/realdata, under the upstream names, and
%     the day files are written into a second temporary folder.
%
%     Run with:
%       results = runtests('testReadL1bDay'); table(results)
%
%   COVERAGE
%     - contract: the file name and folder, one variable per product
%       plus meta, the fields of a product and of meta, "" and no file
%       without 'OutDir'
%     - oracle for the values: readL1b on the committed excerpt itself;
%       the product in the struct and the product loaded from the day
%       file equal it bit for bit (isequaln), for C, D and Y
%     - reuse: a second call loads the file (meta.reused, the archives
%       not opened: the pool's cache is deleted in between and stays
%       away); a changed archive, another 'Products', another
%       'TimeFormat' or 'Reuse' false read again
%     - 'Products': a subset, case-insensitive; none of them present is
%       noProducts
%     - the report (.rpt) beside a product in the archives is not read
%       and not named as skipped (makeDay puts two into every pool)
%     - robustness: a product file that cannot be read is left out and
%       named in meta.skipped, the day is still written; a second file
%       of one product (LRI1B release 52 beside 04) is named as
%       duplicateProduct; a satellite without a file is noProducts
%     - refusals: dataPoolRequired, badDay (two days, a zoned datetime,
%       free text), outDirInPool (and <pool>/cache allowed), a relative
%       'OutDir', an unknown satellite
%
%   ACCURACY AND LIMITATIONS
%     - The excerpts are the first records of real files; a whole real
%       day is read in testRealDataFull (deep tier).
%     - The half-written file (".part.mat") is not provoked: it needs a
%       process killed during save.
%
%   EXAMPLE
%     results = runtests('testReadL1bDay');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v5.0.0
%   Created:  2026-12-15
%   Updated:  2026-12-15
%   Author:   Matthias Weigelt with support of Anthropic Claude (Fable 5.2)

    properties
        pool string
        out string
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
            testCase.out = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.year = string(fullfile(testCase.pool, "GRACEFO", "L1B", "RL04", "2020"));
            mkdir(testCase.year);
        end
    end

    methods (Access = private)
        function a = makeArchive(testCase, set, members)
            % members: [N x 2] string, name inside the archive and the
            % committed excerpt (or "text:<content>") it is made from.
            import matlab.unittest.fixtures.TemporaryFolderFixture
            src = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            for k = 1:size(members, 1)
                to = fullfile(src, members(k, 1));
                if startsWith(members(k, 2), "text:")
                    fid = fopen(to, 'w');
                    fwrite(fid, char(extractAfter(members(k, 2), "text:")), 'char');
                    fclose(fid);
                else
                    copyfile(fullfile(testCase.realdata, members(k, 2)), to);
                end
            end
            a = string(fullfile(testCase.year, ...
                "gracefo_1B_2020-01-01_RL04.ascii." + set + ".tgz"));
            tar(a, cellstr(members(:, 1)), src);
        end

        function makeDay(testCase)
            same = @(n) [n, n];
            testCase.makeArchive("noLRI", [
                same("ACT1B_2020-01-01_C_04.txt")
                same("GNV1B_2020-01-01_C_04.txt")
                same("SCA1B_2020-01-01_C_04.txt")
                same("THR1B_2020-01-01_C_04.txt")
                same("MAS1B_2020-01-01_C_04.txt")
                same("KBR1B_2020-01-01_Y_04.txt")]);
            % the published archives hold a report beside each product
            testCase.makeArchive("LRI", [same("LRI1B_2020-01-01_Y_04.txt")
                "LRI1B_2020-01-01_Y_04.rpt", "text:a report, not a product"
                "ACT1B_2020-01-01_C_04.rpt", "text:a report, not a product"]);
            testCase.makeArchive("ACX", same("ACH1B_2020-01-01_D_04.txt"));
        end

        function [d, f] = day(testCase, satellite, varargin)
            [d, f] = gracefoReading.readL1bDay("2020-01-01", satellite, ...
                'DataPool', testCase.pool, 'OutDir', testCase.out, varargin{:});
        end

        function verifyProduct(testCase, got, excerpt, timeFormat)
            % oracle: readL1b on the committed excerpt
            [t, obs, aux] = gracefoReading.readL1b( ...
                fullfile(testCase.realdata, excerpt), 'TimeFormat', timeFormat);
            testCase.verifyTrue(isequaln(got.time, t), excerpt + ": time");
            testCase.verifyTrue(isequaln(got.obs, obs), excerpt + ": obs");
            aux.fileName = got.aux.fileName;        % the path differs, nothing else
            testCase.verifyTrue(isequaln(got.aux, aux), excerpt + ": aux");
            testCase.verifyEqual(got.file, string(excerpt));
        end
    end

    methods (Test, TestTags = {'contract'})
        function testOneFilePerDayAndSatellite(testCase)
            testCase.makeDay();
            [d, f] = testCase.day("C");
            testCase.verifyEqual(f, string(fullfile(testCase.out, "2020", ...
                "gracefoL1b_C_2020-01-01.mat")));
            testCase.verifyTrue(isfile(f));
            products = ["ACT1B" "GNV1B" "MAS1B" "SCA1B" "THR1B"];
            testCase.verifyEqual(sort(d.meta.products), products);
            testCase.verifyEqual(sort(string(fieldnames(d)))', sort([products "meta"]));
            testCase.verifyEqual(sort(string(who('-file', f)))', sort([products "meta"]), ...
                'one variable per product, and meta');
            testCase.verifyEqual(string(fieldnames(d.ACT1B))', ["time" "obs" "aux" "file"]);
            testCase.verifyClass(d.ACT1B.time, 'int64');
            m = d.meta;
            testCase.verifyEqual(m.day, datetime(2020, 1, 1));
            testCase.verifyEqual(m.satellite, "C");
            testCase.verifyFalse(m.reused);
            testCase.verifyEmpty(m.skipped);
            testCase.verifyEqual(m.requested, "all");
            testCase.verifyEqual(m.timeFormat, "gpsns");
            testCase.verifyEqual(m.toolbox, string(gracefoReading.version()));
            testCase.verifyEqual(numel(m.archives), 3, 'noLRI, LRI and ACX are in the pool');
            % only the day file was written into OutDir
            q = dir(fullfile(testCase.out, '**', '*'));
            testCase.verifyEqual(string({q(~[q.isdir]).name}), "gracefoL1b_C_2020-01-01.mat");
        end

        function testWithoutOutDirNothingIsWritten(testCase)
            testCase.makeDay();
            [d, f] = gracefoReading.readL1bDay(datetime(2020, 1, 1, 13, 0, 0), "Y", ...
                'DataPool', testCase.pool);
            testCase.verifyEqual(f, "");
            testCase.verifyEqual(sort(d.meta.products), ["KBR1B" "LRI1B"]);
            testCase.verifyEmpty(dir(fullfile(testCase.out, '**', '*.mat')));
        end

        function testRefusals(testCase)
            testCase.makeDay();
            p = {'DataPool', testCase.pool};
            testCase.verifyError(@() gracefoReading.readL1bDay("2020-01-01", "C"), ...
                'gracefoReading:readL1bDay:dataPoolRequired');
            testCase.verifyError(@() gracefoReading.readL1bDay( ...
                datetime(2020, 1, 1:2), "C", p{:}), 'gracefoReading:readL1bDay:badDay');
            testCase.verifyError(@() gracefoReading.readL1bDay( ...
                datetime(2020, 1, 1, 'TimeZone', 'UTC'), "C", p{:}), ...
                'gracefoReading:readL1bDay:badDay');
            testCase.verifyError(@() gracefoReading.readL1bDay("1 January", "C", p{:}), ...
                'gracefoReading:readL1bDay:badDay');
            testCase.verifyError(@() gracefoReading.readL1bDay("2020-01-01", "C", p{:}, ...
                'OutDir', testCase.year), 'gracefoReading:readL1bDay:outDirInPool');
            testCase.verifyError(@() gracefoReading.readL1bDay("2020-01-01", "C", p{:}, ...
                'OutDir', "days"), 'gracefoReading:path:notAbsolute');
            testCase.verifyError(@() gracefoReading.readL1bDay("2020-01-01", "A", p{:}), ...
                'MATLAB:validators:mustBeMember');
            testCase.verifyError(@() gracefoReading.readL1bDay("2020-01-02", "C", p{:}), ...
                'gracefoReading:poolFiles:missingArchive');
            % below <pool>/cache a day file is allowed
            [~, f] = gracefoReading.readL1bDay("2020-01-01", "C", p{:}, ...
                'OutDir', fullfile(testCase.pool, "cache", "days"));
            testCase.verifyTrue(isfile(f));
        end
    end

    methods (Test, TestTags = {'precision'})
        function testProductsEqualReadL1b(testCase)
            testCase.makeDay();
            sets = {"C", ["ACT1B" "GNV1B" "SCA1B" "THR1B" "MAS1B"]
                    "D", "ACH1B"
                    "Y", ["KBR1B" "LRI1B"]};
            for k = 1:size(sets, 1)
                sat = sets{k, 1};
                [d, f] = testCase.day(sat);
                s = load(f);
                for p = sets{k, 2}
                    excerpt = p + "_2020-01-01_" + sat + "_04.txt";
                    testCase.verifyProduct(d.(p), excerpt, "gpsns");
                    testCase.verifyProduct(s.(p), excerpt, "gpsns");
                end
            end
        end

        function testTimeFormatIsReadL1bs(testCase)
            testCase.makeDay();
            d = testCase.day("C", 'TimeFormat', "datetime", 'Products', "ACT1B");
            testCase.verifyClass(d.ACT1B.time, 'datetime');
            testCase.verifyProduct(d.ACT1B, "ACT1B_2020-01-01_C_04.txt", "datetime");
            d = testCase.day("C", 'TimeFormat', "mjd", 'Products', "ACT1B");
            testCase.verifyProduct(d.ACT1B, "ACT1B_2020-01-01_C_04.txt", "mjd");
        end
    end

    methods (Test, TestTags = {'metamorphic'})
        function testReuseLoadsTheFile(testCase)
            testCase.makeDay();
            [d1, f] = testCase.day("C");
            first = dir(f);
            % the cache of the archives goes: a reused day opens no archive
            cache = fullfile(testCase.pool, "cache");
            rmdir(cache, 's');
            d2 = testCase.day("C");
            testCase.verifyTrue(d2.meta.reused);
            testCase.verifyFalse(isfolder(cache), 'no archive was opened');
            d2.meta.reused = false;
            testCase.verifyTrue(isequaln(d1, d2), 'the loaded day is the day read');
            testCase.verifyEqual(dir(f).datenum, first.datenum, 'the file was not rewritten');
        end

        function testReadAgainWhenTheRequestOrTheArchivesChange(testCase)
            testCase.makeDay();
            testCase.day("C");
            d = testCase.day("C", 'Products', ["act1b" "SCA1B"]);
            testCase.verifyFalse(d.meta.reused, 'another Products');
            testCase.verifyEqual(sort(d.meta.products), ["ACT1B" "SCA1B"]);
            testCase.verifyEqual(d.meta.requested, ["ACT1B" "SCA1B"]);
            d = testCase.day("C", 'Products', ["ACT1B" "SCA1B"]);
            testCase.verifyTrue(d.meta.reused, 'the same Products, any case');
            d = testCase.day("C", 'Products', ["ACT1B" "SCA1B"], 'TimeFormat', "mjd");
            testCase.verifyFalse(d.meta.reused, 'another TimeFormat');
            d = testCase.day("C", 'Products', ["ACT1B" "SCA1B"], 'TimeFormat', "mjd", ...
                'Reuse', false);
            testCase.verifyFalse(d.meta.reused, 'Reuse false');
            % an archive of the day changes (a product is added to it)
            same = @(n) [n, n];
            testCase.makeArchive("LRI", [same("LRI1B_2020-01-01_Y_04.txt")
                same("AHK1B_2020-01-01_C_04.txt")]);
            d = testCase.day("C", 'Products', ["ACT1B" "SCA1B"], 'TimeFormat', "mjd");
            testCase.verifyFalse(d.meta.reused, 'a changed archive');
            d = testCase.day("C");
            testCase.verifyTrue(ismember("AHK1B", d.meta.products));
        end
    end

    methods (Test, TestTags = {'robustness'})
        function testUnreadableProductIsSkippedAndNamed(testCase)
            same = @(n) [n, n];
            testCase.makeArchive("noLRI", [same("ACT1B_2020-01-01_C_04.txt")
                "IMU1B_2020-01-01_C_04.txt", "text:this is not a Level-1B file"]);
            [d, f] = testCase.day("C");
            testCase.verifyEqual(d.meta.products, "ACT1B");
            testCase.verifyEqual(numel(d.meta.skipped), 1);
            testCase.verifyEqual(d.meta.skipped.product, "IMU1B");
            testCase.verifyEqual(d.meta.skipped.file, "IMU1B_2020-01-01_C_04.txt");
            testCase.verifyTrue(startsWith(d.meta.skipped.identifier, "gracefoReading:"));
            testCase.verifyTrue(isfile(f), 'the day is written without the product');
            testCase.verifyFalse(isfield(d, 'IMU1B'));
            % a satellite without any file, and products that are not there
            testCase.verifyError(@() testCase.day("D"), ...
                'gracefoReading:readL1bDay:noProducts');
            testCase.verifyError(@() testCase.day("C", 'Products', "SCA1B"), ...
                'gracefoReading:readL1bDay:noProducts');
            % nothing readable at all
            testCase.verifyError(@() testCase.day("C", 'Products', "IMU1B"), ...
                'gracefoReading:readL1bDay:noProducts');
        end

        function testSecondFileOfAProductIsNamed(testCase)
            same = @(n) [n, n];
            testCase.makeArchive("LRI", [same("LRI1B_2020-01-01_Y_04.txt")
                same("LRI1B_2020-01-01_Y_52.txt")]);
            d = testCase.day("Y");
            testCase.verifyEqual(d.meta.products, "LRI1B");
            testCase.verifyEqual(d.LRI1B.file, "LRI1B_2020-01-01_Y_04.txt", ...
                'the first by name is read');
            testCase.verifyEqual(d.meta.skipped.identifier, "duplicateProduct");
            testCase.verifyEqual(d.meta.skipped.file, "LRI1B_2020-01-01_Y_52.txt");
        end
    end
end
