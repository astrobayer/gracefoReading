classdef testBatchTools < matlab.unittest.TestCase
%TESTBATCHTOOLS  Unit tests for the batch and interoperability functions.
%
%   DESCRIPTION
%     Covers the functions added for multi-file processing:
%     gracefoReading.findGaps, gracefoReading.findL1bFiles,
%     gracefoReading.readGroopsInstrument and the cross-file
%     monotonicity check of gracefoReading.readL1bMulti. All fixtures
%     are synthetic and written to a temporary folder removed on
%     teardown, so no archive is required.
%
%     Run with:
%       results = runtests('testBatchTools'); table(results)
%
%   COVERAGE
%     - findGaps on empty, one-record and NaN input, a non-positive
%       'NominalInterval', and the zero median step of a long-format
%       product (numerics review R-001, R-002, R-004, 2026-12-03)
%     - findGaps 'NominalRate' (deprecated alias of 'NominalInterval',
%       2.6.0): identical output incl. stats.nominalRate ==
%       stats.nominalInterval, and conflictingOptions when both given
%     - findGaps: gap detection with estimated and explicit rate,
%       gap-free series, identical results for MJD-pair, datetime and
%       int64 input including a midnight rollover, segment table,
%       notSorted and badTimeFormat errors
%     - findL1bFiles: recursive and flat search, .gz files, satellite
%       and release filters, date-range narrowing, missing-day report,
%       rejection of decoy names, empty result without error
%     - findL1bFiles (2.6.0): a 'DateRange' lower bound with a time of
%       day keeps that day's file (it was dropped and reported missing);
%       'DateRange' as "yyyy-mm-dd" text, one or two elements, equal to
%       the datetime form; badDateRange; badSatellite for a Satellite
%       longer than one letter (GRACEC, GRACEFO-1)
%     - readL1bMulti: timeNotMonotonic warning on overlapping files
%       and warning-free concatenation in correct order; the
%       findL1bFiles -> readL1bMulti workflow run end to end on the
%       [K x 1] column findL1bFiles returns (G-01); 'DropZeroTime'
%       forwarded to every file and numRecordsZeroTime per file (#29)
%     - readGroopsInstrument: roundtrip against writeGroopsInstrument
%       including header fields, badFormat and countMismatch errors,
%       exact int64 nanoseconds from hand-written digit fixtures,
%       agreement of the three 'TimeFormat' representations, the
%       midnight rounding carry, correct rounding of the first 18
%       fractional digits and truncation past them, a record line with
%       the wrong column count, and refusal of exponential, signed and
%       non-numeric tags
%     - writeGroopsInstrument (2.6.0): 'Format' (deprecated alias of
%       'NumberFormat') writes byte-identical files, conflictingOptions
%       when both are given, badTimeFormat for int64 time and for a
%       datetime with a TimeZone
%
%   ACCURACY AND LIMITATIONS
%     - The GROOPS roundtrip is checked to better than 1e-5 s, the
%       resolution limit of the decimal-MJD time tag as the WRITER
%       forms it; the reader itself is exact to the printed digits and
%       is tested separately against fixtures written as literal text.
%       Neither can verify compatibility with a real GROOPS
%       installation; reading real GROOPS output (the TU Graz orbit
%       products) is tested in testItsgProducts.
%     - Nanosecond expectations are derived independently in Python
%       from the printed digits before being hardcoded here, per
%       HANDOVER.md section D.
%     - findL1bFiles is tested against the PO.DAAC naming convention
%       only, since that is the convention the function documents.
%     - Gap fixtures are built from exact arithmetic, so tolerances are
%       tight (1e-6 s or better).
%
%   EXAMPLE
%     results = runtests('testBatchTools');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v6.1.0
%   Created:  2026-08-01
%   Updated:  2026-12-09
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties
        workDir
    end

    methods (TestClassSetup)
        function addToPath(testCase)
            here = fileparts(mfilename('fullpath'));
            codeDir = fileparts(here);   % toolbox root (contains +gracefoReading)
            % only touch the path if the toolbox is not already on it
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
        function f = writeSimple(testCase, name, gpsTimes)
            f = fullfile(testCase.workDir, name);
            fid = fopen(f, 'wt');
            fprintf(fid, 'header:\n  dimensions:\n    num_records: %d\n', numel(gpsTimes));
            fprintf(fid, '  variables:\n    - gps_time:\n        units: second\n');
            fprintf(fid, '    - val:\n        units: m\n# End of YAML header\n');
            for k = 1:numel(gpsTimes)
                fprintf(fid, '%.6f %.6f\n', gpsTimes(k), k);
            end
            fclose(fid);
        end

        function f = writeRawGroops(testCase, name, timeTokens, dataRows)
            % Writes the time tag as literal TEXT, which writeGroopsInstrument
            % cannot do: it forms the decimal MJD as a double first. Digits
            % below the double's 0.63 us ulp only survive if they are printed
            % directly, so the exactness tests need this fixture.
            f = fullfile(testCase.workDir, name);
            fid = fopen(f, 'w');
            fprintf(fid, 'groops instrument version=20200123\n');
            fprintf(fid, '0 %d\n', size(dataRows, 2));
            fprintf(fid, '%d\n', numel(timeTokens));
            for r = 1:numel(timeTokens)
                fprintf(fid, '%s', timeTokens(r));
                fprintf(fid, ' %.16e', dataRows(r, :));
                fprintf(fid, '\n');
            end
            fclose(fid);
        end
    end

    methods (Test)

        function testFindGapsBasic(testCase)
            % 10 s sampling, records at 0..50 and 90..120: one 40 s gap
            gps = [0:10:50, 90:10:120]';
            t = [repmat(51544, numel(gps), 1), 43200 + gps];
            [gaps, stats] = gracefoReading.findGaps(t);

            testCase.verifyEqual(stats.nominalRate, 10, 'AbsTol', 1e-9);
            testCase.verifyTrue(stats.rateEstimated);
            testCase.verifyEqual(stats.numGaps, 1);
            testCase.verifyEqual(gaps.indexBefore, 6);
            testCase.verifyEqual(gaps.indexAfter, 7);
            testCase.verifyEqual(gaps.durationSec, 40, 'AbsTol', 1e-9);
            testCase.verifyEqual(gaps.missingRecords, 3);
            testCase.verifyEqual(stats.totalMissing, 3);
            testCase.verifyEqual(stats.segments, [1 6; 7 10]);
        end

        function testFindGapsNoGapsAndExplicitRate(testCase)
            t = [repmat(51544, 5, 1), (0:4)' * 5];
            [gaps, stats] = gracefoReading.findGaps(t, 'NominalInterval', 5);
            testCase.verifyEqual(height(gaps), 0);
            testCase.verifyFalse(stats.rateEstimated);
            testCase.verifyEqual(stats.longestGapSec, 0);
            testCase.verifyEqual(stats.segments, [1 5]);
        end

        function testFindGapsAllTimeFormats(testCase)
            % day rollover included: MJD pair, datetime, int64 ns agree.
            % 5 s sampling continuous across midnight, then one 25 s gap.
            tPair = [51544 86390; 51544 86395; 51545 0; 51545 25];
            [g1, s1] = gracefoReading.findGaps(tPair, 'NominalInterval', 5);

            tDt = datetime(2000,1,1) + days(tPair(:,1) - 51544) + seconds(tPair(:,2));
            [g2, s2] = gracefoReading.findGaps(tDt, 'NominalInterval', 5);

            tNs = int64((tPair(:,1) - 51544) * 86400 - 43200 + tPair(:,2)) * int64(1e9);
            [g3, s3] = gracefoReading.findGaps(tNs, 'NominalInterval', 5);

            testCase.verifyEqual(s1.numGaps, 1);
            testCase.verifyEqual(g1.indexBefore, 3);
            testCase.verifyEqual(g2.durationSec, g1.durationSec, 'AbsTol', 1e-6);
            testCase.verifyEqual(g3.durationSec, g1.durationSec, 'AbsTol', 1e-6);
            testCase.verifyEqual(s2.numGaps, 1);
            testCase.verifyEqual(s3.numGaps, 1);
            % reporting uses MJD pairs in all cases
            testCase.verifyEqual(g2.mjdAfter, 51545);
            testCase.verifyEqual(g3.mjdAfter, 51545);
        end

        function testFindGapsErrors(testCase)
            tBad = [51544 10; 51544 5];
            testCase.verifyError(@() gracefoReading.findGaps(tBad), ...
                'gracefoReading:findGaps:notSorted');
            testCase.verifyError(@() gracefoReading.findGaps(ones(3)), ...
                'gracefoReading:findGaps:badTimeFormat');
        end

        function testFindGapsEdgeInputs(testCase)
            % review R-002 / R-004: an empty series raised
            % MATLAB:badsubscript, a NaN epoch silently hid every gap
            for tIn = {zeros(0, 2), int64.empty(0, 1), datetime.empty(0, 1)}
                [g, st] = gracefoReading.findGaps(tIn{1});
                testCase.verifyEqual(height(g), 0, class(tIn{1}));
                testCase.verifyEqual(st.n, 0);
                testCase.verifySize(st.segments, [0, 2]);
            end
            [g, st] = gracefoReading.findGaps([58849 0]);
            testCase.verifyEqual(height(g), 0);
            testCase.verifyEqual(st.segments, [1 1]);
            testCase.verifyError(@() gracefoReading.findGaps([58849 0; 58849 NaN; 58849 2]), ...
                'gracefoReading:findGaps:nonFiniteTime');
            testCase.verifyError(@() gracefoReading.findGaps([58849 0; 58849 1], ...
                'NominalInterval', 0), 'gracefoReading:findGaps:badNominalRate');
            testCase.verifyError(@() gracefoReading.findGaps([58849 0; 58849 1], ...
                'NominalInterval', -1), 'gracefoReading:findGaps:badNominalRate');
        end

        function testFindGapsRefusesLongFormatRate(testCase)
            % review R-001: on the long-format LHK1B (several records per
            % epoch) the median step is 0 and every step became a gap
            % with Inf missing records; refused now, and an explicit
            % rate still works
            here = fileparts(mfilename('fullpath'));
            p = fullfile(here, 'data', 'realdata', 'LHK1B_2020-01-01_C_04.txt');
            w = warning('off', 'all'); c = onCleanup(@() warning(w));
            t = gracefoReading.readL1b(p);
            clear c
            testCase.verifyError(@() gracefoReading.findGaps(t), ...
                'gracefoReading:findGaps:noNominalRate');
            [g, st] = gracefoReading.findGaps(t, 'NominalInterval', 1);
            testCase.verifyTrue(all(isfinite(g.missingRecords)));
            testCase.verifyEqual(st.nominalInterval, 1);
        end

        function testFindL1bFiles(testCase)
            d = testCase.workDir;
            mkdir(fullfile(d, 'sub'));
            touch = @(p) fclose(fopen(p, 'w'));
            touch(fullfile(d, 'ACT1B_2020-01-01_C_04.txt'));
            touch(fullfile(d, 'sub', 'ACT1B_2020-01-03_C_04.txt'));      % recursion
            touch(fullfile(d, 'ACT1B_2020-01-02_D_04.txt'));             % other sat
            touch(fullfile(d, 'ACT1B_2020-01-04_C_04.txt.gz'));          % gz
            touch(fullfile(d, 'ACT1B_2020-01-05_C_03.txt'));             % other release
            touch(fullfile(d, 'KBR1B_2020-01-01_Y_04.txt'));             % other product
            touch(fullfile(d, 'ACT1B_notadate_C_04.txt'));               % bad name

            [files, rep] = gracefoReading.findL1bFiles(d, "ACT1B", 'Satellite', "C");
            [~, names] = cellfun(@fileparts, cellstr(files), 'UniformOutput', false);
            testCase.verifyEqual(numel(files), 3);
            testCase.verifyTrue(issorted(rep.dates));
            testCase.verifyEqual(rep.firstDate, datetime(2020,1,1));
            testCase.verifyEqual(rep.lastDate, datetime(2020,1,4));
            testCase.verifyEqual(rep.missingDates, datetime(2020,1,2));
            testCase.verifyTrue(any(contains(string(names), "2020-01-04")));  % gz found

            % date range narrows the result
            f2 = gracefoReading.findL1bFiles(d, "ACT1B", 'Satellite', "C", ...
                'DateRange', [datetime(2020,1,1), datetime(2020,1,3)]);
            testCase.verifyEqual(numel(f2), 2);

            % non-recursive: file in sub/ not found
            f3 = gracefoReading.findL1bFiles(d, "ACT1B", 'Satellite', "C", ...
                'Recursive', false);
            testCase.verifyEqual(numel(f3), 2);

            % nothing found is an empty result, not an error
            f4 = gracefoReading.findL1bFiles(d, "LRI1B");
            testCase.verifyEmpty(f4);
        end

        function testFindGapsNominalRateAliasIsIdentical(testCase)
            % A-001: 'NominalRate' was an interval in seconds under the
            % name of a rate. The new name must not change a single number.
            gps = [0:10:50, 90:10:120]';
            t = [repmat(51544, numel(gps), 1), 43200 + gps];
            [gNew, sNew] = gracefoReading.findGaps(t, 'NominalInterval', 10);
            [gOld, sOld] = testCase.verifyWarning(@() gracefoReading.findGaps(t, ...
                'NominalRate', 10), 'gracefoReading:options:deprecatedName');   % 6.0.0
            testCase.verifyEqual(gOld, gNew);
            testCase.verifyEqual(sOld, sNew);
            testCase.verifyEqual(sNew.nominalInterval, 10);
            testCase.verifyEqual(sNew.nominalRate, sNew.nominalInterval);
            % the estimated interval is reported under both names too
            [~, sEst] = gracefoReading.findGaps(t);
            testCase.verifyEqual(sEst.nominalRate, sEst.nominalInterval);
            % the alias is validated like the new name
            testCase.verifyError(@() gracefoReading.findGaps(t, 'NominalRate', 0), ...
                'gracefoReading:findGaps:badNominalRate');
        end

        function testFindGapsConflictingIntervalOptions(testCase)
            t = [repmat(51544, 3, 1), (0:2)' * 5];
            testCase.verifyError(@() gracefoReading.findGaps(t, ...
                'NominalInterval', 5, 'NominalRate', 5), ...
                'gracefoReading:options:duplicateName');
        end

        function testFindL1bFilesDateRangeForms(testCase)
            % A-005 / behaviour fix (2.6.0). A lower bound with a time of
            % day dropped that day's file, and missingDates (which does
            % dateshift) then reported the same day missing.
            d = testCase.workDir;
            touch = @(p) fclose(fopen(p, 'w'));
            touch(fullfile(d, 'ACT1B_2020-01-01_C_04.txt'));
            touch(fullfile(d, 'ACT1B_2020-01-02_C_04.txt'));
            touch(fullfile(d, 'ACT1B_2020-01-03_C_04.txt'));

            [f, rep] = gracefoReading.findL1bFiles(d, "ACT1B", 'DateRange', ...
                [datetime(2020,1,1,6,0,0), datetime(2020,1,2,6,0,0)]);
            testCase.verifyNumElements(f, 2);
            testCase.verifyEqual(rep.dates, [datetime(2020,1,1); datetime(2020,1,2)]);
            testCase.verifyEmpty(rep.missingDates);

            % text as downloadL1b takes it: equal to the datetime form
            [fDt, rDt] = gracefoReading.findL1bFiles(d, "ACT1B", 'DateRange', ...
                [datetime(2020,1,2), datetime(2020,1,3)]);
            [fTx, rTx] = gracefoReading.findL1bFiles(d, "ACT1B", 'DateRange', ...
                ["2020-01-02", "2020-01-03"]);
            testCase.verifyEqual(fTx, fDt);
            testCase.verifyEqual(rTx, rDt);
            % one element is one day, as string, char or cellstr
            for one = {"2020-01-02", '2020-01-02', {'2020-01-02'}}
                [f1, r1] = gracefoReading.findL1bFiles(d, "ACT1B", 'DateRange', one{1});
                testCase.verifyNumElements(f1, 1);
                testCase.verifyEqual(r1.dates, datetime(2020,1,2));
            end
            % order of the two is irrelevant, as for datetime
            fRev = gracefoReading.findL1bFiles(d, "ACT1B", 'DateRange', ...
                ["2020-01-03", "2020-01-02"]);
            testCase.verifyEqual(fRev, fDt);

            for bad = {"2020/01/02", ["2020-01-01", "2020-01-02", "2020-01-03"]}
                testCase.verifyError(@() gracefoReading.findL1bFiles(d, "ACT1B", ...
                    'DateRange', bad{1}), 'gracefoReading:findL1bFiles:badDateRange');
            end
            % 6.0.0: a number is no date of either admitted class (datetime, text)
            testCase.verifyError(@() gracefoReading.findL1bFiles(d, "ACT1B", ...
                'DateRange', 738000), 'gracefoReading:options:badType');
        end

        function testFindL1bFilesRefusesLongSatellite(testCase)
            % A-002: the name carries one letter, so "GRACEC" (TN-01) or
            % "GRACEFO-1" (ITSG) matched nothing and looked like an empty
            % archive. Refused now; single letters behave as before.
            d = testCase.workDir;
            fclose(fopen(fullfile(d, 'ACT1B_2020-01-01_C_04.txt'), 'w'));
            for sat = ["GRACEC", "GRACEFO-1", "CC"]
                testCase.verifyError(@() gracefoReading.findL1bFiles(d, "ACT1B", ...
                    'Satellite', sat), 'gracefoReading:findL1bFiles:badSatellite', ...
                    sprintf('Satellite "%s" should have been refused', sat));
            end
            testCase.verifyNumElements( ...
                gracefoReading.findL1bFiles(d, "ACT1B", 'Satellite', "C"), 1);
            testCase.verifyEmpty( ...
                gracefoReading.findL1bFiles(d, "ACT1B", 'Satellite', "D"));
        end

        function testFindL1bFilesOutputFeedsMultiDirectly(testCase)
            % G-01 / O-11, issue #16. findL1bFiles returns a [K x 1]
            % column and readL1bMulti declared fileNames (1,:), so the
            % two-line workflow printed in BOTH help blocks raised a
            % size-validation error for K > 1. This is the documented
            % workflow run end to end; it fails on the old declaration.
            localQuietZeroTime(testCase);   % fixture uses tag 0
            d = testCase.workDir;
            testCase.writeSimple('ACT1B_2020-01-01_C_04.txt', [0; 43200]);
            testCase.writeSimple('ACT1B_2020-01-02_C_04.txt', [86400; 129600]);

            files = gracefoReading.findL1bFiles(d, "ACT1B", 'Satellite', "C");
            testCase.verifySize(files, [2, 1], ...
                'findL1bFiles is expected to return a column.');

            [t, obs, aux] = gracefoReading.readL1bMulti(files);
            testCase.verifySize(t, [4, 2]);
            testCase.verifySize(obs, [4, 1]);
            testCase.verifyEqual(aux.recordsPerFile, [2; 2]);
            % aux.fileNames stays a column whatever the caller passed
            testCase.verifySize(aux.fileNames, [2, 1]);
        end

        function testMultiMonotonicWarning(testCase)
            % tag 10, not 0: a zero tag is a placeholder and warns (#29)
            f1 = testCase.writeSimple('day1.txt', [10; 100]);
            f2 = testCase.writeSimple('day2.txt', [50; 150]);   % overlaps day1
            testCase.verifyWarning( ...
                @() gracefoReading.readL1bMulti([string(f1), string(f2)]), ...
                'gracefoReading:readL1bMulti:timeNotMonotonic');
            % correct order: no warning
            f3 = testCase.writeSimple('day3.txt', [200; 300]);
            testCase.verifyWarningFree( ...
                @() gracefoReading.readL1bMulti([string(f1), string(f3)]));
        end

        function testMultiForwardsDropZeroTime(testCase)
            % Issue #29: a zero tag in one file reaches readL1bMulti's
            % monotonicity check unless it is dropped per file.
            f1 = testCase.writeSimple('day1.txt', [10; 0; 20]);
            f2 = testCase.writeSimple('day2.txt', [30; 40]);
            files = [string(f1), string(f2)];
            ws = warning('off', 'gracefoReading:readL1b:zeroTime');
            testCase.addTeardown(@() warning(ws));
            testCase.verifyWarning(@() gracefoReading.readL1bMulti(files), ...
                'gracefoReading:readL1bMulti:timeNotMonotonic');
            [t, obs, aux] = testCase.verifyWarningFree(@() ...
                gracefoReading.readL1bMulti(files, 'DropZeroTime', true, ...
                'TimeFormat', 'gpsns'));
            testCase.verifyEqual(t, int64([10; 20; 30; 40]) * int64(1e9));
            testCase.verifyEqual(obs, [1; 3; 1; 2], 'AbsTol', 1e-12);
            testCase.verifyEqual(aux.numRecordsZeroTime, [1; 0]);
            testCase.verifyEqual(aux.recordsPerFile, [2; 2]);
        end

        function testGroopsReaderRoundtrip(testCase)
            t = [58849, 0; 58849, 43200.5; 58850, 100];
            data = [1.5, -2.5; 3.5, -4.5; 5.5, -6.5];
            f = fullfile(testCase.workDir, 'rt.groops.txt');
            gracefoReading.writeGroopsInstrument(f, t, data, 'TypeCode', 3);

            [t2, d2, info] = gracefoReading.readGroopsInstrument(f);
            testCase.verifyEqual(info.typeCode, 3);
            testCase.verifyEqual(info.dataColumns, 2);
            testCase.verifyEqual(info.numRecords, 3);
            testCase.verifyEqual(d2, data, 'AbsTol', 1e-12);
            % decimal-MJD roundtrip: ~1.3 us resolution around MJD 58849
            dtSec = (t2(:,1) - t(:,1)) * 86400 + (t2(:,2) - t(:,2));
            testCase.verifyLessThan(max(abs(dtSec)), 1e-5);
        end

        function testGroopsWriterFormatAliasIsIdentical(testCase)
            % A-003: 'Format' -> 'NumberFormat'; the old name must write the
            % very same bytes, and giving both is refused.
            t = [58849, 0; 58849, 43200.5];
            data = [1.5, -2.5; 3.5, -4.5];
            fNew = fullfile(testCase.workDir, 'new.txt');
            fOld = fullfile(testCase.workDir, 'old.txt');
            gracefoReading.writeGroopsInstrument(fNew, t, data, 'NumberFormat', "%.6f");
            testCase.verifyWarning(@() gracefoReading.writeGroopsInstrument(fOld, t, data, ...
                'Format', "%.6f"), 'gracefoReading:options:deprecatedName');   % 6.0.0
            testCase.verifyEqual(fileread(fOld), fileread(fNew));
            testCase.verifyTrue(contains(fileread(fNew), " 1.500000 -2.500000"));
            % the default is unchanged
            fDef = fullfile(testCase.workDir, 'def.txt');
            fE16 = fullfile(testCase.workDir, 'e16.txt');
            gracefoReading.writeGroopsInstrument(fDef, t, data);
            gracefoReading.writeGroopsInstrument(fE16, t, data, 'NumberFormat', "%.16e");
            testCase.verifyEqual(fileread(fDef), fileread(fE16));
            testCase.verifyError(@() gracefoReading.writeGroopsInstrument(fNew, t, data, ...
                'NumberFormat', "%.6f", 'Format', "%.6f"), ...
                'gracefoReading:options:duplicateName');
        end

        function testGroopsWriterRefusesGpsnsAndZonedTime(testCase)
            % D-003: int64 nanoseconds failed with sizeMismatch, a zoned
            % datetime with a MATLAB error; both name the cause now.
            f = fullfile(testCase.workDir, 'refused.txt');
            tns = int64([0; 1]) * int64(1e9);
            testCase.verifyError(@() gracefoReading.writeGroopsInstrument(f, tns, [1; 2]), ...
                'gracefoReading:writeGroopsInstrument:badTimeFormat');
            tz = datetime(2020,1,1,0,0,[0; 1], 'TimeZone', 'UTC');
            testCase.verifyError(@() gracefoReading.writeGroopsInstrument(f, tz, [1; 2]), ...
                'gracefoReading:writeGroopsInstrument:badTimeFormat');
            % unzoned datetime and the MJD pair are still written
            gracefoReading.writeGroopsInstrument(f, datetime(2020,1,1,0,0,[0; 1]), [1; 2]);
            [~, d] = gracefoReading.readGroopsInstrument(f);
            testCase.verifyEqual(d, [1; 2]);
        end

        function testGroopsReaderErrors(testCase)
            f = fullfile(testCase.workDir, 'bad.txt');
            fid = fopen(f, 'w'); fprintf(fid, 'not a groops file\n1 2\n3\n'); fclose(fid);
            testCase.verifyError(@() gracefoReading.readGroopsInstrument(f), ...
                'gracefoReading:readGroopsInstrument:badFormat');

            f2 = fullfile(testCase.workDir, 'trunc.txt');
            fid = fopen(f2, 'w');
            fprintf(fid, 'groops instrument version=20200123\n0 2\n3\n');
            fprintf(fid, '58849.0 1.0 2.0\n58849.1 3.0 4.0\n');   % 2 of 3 records
            fclose(fid);
            testCase.verifyError(@() gracefoReading.readGroopsInstrument(f2), ...
                'gracefoReading:readGroopsInstrument:countMismatch');
        end

        function testGroopsExactNanoseconds(testCase)
            % Expectations derived independently in Python from the printed
            % digits (HANDOVER.md section D), not from the MATLAB code here.
            % int64 literals are built by multiplication: 6.3e17 written as a
            % plain literal would be parsed as a double first and lose digits.
            toks = ["58849.5"; "58849.0"; "58849.500011574074074"; ...
                    "58849.000000011574074"];
            want = [int64(631152000) * int64(1e9); ...
                    int64(631108800) * int64(1e9); ...
                    int64(631152001) * int64(1e9); ...
                    int64(631108800) * int64(1e9) + int64(1000000)];
            f = testCase.writeRawGroops('exact.txt', toks, (1:4)');

            tns = gracefoReading.readGroopsInstrument(f, 'TimeFormat', 'gpsns');
            testCase.verifyClass(tns, 'int64');
            testCase.verifyEqual(tns, want);

            % what the replaced sscanf('%f') path would have produced. On
            % IEEE-754 doubles this tag lands exactly 234 ns late; the bracket
            % is wide enough to survive any difference in decimal-to-binary
            % rounding while still proving the defect was hundreds of ns, far
            % above the 1 ns the output is quoted in.
            mjdDec = str2double(toks(3));
            viaDouble = int64(round((mjdDec - floor(mjdDec)) * 86400 * 1e9));
            slipNs = viaDouble - int64(43201) * int64(1e9);
            testCase.verifyGreaterThan(slipNs, int64(200));
            testCase.verifyLessThan(slipNs, int64(300));
        end

        function testGroopsTimeFormatsAgree(testCase)
            % Metamorphic: the three representations describe one epoch set,
            % so no tolerance is needed beyond datetime's own resolution.
            toks = ["58849.25"; "58849.5"; "58850.75"];
            f = testCase.writeRawGroops('fmt.txt', toks, (1:3)');

            tMjd = gracefoReading.readGroopsInstrument(f);
            tNs  = gracefoReading.readGroopsInstrument(f, 'TimeFormat', 'gpsns');
            tDt  = gracefoReading.readGroopsInstrument(f, 'TimeFormat', 'datetime');

            testCase.verifySize(tMjd, [3 2]);
            fromMjd = (int64(tMjd(:,1)) - int64(51544)) * int64(86400) * int64(1e9) ...
                    + int64(round(tMjd(:,2) * 1e9)) - int64(43200) * int64(1e9);
            testCase.verifyEqual(fromMjd, tNs);

            wantDt = datetime(2000,1,1,0,0,0) + days(tMjd(:,1) - 51544) ...
                   + seconds(tMjd(:,2));
            testCase.verifyEqual(tDt, wantDt);
        end

        function testGroopsMidnightCarry(testCase)
            % A tag within 0.5 ns of midnight rounds up to a whole day. Without
            % the carry this reports seconds of day = 86400, which is not a
            % valid seconds-of-day and would break any downstream floor/mod.
            toks = ["58849." + repmat('9', 1, 15); "58849.5"];
            f = testCase.writeRawGroops('carry.txt', toks, (1:2)');

            t = gracefoReading.readGroopsInstrument(f);
            testCase.verifyEqual(t(1,1), 58850);
            testCase.verifyEqual(t(1,2), 0);
            testCase.verifyGreaterThanOrEqual(t(:,2), 0);
            testCase.verifyLessThan(t(:,2), 86400);

            tns = gracefoReading.readGroopsInstrument(f, 'TimeFormat', 'gpsns');
            testCase.verifyEqual(tns(1), int64(631195200) * int64(1e9));
        end

        function testGroopsExcessDigitsTruncated(testCase)
            % Digits past the 18th (below 8.6e-14 s) are dropped; the result
            % must equal the 18-digit reading.
            toks18 = "58849." + repmat('1', 1, 18);
            toks25 = "58849." + repmat('1', 1, 25);
            f18 = testCase.writeRawGroops('d18.txt', toks18, 1);
            f25 = testCase.writeRawGroops('d25.txt', toks25, 1);

            a = gracefoReading.readGroopsInstrument(f18, 'TimeFormat', 'gpsns');
            b = gracefoReading.readGroopsInstrument(f25, 'TimeFormat', 'gpsns');
            testCase.verifyEqual(b, a);
        end

        function testGroopsNanosecondIsCorrectlyRounded(testCase)
            % Oracle, exact decimal arithmetic: .9999999999999949 day =
            % 86399999999999.5594 ns -> rounds UP, to midnight of the next
            % day. Cutting at 15 digits first (up to 2.4.0) gave
            % 86399999999999.48 ns -> ...999 ns, 0.559 ns from the file.
            % .4999999999999994 day = 43199999999999.948 ns -> ...43200e9.
            % .00000000000000578 day = 0.4994 ns -> 0; ...579 = 0.5003 -> 1.
            toks = ["58849.9999999999999949"; "58849.4999999999999994"; ...
                    "58849.00000000000000578"; "58849.00000000000000579"];
            f = testCase.writeRawGroops('round.txt', toks, (1:4)');
            tns = gracefoReading.readGroopsInstrument(f, 'TimeFormat', 'gpsns');
            day0 = (int64(58849) - int64(51544)) * int64(86400e9) - int64(43200e9);
            testCase.verifyEqual(tns, day0 + [int64(86400e9); int64(43200e9); 0; 1]);
            t = gracefoReading.readGroopsInstrument(f);
            testCase.verifyEqual(t(1, :), [58850, 0]);
        end

        function testGroopsRowWithWrongColumnCountIsRefused(testCase)
            % One line too long and one too short: the total count is right,
            % and up to 2.4.0 reshape shifted the data rows without notice.
            f = fullfile(testCase.workDir, 'shifted.txt');
            fid = fopen(f, 'w');
            fprintf(fid, 'groops instrument version=20200123\n0 2\n2\n');
            fprintf(fid, '58849.0 1.0 2.0 9.0\n58849.1 3.0\n');
            fclose(fid);
            testCase.verifyError(@() gracefoReading.readGroopsInstrument(f), ...
                'gracefoReading:readGroopsInstrument:countMismatch');
        end

        function testGroopsBadTimeToken(testCase)
            % Refuse rather than read approximately: an exponential or signed
            % tag cannot go through the digit path, and silently falling back
            % to a double would reintroduce the error this path removes.
            for tok = ["5.8849e4", "-58849.5", "58849.5.5", "fifty"]
                f = testCase.writeRawGroops('bad.txt', tok, 1);
                testCase.verifyError(@() gracefoReading.readGroopsInstrument(f), ...
                    'gracefoReading:readGroopsInstrument:badTimeToken', ...
                    sprintf('tag "%s" should have been refused', tok));
            end
        end

        function testGroopsTimeFormatValidated(testCase)
            toks = "58849.5";
            f = testCase.writeRawGroops('opt.txt', toks, 1);
            testCase.verifyError(@() gracefoReading.readGroopsInstrument(f, ...
                'TimeFormat', 'mjd2000'), 'gracefoReading:options:notAllowed');
        end

    end
end

function localQuietZeroTime(testCase)
% Suppress gracefoReading:readL1b:zeroTime for the calling test only.
% Its fixture carries gps_time 0 (the tag epoch 2000-01-01 12:00:00) on
% purpose; the warning itself is verified in
% testReadL1b/testZeroTimeWarnsCountsAndDrops (issue #29).
testCase.applyFixture(matlab.unittest.fixtures.SuppressedWarningsFixture( ...
    'gracefoReading:readL1b:zeroTime'));
end
