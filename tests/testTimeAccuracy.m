classdef testTimeAccuracy < matlab.unittest.TestCase
%TESTTIMEACCURACY  Time tags at LRI precision, against the exact int64 tag.
%
%   DESCRIPTION
%     The time outputs must meet the LRI requirement: a tag error times
%     a range rate of 1 m/s far below a nanometre, i.e. every tag well
%     below 1 ns from the file's value. The oracle throughout is the
%     exact int64 GPS-nanosecond tag ("gpsns"), split into day and
%     time of day in integer arithmetic; its own exactness is pinned by
%     testFractionScalingIsExactOverTheWholeRange. Tags are of the
%     mission era (~6.3e8 s), where the 2.3.1 arithmetic lost up to
%     60 ns and the tests then in place, at tags near 0, saw nothing
%     (numerics review of 2026-12-03, N-001 to N-003, L-001).
%
%     Run with:
%       results = runtests('testTimeAccuracy'); table(results)
%
%   COVERAGE
%     - "mjd" seconds of day on real MAS1B, THR1B (microsecond) and
%       LHK1B (nanosecond) tags, and on 1e5 random mission-era tags
%       through internal.gpsSecondsToMjd, with fractions carried
%       across a day boundary (N-001)
%     - "datetime" on real nanosecond tags
%     - inclusive 'TimeRange' with datetime and decimal-MJD bounds
%       equal to record epochs (N-002)
%     - findGaps steps and epochs for int64 and datetime input with
%       nanosecond fractions (N-003)
%     - exactness of the fraction scaling, every value of every unit
%     - GROOPS export: time within half the spacing of decimal MJD
%
%   ACCURACY AND LIMITATIONS
%     - The oracle's seconds of day are one correctly rounded division
%       of an exact integer, within 7.3e-12 s; tolerances of 1.5e-11 s
%       allow that plus the output's own 7.3e-12 s.
%     - The 'TimeRange' windows are drawn with a fixed seed; they show
%       the windows drawn, not every window.
%
%   EXAMPLE
%     results = runtests('testTimeAccuracy');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v6.2.1
%   Created:  2026-12-03
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties (Constant)
        TOL_SEC = 1.5e-11   % output 7.3e-12 s + oracle 7.3e-12 s
    end

    properties
        realDir string
        workDir string
    end

    methods (Test, TestTags = {'fast'})
        function testTokensAreStr2doublesNumbers(tc)
            % Oracle: str2double itself, compared as bits. Random numbers in
            % the formats of the products, then text neither may read alike.
            stream = RandStream('mt19937ar', 'Seed', 1);
            x = randn(stream, 2e4, 1) .* 10 .^ randi(stream, [-320 300], 2e4, 1);
            tokens = [compose('%.17g', x); compose('%.16e', x); compose('%.9f', ...
                6.3e8 * rand(stream, 2e4, 1)); compose('%d', randi(stream, 1e9, 2e4, 1))];
            odd = {'1e5e'; '--1'; '1-2'; '.'; '1.'; '.5'; '+4'; 'e5'; ''; '1e400'; '-0'; '1e-400'};
            text = {'nan'; 'NaN'; 'inf'; '-Inf'; '0x1F'; '1i'; '1,000'; 'abc'; '1d3'};
            for set = {tokens, odd, text, [tokens(1:3); text], cell(0, 1)}
                is = gracefoReading.internal.tokensToDouble(set{1});
                want = str2double(set{1});
                tc.verifyEqual(typecast(is(:), 'uint64'), typecast(want(:), 'uint64'));
                tc.verifySize(is, size(want));
            end
        end
    end

    methods (TestClassSetup)
        function addToPath(testCase)
            here = fileparts(mfilename('fullpath'));
            codeDir = fileparts(here);
            testCase.realDir = string(fullfile(here, 'data', 'realdata'));
            if ~any(strcmp(strsplit(path, pathsep), codeDir))
                addpath(codeDir);
                testCase.addTeardown(@() rmpath(codeDir));
            end
        end
    end

    methods (TestMethodSetup)
        function makeWorkDir(testCase)
            testCase.workDir = string(tempname);
            mkdir(testCase.workDir);
            testCase.addTeardown(@() rmdir(testCase.workDir, 's'));
            s = rng;
            testCase.addTeardown(@() rng(s));
        end
    end

    methods (Static, Access = private)
        function [mjd, sec] = exactPair(tNs)
            % int64 GPS ns -> integer MJD and seconds of day; the remainder
            % is exact, the division one rounding (<= 7.3e-12 s).
            dayNs = int64(86400) * int64(1e9);
            x = tNs + int64(43200) * int64(1e9);
            d = idivide(x, dayNs, 'floor');
            mjd = 51544 + double(d);
            sec = double(x - d * dayNs) / 1e9;
        end

        function varargout = quiet(fun)
            w = warning('off', 'all');
            c = onCleanup(@() warning(w));
            [varargout{1:nargout}] = fun();
        end
    end

    methods (Access = private)
        function f = writeGps(testCase, gpsTimes, name)
            % ACT1B-like file with one gps_time column (seconds).
            f = fullfile(testCase.workDir, name);
            fid = fopen(f, 'w');
            fprintf(fid, 'header:\n  dimensions:\n    num_records: %d\n', numel(gpsTimes));
            fprintf(fid, '  variables:\n');
            fprintf(fid, '    - gps_time:\n        units: second\n');
            fprintf(fid, '    - GRACEFO_id:\n        units: char\n');
            fprintf(fid, '    - lin_accl_x:\n        units: m/s2\n');
            fprintf(fid, '    - qualflg:\n        comment: column\n');
            fprintf(fid, '# End of YAML header\n');
            for k = 1:numel(gpsTimes)
                fprintf(fid, '%.1f C %.9e 00000000\n', gpsTimes(k), 1e-6 * k);
            end
            fclose(fid);
        end
    end

    methods (Test)
        function testMjdSecondsOfDayOnRealTags(testCase)
            % 2.3.1: every record of these files 25-60 ns off
            files = ["MAS1B_2020-01-01_C_04.txt", "THR1B_2020-01-01_C_04.txt", ...
                     "LHK1B_2020-01-01_C_04.txt"];
            for f = files
                p = fullfile(testCase.realDir, f);
                t  = testCase.quiet(@() gracefoReading.readL1b(p));
                tn = testCase.quiet(@() gracefoReading.readL1b(p, 'TimeFormat', 'gpsns'));
                [m, s] = testCase.exactPair(tn);
                testCase.verifyEqual(t(:, 1), m, f + ": integer MJD");
                testCase.verifyLessThanOrEqual(max(abs(t(:, 2) - s)), testCase.TOL_SEC, ...
                    f + ": seconds of day");
            end
        end

        function testMjdSecondsOfDayOnMissionEraSweep(testCase)
            rng(20261203);
            n = 1e5;
            wholeSec = randi([580000000, 850000000], n, 1);
            ns = randi([0, 999999999], n, 1);
            [tm, tns] = gracefoReading.internal.gpsSecondsToMjd(wholeSec, ns * 1e-9);
            [m, s] = testCase.exactPair(tns);
            testCase.verifyEqual(tm(:, 1), m);
            testCase.verifyLessThanOrEqual(max(abs(tm(:, 2) - s)), testCase.TOL_SEC);
            testCase.verifyTrue(all(tm(:, 2) >= 0 & tm(:, 2) < 86400));
            % a fraction outside [0, 1) carries into the right day: 1.5 s
            % after the last whole second of a day, 0.25 s before midnight
            lastSec = 631108800 + 86399;          % 2020-01-01 23:59:59 GPS
            tc = gracefoReading.internal.gpsSecondsToMjd([lastSec; lastSec + 1], [1.5; -0.25]);
            testCase.verifyEqual(tc(1, :), [58850, 0.5], 'AbsTol', testCase.TOL_SEC);
            testCase.verifyEqual(tc(2, :), [58849, 86399.75], 'AbsTol', testCase.TOL_SEC);
        end

        function testDatetimeOnRealNanosecondTags(testCase)
            p = fullfile(testCase.realDir, "LHK1B_2020-01-01_C_04.txt");
            tdt = testCase.quiet(@() gracefoReading.readL1b(p, 'TimeFormat', 'datetime'));
            tn = testCase.quiet(@() gracefoReading.readL1b(p, 'TimeFormat', 'gpsns'));
            [~, s] = testCase.exactPair(tn);
            e = abs(seconds(tdt - datetime(2020, 1, 1)) - s);
            testCase.verifyLessThanOrEqual(max(e), 2e-11);
        end

        function testTimeRangeInclusiveAtRecordEpochs(testCase)
            % 2.3.1: 3 of 120 windows lost a boundary record
            n = 400;
            gps = 631108800 + (0:n-1)' * 1.5;
            f = testCase.writeGps(gps, "ACT1B_2020-01-01_C_04_range.txt");
            rng(7);
            ab = sort(randi(n, 60, 2), 2);
            for k = 1:size(ab, 1)
                a = ab(k, 1); b = ab(k, 2);
                dt = datetime(2000, 1, 1, 12, 0, 0) + seconds(gps([a b]));
                t1 = testCase.quiet(@() gracefoReading.readL1b(f, 'TimeRange', dt', ...
                    'TimeFormat', 'gpsns'));
                testCase.verifyEqual(numel(t1), b - a + 1, ...
                    sprintf('datetime window %d..%d', a, b));
                mj = 51544 + (gps([a b]) + 43200) / 86400;
                t2 = testCase.quiet(@() gracefoReading.readL1b(f, 'TimeRange', mj'));
                testCase.verifyEqual(size(t2, 1), b - a + 1, ...
                    sprintf('decimal-MJD window %d..%d', a, b));
            end
            % a bound half a step away excludes the neighbour
            dt = datetime(2000, 1, 1, 12, 0, 0) + seconds([gps(10) + 0.75, gps(20) - 0.75]);
            t3 = testCase.quiet(@() gracefoReading.readL1b(f, 'TimeRange', dt));
            testCase.verifySize(t3, [9, 2]);
        end

        function testFindGapsStepsAreExact(testCase)
            % 10 Hz with a nanosecond offset, one gap of 0.8 s
            base = int64(631108800) * int64(1e9) + int64(872776889);
            k = int64([0:499, 507:999])';
            tNs = base + k * int64(100000000);
            [m, s] = testCase.exactPair(tNs);
            whole = int64(631108800) * int64(1e9);
            tDt = datetime(2000, 1, 1, 12, 0, 0) + seconds(631108800) ...
                + seconds(double(tNs - whole) * 1e-9);
            for tIn = {tNs, [m, s], tDt}
                [gaps, stats] = gracefoReading.findGaps(tIn{1});
                testCase.assertEqual(height(gaps), 1, class(tIn{1}));
                testCase.verifyEqual(gaps.durationSec, 0.8, 'AbsTol', 1e-9, class(tIn{1}));
                testCase.verifyEqual(stats.nominalInterval, 0.1, 'AbsTol', 1e-9, class(tIn{1}));
                testCase.verifyEqual(gaps.mjdBefore, m(500), class(tIn{1}));
            end
            gaps = gracefoReading.findGaps(tNs);
            testCase.verifyEqual(gaps.secBefore, s(500), 'AbsTol', testCase.TOL_SEC);
        end

        function testFractionScalingIsExactOverTheWholeRange(testCase)
            % as the reader forms it: fracScale * value, then round(x * 1e9)
            units = [1e-3, 999; 1e-6, 999999; 1e-9, 999999999];
            mult = [1e6, 1e3, 1];
            for u = 1:3
                bad = 0;
                chunk = 1e7;
                for k0 = 0:chunk:units(u, 2)
                    k = (k0:min(k0 + chunk - 1, units(u, 2)))';
                    bad = bad + nnz(round((units(u, 1) * k) * 1e9) ~= k * mult(u));
                end
                testCase.verifyEqual(bad, 0, sprintf('unit %g', units(u, 1)));
            end
        end

        function testGroopsTimeWithinHalfTheMjdSpacing(testCase)
            n = 2000;
            tNs = int64(631108800) * int64(1e9) + int64(872776889) + ...
                  int64(0:n-1)' * int64(100000000);
            [m, s] = testCase.exactPair(tNs);
            rng(11);
            data = [randn(n, 3) * 1e-7, randn(n, 3) * 1e3];
            f = fullfile(testCase.workDir, "groops.txt");
            gracefoReading.writeGroopsInstrument(f, [m s], data);
            [~, d2] = gracefoReading.readGroopsInstrument(f);
            tn2 = gracefoReading.readGroopsInstrument(f, 'TimeFormat', 'gpsns');
            testCase.verifyEqual(d2, data);
            half = eps(58849) * 86400 / 2 + 1e-9;    % 0.31 us + printing
            testCase.verifyLessThanOrEqual(max(double(abs(tn2 - tNs))) * 1e-9, half);
        end
    end
end
