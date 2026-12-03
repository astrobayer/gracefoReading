classdef testZzNumericsReview < matlab.unittest.TestCase
%TESTZZNUMERICSREVIEW  Probes of the numerics review of 2026-12-03.
%
%   DESCRIPTION
%     Probe suite of a numerics review (correctness, robustness,
%     reliability, speed). One test method per finding or accuracy
%     claim, named after it. A probe for a defect FAILS on the code as
%     reviewed and passes once the defect is fixed. Measurement probes
%     print their numbers as lines starting with "PROBE" or
%     "BASELINE" so they can be read from the CI log. The fault
%     injection probe changes a temporary copy of the toolbox, never
%     the checkout.
%
%     Run with:
%       results = runtests('testZzNumericsReview'); table(results)
%
%   COVERAGE
%     - N-001 seconds of day of the "mjd" pair against the exact int64
%       tag (claim of readL1b: 2e-11 s)
%     - N-002 inclusive 'TimeRange' at datetime and decimal-MJD bounds
%     - N-003 findGaps on int64 input (claim: better than 1e-9 s)
%     - R-001 findGaps on long-format (repeated) epochs
%     - R-002 findGaps on empty and one-record input
%     - R-003 a non-numeric or NaN time token
%     - accuracy claims: GROOPS round trip, datetime output, quaternion
%       norm of real SCA1B, exhaustive fraction scaling in MATLAB
%     - reproducibility across thread counts and working folders
%     - speed: readL1b scaling, writeGroopsInstrument loop
%     - fault injection on a temporary copy
%
%   ACCURACY AND LIMITATIONS
%     - Oracles are stated in each method. The int64 GPS-nanosecond tag
%       is the oracle for the double outputs; its own exactness is
%       checked by probeFractionScalingExhaustive.
%     - Timings are of the machine the suite runs on and are printed,
%       not asserted.
%
%   EXAMPLE
%     results = runtests('testZzNumericsReview');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v2.3.1
%   Created:  2026-12-03
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties
        root string
        realDir string
        workDir string
    end

    methods (TestClassSetup)
        function addToPath(tc)
            here = fileparts(mfilename('fullpath'));
            tc.root = string(fileparts(here));
            tc.realDir = string(fullfile(here, 'realdata'));
            if ~any(strcmp(strsplit(path, pathsep), tc.root))
                addpath(tc.root);
                tc.addTeardown(@() rmpath(tc.root));
            end
            fprintf('PROBE env: MATLAB %s, %s, maxNumCompThreads %d, %s\n', ...
                version, computer, maxNumCompThreads, ...
                which('gracefoReading.internal.gpsSecondsToMjd'));
        end
    end

    methods (TestMethodSetup)
        function makeWorkDir(tc)
            tc.workDir = string(tempname);
            mkdir(tc.workDir);
            tc.addTeardown(@() rmdir(tc.workDir, 's'));
            s = rng; tc.addTeardown(@() rng(s));
        end
    end

    methods (Access = private)
        function f = writeGps(tc, gpsTimes, name, fmt)
            % ACT1B-like file with a single gps_time column.
            f = fullfile(tc.workDir, name);
            fid = fopen(f, 'w');
            fprintf(fid, 'header:\n  dimensions:\n    num_records: %d\n', numel(gpsTimes));
            fprintf(fid, '  variables:\n');
            fprintf(fid, '    - gps_time:\n        units: second\n');
            fprintf(fid, '    - GRACEFO_id:\n        units: char\n');
            fprintf(fid, '    - lin_accl_x:\n        units: m/s2\n');
            fprintf(fid, '    - qualflg:\n        comment: column\n');
            fprintf(fid, '# End of YAML header\n');
            for k = 1:numel(gpsTimes)
                fprintf(fid, [fmt ' C %.9e 00000000\n'], gpsTimes(k), 1e-6 * k);
            end
            fclose(fid);
        end
    end

    methods (Static, Access = private)
        function [mjd, sec] = exactPair(tNs)
            % Oracle: int64 GPS ns -> integer MJD and seconds of day. The
            % remainder is exact in int64; double(r)/1e9 is one correctly
            % rounded division, error <= 0.5 ulp(86400) = 7.3e-12 s.
            dayNs = int64(86400) * int64(1e9);
            x = tNs + int64(43200) * int64(1e9);
            d = idivide(x, dayNs, 'floor');
            r = x - d * dayNs;
            mjd = 51544 + double(d);
            sec = double(r) / 1e9;
        end

        function varargout = quiet(fun)
            w = warning('off', 'all');
            c = onCleanup(@() warning(w));
            [varargout{1:nargout}] = fun();
        end
    end

    methods (Test)
        % ---------------------------------------------------------------
        function probeN001_mjdSecondsOfDayOnRealTags(tc)
            % Claim (readL1b ACCURACY): in "mjd" the seconds-of-day double
            % represents the microsecond and nanosecond tags "without loss",
            % resolving about 2e-11 s. Oracle: the exact int64 tag.
            files = ["MAS1B_2020-01-01_C_04.txt", "THR1B_2020-01-01_C_04.txt", ...
                     "LHK1B_2020-01-01_C_04.txt"];
            worst = 0;
            for f = files
                p = fullfile(tc.realDir, f);
                t  = tc.quiet(@() gracefoReading.readL1b(p));
                tn = tc.quiet(@() gracefoReading.readL1b(p, 'TimeFormat', 'gpsns'));
                [m, s] = tc.exactPair(tn);
                tc.verifyEqual(t(:, 1), m, sprintf('%s: integer MJD', f));
                e = abs(t(:, 2) - s);
                fprintf(['PROBE N-001 %s: n=%d, max|sec-exact| = %.3e s (%.1f ns), ' ...
                    'median %.1f ns, records over 2e-11 s: %d\n'], f, numel(e), ...
                    max(e), 1e9 * max(e), 1e9 * median(e), nnz(e > 2e-11));
                worst = max(worst, max(e));
            end
            % synthetic sweep over the mission era, nanosecond fractions
            rng(20261203);
            n = 1e5;
            i = randi([580000000, 850000000], n, 1);
            ns = randi([0, 999999999], n, 1);
            [tm, tns] = gracefoReading.internal.gpsSecondsToMjd(i, ns * 1e-9);
            [m, s] = tc.exactPair(tns);
            e = abs(tm(:, 2) - s);
            fprintf(['PROBE N-001 sweep: n=%d, day mismatches %d, max|sec-exact| = ' ...
                '%.3e s, 99th pct %.3e s\n'], n, nnz(tm(:, 1) ~= m), max(e), ...
                prctile(e, 99));
            % the proposed fix, prototyped: seconds of day from the integer
            % second alone, then the fraction added
            s0 = double(i) + 43200;
            d = floor(s0 / 86400);
            sFix = (s0 - d * 86400) + ns * 1e-9;
            eFix = abs(sFix - s);
            fprintf('PROBE N-001 fix prototype: max|sec-exact| = %.3e s, day mismatches %d\n', ...
                max(eFix), nnz(51544 + d ~= m));
            worst = max(worst, max(e));
            tc.verifyLessThanOrEqual(worst, 2e-11, ...
                'seconds of day are not resolved to the claimed 2e-11 s');
        end

        % ---------------------------------------------------------------
        function probeN002_timeRangeInclusiveBounds(tc)
            % Claim (readL1b INPUT): 'TimeRange' is an INCLUSIVE window.
            % Oracle: a window whose bounds are two records' own epochs must
            % return exactly the records from the first to the second.
            n = 600;
            gps = 631108800 + (0:n-1)' * 1.5;          % 2020-01-01, 1.5 s steps
            f = tc.writeGps(gps, "ACT1B_2020-01-01_C_04_range.txt", '%.1f');
            rng(7);
            nPairs = 120;
            ab = sort(randi(n, nPairs, 2), 2);
            failDt = 0; failMjd = 0; missDt = zeros(0, 2);
            for k = 1:nPairs
                a = ab(k, 1); b = ab(k, 2);
                dt = datetime(2000, 1, 1, 12, 0, 0) + seconds(gps([a b]));
                t1 = tc.quiet(@() gracefoReading.readL1b(f, 'TimeRange', dt'));
                if size(t1, 1) ~= b - a + 1
                    failDt = failDt + 1; missDt(end+1, :) = [a b]; %#ok<AGROW>
                end
                % decimal MJD bounds as a user forms them from the epoch
                mj = 51544 + (gps([a b]) + 43200) / 86400;
                t2 = tc.quiet(@() gracefoReading.readL1b(f, 'TimeRange', mj'));
                if size(t2, 1) ~= b - a + 1
                    failMjd = failMjd + 1;
                end
            end
            fprintf(['PROBE N-002: %d windows; record count wrong for %d with datetime ' ...
                'bounds, %d with decimal-MJD bounds\n'], nPairs, failDt, failMjd);
            if ~isempty(missDt)
                fprintf('PROBE N-002 first failing window (records): %d..%d\n', missDt(1, :));
            end
            tc.verifyEqual(failDt, 0, 'datetime bounds at record epochs are not inclusive');
            tc.verifyEqual(failMjd, 0, 'decimal-MJD bounds at record epochs are not inclusive');
        end

        % ---------------------------------------------------------------
        function probeN003_findGapsInt64Resolution(tc)
            % Claim (findGaps ACCURACY): over a one-day series the
            % resolution is better than 1e-9 s "even for int64 input".
            % Oracle: exact durations of a constructed 10 Hz series.
            base = int64(631108800) * int64(1e9) + int64(872776889);
            k = int64([0:499, 507:999])';                 % one gap of 0.8 s
            tNs = base + k * int64(100000000);
            [gaps, stats] = gracefoReading.findGaps(tNs);
            tc.assertEqual(height(gaps), 1);
            eDur = abs(gaps.durationSec - 0.8);
            [m, s] = tc.exactPair(tNs(gaps.indexBefore));
            eSec = abs(gaps.secBefore - s);
            fprintf(['PROBE N-003: durationSec error %.3e s, secBefore error %.3e s, ' ...
                'nominalRate error %.3e s, mjd ok %d\n'], eDur, eSec, ...
                abs(stats.nominalRate - 0.1), gaps.mjdBefore == m);
            tc.verifyLessThanOrEqual(max([eDur, eSec, abs(stats.nominalRate - 0.1)]), 1e-9);
        end

        % ---------------------------------------------------------------
        function probeR001_findGapsOnLongFormat(tc)
            % LHK1B (and any long-format product) repeats each epoch once
            % per sensor. Oracle: a nominal rate is positive and a count
            % of missing records is finite.
            p = fullfile(tc.realDir, "LHK1B_2020-01-01_C_04.txt");
            t = tc.quiet(@() gracefoReading.readL1b(p));
            try
                [gaps, stats] = gracefoReading.findGaps(t);
                fprintf(['PROBE R-001 LHK1B: n=%d, nominalRate %g s, numGaps %d, ' ...
                    'totalMissing %g, share of steps that are 0: %.2f\n'], stats.n, ...
                    stats.nominalRate, stats.numGaps, stats.totalMissing, ...
                    mean(diff(t(:, 1) * 86400 + t(:, 2)) == 0));
                tc.verifyGreaterThan(stats.nominalRate, 0, 'estimated rate is not positive');
                tc.verifyTrue(all(isfinite(gaps.missingRecords)), 'missingRecords not finite');
            catch err
                fprintf('PROBE R-001 LHK1B: error %s: %s\n', err.identifier, err.message);
                tc.verifyTrue(startsWith(err.identifier, 'gracefoReading:'), ...
                    'not an identified toolbox error');
            end
        end

        % ---------------------------------------------------------------
        function probeR002_findGapsEmptyAndSingle(tc)
            % Oracle: no record or one record has no gap; either a clean
            % empty result or an identified toolbox error.
            inputs = {zeros(0, 2), [58849 0], int64.empty(0, 1), int64(631108800e9)};
            names = ["empty pair", "one pair", "empty int64", "one int64"];
            for k = 1:numel(inputs)
                try
                    [gaps, stats] = gracefoReading.findGaps(inputs{k});
                    fprintf('PROBE R-002 %s: numGaps %d, n %d\n', names(k), height(gaps), stats.n);
                    tc.verifyEqual(height(gaps), 0, names(k));
                catch err
                    fprintf('PROBE R-002 %s: error %s: %s\n', names(k), err.identifier, err.message);
                    tc.verifyTrue(startsWith(err.identifier, 'gracefoReading:'), ...
                        sprintf('%s: %s', names(k), err.identifier));
                end
            end
        end

        % ---------------------------------------------------------------
        function probeR003_badTimeToken(tc)
            % A time token that is not a number. Oracle: an identified
            % error, or finite epochs with nothing reported as tag 0.
            gps = 631108800 + (0:9)';
            cases = ["63110880x", "NaN"];
            for c = cases
                f = tc.writeGps(gps, "ACT1B_2020-01-01_C_04_bad.txt", '%.0f');
                txt = string(fileread(f));
                txt = replace(txt, "631108804 C", c + " C");
                fid = fopen(f, 'w'); fwrite(fid, char(txt)); fclose(fid);
                try
                    [t, ~, aux] = tc.quiet(@() gracefoReading.readL1b(f));
                    tn = tc.quiet(@() gracefoReading.readL1b(f, 'TimeFormat', 'gpsns'));
                    fprintf(['PROBE R-003 token "%s": no error; NaN epochs %d of %d, ' ...
                        'numRecordsZeroTime %d, gpsns of record 5 = %d, of record 1 = %d\n'], ...
                        c, nnz(isnan(t(:, 1))), size(t, 1), aux.numRecordsZeroTime, tn(5), tn(1));
                    tc.verifyEqual(nnz(isnan(t(:, 1))), 0, c + ": NaN epochs returned");
                    tc.verifyEqual(aux.numRecordsZeroTime, 0, c + ": reported as time tag 0");
                catch err
                    fprintf('PROBE R-003 token "%s": error %s\n', c, err.identifier);
                    tc.verifyTrue(startsWith(err.identifier, 'gracefoReading:'));
                end
            end
        end

        % ---------------------------------------------------------------
        function probeClaimGroopsRoundTrip(tc)
            % Claims (writeGroopsInstrument): data at full double precision
            % with the default format; time resolved "about 1.3 us" at MJD
            % 58849. Oracle: the input itself; time error measured against
            % the exact tag through readGroopsInstrument 'gpsns'.
            rng(11);
            n = 2000;
            tNs = int64(631108800) * int64(1e9) + int64(872776889) + ...
                  int64(0:n-1)' * int64(100000000);
            [m, s] = tc.exactPair(tNs);
            data = [randn(n, 3) * 1e-7, randn(n, 3) * 1e3];
            f = fullfile(tc.workDir, "groops.txt");
            gracefoReading.writeGroopsInstrument(f, [m s], data);
            [~, d2] = gracefoReading.readGroopsInstrument(f);
            tn2 = gracefoReading.readGroopsInstrument(f, 'TimeFormat', 'gpsns');
            eT = double(abs(tn2 - tNs)) * 1e-9;
            fprintf(['PROBE claim GROOPS: data bit-identical %d, max time error %.3e s, ' ...
                'eps(58849) day = %.3e s\n'], isequal(d2, data), max(eT), eps(58849) * 86400);
            tc.verifyEqual(d2, data);
            tc.verifyLessThanOrEqual(max(eT), 1.3e-6);
        end

        % ---------------------------------------------------------------
        function probeClaimDatetimeResolution(tc)
            % Claim (formatEpoch): "datetime" resolves roughly 0.2 us around
            % MJD 58849. Oracle: exact tag; seconds measured from the start
            % of the day, where a double resolves 1.5e-11 s.
            p = fullfile(tc.realDir, "LHK1B_2020-01-01_C_04.txt");
            tdt = tc.quiet(@() gracefoReading.readL1b(p, 'TimeFormat', 'datetime'));
            tn = tc.quiet(@() gracefoReading.readL1b(p, 'TimeFormat', 'gpsns'));
            [~, s] = tc.exactPair(tn);
            e = abs(seconds(tdt - datetime(2020, 1, 1)) - s);
            % datetime alone, from the exact pair
            sx = 43200.123456789;
            dx = gracefoReading.internal.formatEpoch([58849 sx], int64(0), "datetime", 51544);
            ex = abs(seconds(dx - datetime(2020, 1, 1)) - sx);
            fprintf(['PROBE claim datetime: readL1b LHK1B max error %.3e s; formatEpoch ' ...
                'from an exact pair %.3e s\n'], max(e), ex);
            tc.verifyLessThanOrEqual(max(e), 2e-7);
        end

        % ---------------------------------------------------------------
        function probeClaimQuaternionNormRealSca(tc)
            % Claim (checkQuaternionNorm): real SCA1B shows |norm-1| of
            % order 1e-9 to 1e-8. Measured on the committed 2020 excerpt.
            p = fullfile(tc.realDir, "SCA1B_2020-01-01_C_04.txt");
            [~, obs, aux] = tc.quiet(@() gracefoReading.readL1b(p));
            [ok, st] = gracefoReading.checkQuaternionNorm(obs, aux);
            fprintf('PROBE claim quaternion: n=%d, max|norm-1| %.3e, rms %.3e\n', ...
                st.n, st.maxDeviation, st.rmsDeviation);
            tc.verifyTrue(all(ok));
        end

        % ---------------------------------------------------------------
        function probeClaimFractionScalingExhaustive(tc)
            % Claim (resolveTime): round(fracScale*frac*1e9) recovers the
            % integer exactly over the whole valid range of every unit,
            % "checked offline". Checked here in MATLAB, as the reader forms
            % it: fracScale * value, then round(x * 1e9).
            units = [1e-3, 999; 1e-6, 999999; 1e-9, 999999999];
            mult  = [1e6, 1e3, 1];
            for u = 1:3
                bad = 0; chunk = 1e7;
                for k0 = 0:chunk:units(u, 2)
                    k = (k0:min(k0 + chunk - 1, units(u, 2)))';
                    r = round((units(u, 1) * k) * 1e9);
                    bad = bad + nnz(r ~= k * mult(u));
                end
                fprintf('PROBE claim fraction scale %g: %d values, %d mismatches\n', ...
                    units(u, 1), units(u, 2) + 1, bad);
                tc.verifyEqual(bad, 0);
            end
        end

        % ---------------------------------------------------------------
        function probeL_reproducibility(tc)
            % Same call, other thread count and other working folder:
            % bit-identical outputs expected (pure parsing).
            files = ["LHK1B_2020-01-01_C_04.txt", "SCA1B_2020-01-01_C_04.txt", ...
                     "KBR1B_2008-01-01_X_02.dat", "GRACEFO-1_kinematicOrbit_2020-01-01.txt"];
            nT = maxNumCompThreads;
            c1 = onCleanup(@() maxNumCompThreads(nT));
            here = pwd; c2 = onCleanup(@() cd(here));
            for f = files
                p = fullfile(tc.realDir, f);
                if startsWith(f, "GRACEFO-1")
                    rd = @() gracefoReading.readItsgProduct(p);
                else
                    rd = @() gracefoReading.readL1b(p);
                end
                [a1, b1] = tc.quiet(rd);
                maxNumCompThreads(1);
                [a2, b2] = tc.quiet(rd);
                maxNumCompThreads(nT);
                cd(tc.workDir);
                [a3, b3] = tc.quiet(rd);
                cd(here);
                same = isequaln(a1, a2) && isequaln(b1, b2) && isequaln(a1, a3) && isequaln(b1, b3);
                fprintf('PROBE L repro %s: bit-identical across 1/%d threads and cwd: %d\n', ...
                    f, nT, same);
                tc.verifyTrue(same, f);
            end
        end

        % ---------------------------------------------------------------
        function probeP_speed(tc)
            % readL1b scaling on a synthetic gps_time file; profile of the
            % middle size; writeGroopsInstrument loop against a prototype
            % of one vectorised fprintf, with a byte comparison.
            sizes = [10000, 20000, 40000];
            med = zeros(size(sizes));
            for j = 1:numel(sizes)
                gps = 631108800 + (0:sizes(j)-1)';
                f = tc.writeGps(gps, sprintf('ACT1B_2020-01-01_C_04_n%d.txt', sizes(j)), '%.0f');
                tc.quiet(@() gracefoReading.readL1b(f));                 % warm-up
                r = zeros(1, 5);
                for k = 1:5
                    t0 = tic; tc.quiet(@() gracefoReading.readL1b(f)); r(k) = toc(t0);
                end
                med(j) = median(r);
                fprintf(['BASELINE {"call":"readL1b","records":%d,"cols":4,"median_s":%.4f,' ...
                    '"min_s":%.4f,"max_s":%.4f,"threads":%d,"release":"%s"}\n'], ...
                    sizes(j), med(j), min(r), max(r), maxNumCompThreads, version('-release'));
            end
            pfit = polyfit(log(sizes), log(med), 1);
            fprintf('PROBE P readL1b empirical order: %.2f\n', pfit(1));
            try
                gps = 631108800 + (0:19999)';
                f = tc.writeGps(gps, 'ACT1B_2020-01-01_C_04_prof.txt', '%.0f');
                profile clear; profile on;
                tc.quiet(@() gracefoReading.readL1b(f));
                profile off;
                info = profile('info');
                ft = info.FunctionTable;
                tot = max([ft.TotalTime]);
                [~, o] = sort([ft.TotalTime] - arrayfun(@(x) sum([x.Children.TotalTime]), ft), 'descend');
                for q = o(1:min(8, numel(o)))
                    self = ft(q).TotalTime - sum([ft(q).Children.TotalTime]);
                    fprintf('PROBE P profile self %.3f s (%.0f %%) %s\n', self, ...
                        100 * self / tot, ft(q).FunctionName);
                end
            catch err
                fprintf('PROBE P profile not available: %s\n', err.message);
            end
            % writeGroopsInstrument, one day at 1 Hz, 6 columns
            n = 86400;
            tm = [58849 * ones(n, 1), (0:n-1)'];
            data = randn(n, 6);
            f1 = fullfile(tc.workDir, 'g1.txt'); f2 = fullfile(tc.workDir, 'g2.txt');
            gracefoReading.writeGroopsInstrument(f1, tm, data);
            r1 = zeros(1, 3); r2 = zeros(1, 3);
            for k = 1:3
                t0 = tic; gracefoReading.writeGroopsInstrument(f1, tm, data); r1(k) = toc(t0);
                t0 = tic;
                mjdDec = tm(:, 1) + tm(:, 2) / 86400;
                fid = fopen(f2, 'w');
                fprintf(fid, 'groops instrument version=%d\n', 20200123);
                fprintf(fid, '%d %d\n', 0, size(data, 2));
                fprintf(fid, '%d\n', n);
                fprintf(fid, ['%.15f', repmat(' %.16e', 1, size(data, 2)), '\n'], [mjdDec, data]');
                fclose(fid);
                r2(k) = toc(t0);
            end
            same = isequal(fileread(f1), fileread(f2));
            fprintf(['BASELINE {"call":"writeGroopsInstrument","records":%d,"cols":6,' ...
                '"median_s":%.4f,"min_s":%.4f,"max_s":%.4f}\n'], n, median(r1), min(r1), max(r1));
            fprintf(['PROBE P writeGroopsInstrument loop %.3f s, vectorised prototype %.3f s, ' ...
                'factor %.1f, files byte-identical %d\n'], median(r1), median(r2), ...
                median(r1) / median(r2), same);
            tc.verifyTrue(same);
        end

        % ---------------------------------------------------------------
        function probeL_faultInjection(tc)
            % One change at a time in a temporary copy of +gracefoReading
            % and tests/; the numerics-relevant suites run against the copy
            % (renamed classes, so no cached definition is reused). M00 is
            % the unchanged copy: it must pass, or the harness is broken.
            import matlab.unittest.TestSuite
            import matlab.unittest.TestRunner
            suites = ["testReadL1b", "testClassicProducts", "testRealData", ...
                "testUtilities", "testBatchTools", "testEventLists", "testItsgProducts", ...
                "testItsgBatch", "testDataPool", "testExcerpts"];
            P = '+gracefoReading/';
            I = '+gracefoReading/+internal/';
            M = {
              'M00', '', '', ''
              'M01', [I 'gpsSecondsToMjd.m'], 'totalSec = gpsSeconds + 43200;', 'totalSec = gpsSeconds - 43200;'
              'M02', [I 'gpsSecondsToMjd.m'], 'mjdEpoch = 51544;', 'mjdEpoch = 51544.051544;'
              'M03', [I 'gpsSecondsToMjd.m'], '* 1000000000 + int64(round(fracSeconds * 1e9));', '* 1000000000;'
              'M04', [I 'gpsSecondsToMjd.m'], 'daysFull = floor(totalSec / 86400);', 'daysFull = floor(totalSec / 86400) + 1;'
              'M05', [I 'resolveTime.m'], 'case {''microsecond'',''microseconds''}, s = 1e-6;', 'case {''microsecond'',''microseconds''}, s = 1e-3;'
              'M06', [I 'parseDataSection.m'], 'fracPart = fracScale * data(:, timeColIdx(2));', 'fracPart = data(:, timeColIdx(2));'
              'M07', [I 'parseDataSection.m'], 'gpsSecondsToMjd(intPart, fracPart);', 'gpsSecondsToMjd(fracPart, intPart);'
              'M08', [I 'parseClassicBinary.m'], 'values{iIntg}, values{iFrac} * 1e-6);', 'values{iIntg}, values{iFrac} * 1e-3);'
              'M09', [I 'parseClassicBinary.m'], 'flat = flipud(flat);', 'flat = flat;'
              'M10', [P 'findGaps.m'], 'missing = max(round(durationSec / rate) - 1, 1);', 'missing = max(round(durationSec / rate), 1);'
              'M11', [P 'findGaps.m'], 'gaps = table(idxB(:), idxB(:) + 1, ...', 'gaps = table(idxB(:), idxB(:), ...'
              'M12', [P 'findGaps.m'], 'tot = double(si) + 43200 + double(ns) * 1e-9;', 'tot = double(si) + 43200 + double(ns) * 1e-6;'
              'M13', [P 'checkQuaternionNorm.m'], 'dev = sqrt(sum(q.^2, 2)) - 1;', 'dev = sqrt(sum(q(:, 2:4).^2, 2)) - 1;'
              'M14', [P 'checkQuaternionNorm.m'], 'dev = sqrt(sum(q.^2, 2)) - 1;', 'dev = sqrt(sum(q.^2, 2)) - 1.000001;'
              'M15', [P 'decodeQualFlags.m'], 'bits = raw(:, end:-1:1) == ''1'';', 'bits = raw == ''1'';'
              'M16', [P 'writeGroopsInstrument.m'], 'mjdDec = time(:,1) + time(:,2) / 86400;', 'mjdDec = time(:,1) + time(:,2) / 86400.0864;'
              'M17', [I 'formatEpoch.m'], 'time = datetime(2000, 1, 1, 0, 0, 0) ...', 'time = datetime(2000, 1, 1, 12, 0, 0) ...'
              };
            oldPath = path;
            cP = onCleanup(@() path(oldPath));
            here = pwd; cD = onCleanup(@() cd(here));
            detected = 0; applied = 0; baseFail = strings(0);
            for m = 1:size(M, 1)
                id = M{m, 1};
                tmp = string(tempname);
                mkdir(tmp);
                cT = onCleanup(@() rmdir(tmp, 's'));
                copyfile(fullfile(tc.root, '+gracefoReading'), fullfile(tmp, '+gracefoReading'));
                copyfile(fullfile(tc.root, 'tests'), fullfile(tmp, 'tests'));
                delete(fullfile(tmp, 'tests', 'testZzNumericsReview.m'));
                if ~isempty(M{m, 2})
                    tf = fullfile(tmp, M{m, 2});
                    txt = fileread(tf);
                    nOcc = numel(strfind(txt, M{m, 3}));
                    if nOcc ~= 1
                        fprintf('FAULT %s not applied: pattern occurs %d times in %s\n', id, nOcc, M{m, 2});
                        clear cT
                        continue
                    end
                    fid = fopen(tf, 'w'); fwrite(fid, strrep(txt, M{m, 3}, M{m, 4})); fclose(fid);
                end
                % path: the copy first, the checkout off
                path(oldPath);
                parts = strsplit(path, pathsep);
                drop = parts(strcmp(parts, tc.root));
                for q = 1:numel(drop), rmpath(drop{q}); end
                addpath(char(tmp));
                rehash path;
                w = which('gracefoReading.internal.gpsSecondsToMjd');
                if ~startsWith(w, tmp)
                    fprintf('FAULT %s not applied: path resolves to %s\n', id, w);
                    path(oldPath);
                    clear cT
                    continue
                end
                files = strings(0);
                for s = suites
                    src = fullfile(tmp, 'tests', s + ".m");
                    newName = sprintf('fi%s_%s', id, s);
                    txt = fileread(src);
                    txt = regexprep(txt, ['\<' char(s) '\>'], newName);
                    dst = fullfile(tmp, 'tests', newName + ".m");
                    fid = fopen(dst, 'w'); fwrite(fid, txt); fclose(fid);
                    files(end+1) = dst; %#ok<AGROW>
                end
                t0 = tic;
                suite = matlab.unittest.Test.empty(1, 0);
                for q = 1:numel(files)
                    suite = [suite, TestSuite.fromFile(files(q))]; %#ok<AGROW>
                end
                suite = suite.selectIf(~matlab.unittest.selectors.HasTag('realdata') & ...
                    ~matlab.unittest.selectors.HasTag('speed'));
                runner = TestRunner.withNoPlugins;
                runner.addPlugin(matlab.unittest.plugins.DiagnosticsRecordingPlugin);
                res = tc.quiet(@() runner.run(suite));
                failedNames = regexprep(string({res([res.Failed]).Name}), '^fiM\d\d_', '');
                if id == "M00"
                    % tests that fail on the unchanged copy depend on the
                    % copy itself (paths, file names); they are excluded
                    % from every mutant's verdict and listed here
                    baseFail = failedNames;
                    fprintf('FAULT M00 (unchanged copy): %d tests, %d fail on the copy, %.1f s\n', ...
                        numel(res), numel(baseFail), toc(t0));
                    for q = 1:numel(baseFail)
                        fprintf('FAULT M00 excluded: %s\n', baseFail(q));
                    end
                    iF = find([res.Failed], 1);
                    if ~isempty(iF)
                        dg = [];
                        if isfield(res(iF).Details, 'DiagnosticRecord')
                            dg = res(iF).Details.DiagnosticRecord;
                        end
                        if ~isempty(dg)
                            fprintf('FAULT M00 first diagnostic: %s\n', ...
                                extractBefore(string(dg(1).Report) + " ", min(600, strlength(string(dg(1).Report)) + 1)));
                        end
                    end
                    tc.assertLessThan(numel(baseFail), numel(res) / 2, 'harness: most of the copy fails');
                else
                    failedNames = setdiff(failedNames, baseFail);
                    nFail = numel(failedNames);
                    applied = applied + 1;
                    detected = detected + (nFail > 0);
                    shown = failedNames(1:min(3, nFail));
                    fprintf('FAULT %s %s: %s -> %s | detected %d (%d of %d failed: %s) %.1f s\n', ...
                        id, M{m, 2}, M{m, 3}, M{m, 4}, nFail > 0, nFail, numel(res), ...
                        strjoin(shown, ', '), toc(t0));
                end
                path(oldPath);
                rehash path;
                clear cT
            end
            fprintf('FAULT summary: %d applied, %d detected\n', applied, detected);
        end
    end
end
