classdef testUtilities < matlab.unittest.TestCase
%TESTUTILITIES  Unit tests for the utility and export functions.
%
%   DESCRIPTION
%     Covers gracefoReading.decodeQualFlags,
%     gracefoReading.checkQuaternionNorm,
%     gracefoReading.writeGroopsInstrument and
%     gracefoReading.version. Fixtures are synthetic aux structs and
%     small files in a temporary folder removed on teardown.
%
%     Run with:
%       results = runtests('testUtilities'); table(results)
%
%   COVERAGE
%     - readL1bMulti: concatenation, single-file equivalence, option
%       forwarding, and the empty-result contract of issue #6 - a
%       'TimeRange' that excludes every record of every file returns
%       the same clean empties readL1b returns (all three TimeFormats)
%       under the noRecordsInRange warning instead of raising
%       MATLAB:badsubscript from the monotonicity check; partial
%       exclusion and a single surviving record still concatenate and
%       stay warning-free; a row, a column and a cellstr of the same
%       file names give the identical result (G-01); files of another
%       satellite or product (by file name) are refused (2.5.0)
%     - decodeQualFlags: bit order (bit 0 rightmost), meanings taken
%       from header attributes, undocumented bits, counts and
%       fractions, flagNotFound and notBitString errors
%     - checkQuaternionNorm: clean and violating quaternions, custom
%       tolerance, statistics fields, columnsNotFound error
%     - checkQuaternionNorm with no records: maxDeviation and
%       rmsDeviation are scalar NaN, not empty (2.6.0)
%     - checkQuaternionNorm: stats.numRecords (2.6.0) exists and equals
%       the deprecated stats.n
%     - checkQuaternionNorm: a record with a NaN component is a
%       violation but is left out of maxDeviation and rmsDeviation
%     - writeGroopsInstrument: the vectorised printing is byte-identical
%       to printing record by record, NaN and Inf included, and an
%       export without records is the header alone (review P-001)
%     - writeGroopsInstrument: file layout, LF-only line endings on
%       every platform, datetime input, custom TypeCode, Version and
%       Format, sizeMismatch error
%     - version: semantic-version structure and metadata fields,
%       deliberately without pinning a literal version; the version
%       is the line of Contents.m and version.m holds no literal (3.0.0)
%
%   ACCURACY AND LIMITATIONS
%     - The line-ending test asserts the absence of carriage returns,
%       which is what caught the Windows CRLF defect in version 2.1.1;
%       synthetic reader fixtures intentionally keep 'wt' mode so that
%       CRLF input remains covered on Windows.
%     - version tests verify structure only. Cross-artifact version
%       agreement is the job of testDocConsistency, so a version bump
%       never breaks this suite.
%     - The MJD values the empty-range tests exclude are derived from
%       the reader's own epoch convention, not guessed: writeSimple
%       emits gps_time in seconds past 2000-01-01 12:00 GPS, and
%       parseDataSection maps it with MJD = 51544 + floor((gps +
%       43200)/86400). The two fixture files therefore cover MJD
%       51544.5 to 51546.0, so [51000 51001] and 1999-12-31 both lie
%       strictly before the data, exactly as in the issue report.
%
%   EXAMPLE
%     results = runtests('testUtilities');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v4.2.0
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
            % only touch the path if the toolbox is not already on it, so a
            % test run never strips a path set up via setup_gracefoReading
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
        function f = writeSimple(testCase, name, gpsTimes, valOffset)
            f = fullfile(testCase.workDir, name);
            fid = fopen(f, 'wt');
            fprintf(fid, 'header:\n  dimensions:\n    num_records: %d\n', numel(gpsTimes));
            fprintf(fid, '  variables:\n    - gps_time:\n        units: second\n');
            fprintf(fid, '    - val:\n        units: m\n');
            fprintf(fid, ['    - qualflg:\n        flag_meanings:\n', ...
                '          - bit 0 = Test A\n          - bits 1-2 = Test B\n']);
            fprintf(fid, '# End of YAML header\n');
            for k = 1:numel(gpsTimes)
                fprintf(fid, '%.6f %.6f 00000000\n', gpsTimes(k), valOffset + k);
            end
            fclose(fid);
        end

        function f = writeScaLike(testCase, q)
            % q: N x 4 quaternion rows (angle, i, j, k)
            f = fullfile(testCase.workDir, 'SCA1B_synth.txt');
            fid = fopen(f, 'wt');
            fprintf(fid, 'header:\n  dimensions:\n    num_records: %d\n', size(q,1));
            fprintf(fid, '  variables:\n    - gps_time:\n        units: second\n');
            for nm = {'quatangle','quaticoeff','quatjcoeff','quatkcoeff'}
                fprintf(fid, '    - %s:\n        comment: c\n', nm{1});
            end
            fprintf(fid, '    - qualflg:\n        comment: c\n# End of YAML header\n');
            for k = 1:size(q,1)
                fprintf(fid, '%d %.16f %.16f %.16f %.16f 00000000\n', k-1, q(k,:));
            end
            fclose(fid);
        end
    end

    methods (Test)

        function testMultiConcatenation(testCase)
            localQuietZeroTime(testCase);   % fixture uses tag 0
            f1 = testCase.writeSimple('day1.txt', [0; 43200], 0);
            f2 = testCase.writeSimple('day2.txt', [86400; 129600], 100);
            [t, obs, aux] = gracefoReading.readL1bMulti([string(f1), string(f2)]);

            testCase.verifySize(t, [4, 2]);
            testCase.verifyEqual(obs, [1; 2; 101; 102], 'AbsTol', 1e-9);
            testCase.verifyEqual(aux.recordsPerFile, [2; 2]);
            testCase.verifyEqual(t(4,:), [51546, 0], 'AbsTol', 1e-9);
            testCase.verifySize(aux.qualflg, [4, 8]);   % concatenated
        end

        function testMultiRefusesOtherSatelliteOrProduct(testCase)
            % ACT1B of C and D, joined, would read as one series (2.5.0).
            localQuietZeroTime(testCase);   % fixture uses tag 0
            c1 = testCase.writeSimple('ACT1B_2020-01-01_C_04.txt', [0; 43200], 0);
            d2 = testCase.writeSimple('ACT1B_2020-01-02_D_04.txt', [86400; 129600], 100);
            testCase.verifyError(@() gracefoReading.readL1bMulti([string(c1), string(d2)]), ...
                'gracefoReading:readL1bMulti:inconsistentSatellite');
            p2 = testCase.writeSimple('ACC1B_2020-01-02_C_04.txt', [86400; 129600], 100);
            testCase.verifyError(@() gracefoReading.readL1bMulti([string(c1), string(p2)]), ...
                'gracefoReading:readL1bMulti:inconsistentProduct');
            c2 = testCase.writeSimple('ACT1B_2020-01-02_C_04.txt', [86400; 129600], 100);
            t = gracefoReading.readL1bMulti([string(c1), string(c2)]);
            testCase.verifySize(t, [4 2]);
        end

        function testMultiSingleFileEquivalence(testCase)
            localQuietZeroTime(testCase);   % fixture uses tag 0
            f1 = testCase.writeSimple('day1.txt', [0; 43200; 86400], 0);
            [t1, o1] = gracefoReading.readL1b(f1);
            [t2, o2, aux2] = gracefoReading.readL1bMulti(string(f1));
            testCase.verifyEqual(t2, t1);
            testCase.verifyEqual(o2, o1);
            testCase.verifyEqual(aux2.recordsPerFile, 3);
        end

        function testMultiAcceptsBothOrientations(testCase)
            % G-01 / O-11, issue #16. A row and a column of the same
            % file names must give the identical result; only the row
            % was accepted before.
            localQuietZeroTime(testCase);   % fixture uses tag 0
            f1 = testCase.writeSimple('day1.txt', [0; 43200], 0);
            f2 = testCase.writeSimple('day2.txt', [86400; 129600], 100);
            row = [string(f1), string(f2)];

            [tRow, oRow, auxRow] = gracefoReading.readL1bMulti(row);
            [tCol, oCol, auxCol] = gracefoReading.readL1bMulti(row(:));

            testCase.verifyEqual(tCol, tRow);
            testCase.verifyEqual(oCol, oRow);
            testCase.verifyEqual(auxCol.fileNames, auxRow.fileNames);
            testCase.verifyEqual(auxCol.recordsPerFile, auxRow.recordsPerFile);
            % cellstr, both orientations, reaches the same place
            tCell = gracefoReading.readL1bMulti(cellstr(row(:)));
            testCase.verifyEqual(tCell, tRow);
        end

        function testMultiForwardsOptions(testCase)
            localQuietZeroTime(testCase);   % fixture uses tag 0
            f1 = testCase.writeSimple('day1.txt', [0; 43200], 0);
            f2 = testCase.writeSimple('day2.txt', [86400; 129600], 100);
            t = gracefoReading.readL1bMulti([string(f1), string(f2)], ...
                'TimeFormat', 'datetime');
            testCase.verifyClass(t, 'datetime');
            testCase.verifySize(t, [4, 1]);
        end

        % ---- issue #6: TimeRange excluding every record -----------------

        function testMultiEmptyRangeReturnsCleanEmpties(testCase)
            % Before the fix this raised MATLAB:badsubscript from the
            % cross-file monotonicity check, which indexed time(1,1) on the
            % empty concatenation. The contract is now: clean empties, a
            % fully populated aux, and one documented warning.
            localQuietZeroTime(testCase);   % fixture uses tag 0
            f1 = testCase.writeSimple('day1.txt', [0; 43200], 0);
            f2 = testCase.writeSimple('day2.txt', [86400; 129600], 100);
            files = [string(f1), string(f2)];

            [t, obs, aux] = testCase.verifyWarning(@() gracefoReading.readL1bMulti( ...
                files, 'TimeRange', [51000 51001]), ...
                'gracefoReading:readL1bMulti:noRecordsInRange');
            % the message text: evalc keeps it out of the test log,
            % lastwarn still records it
            lastwarn('', '');
            evalc('gracefoReading.readL1bMulti(files, ''TimeRange'', [51000 51001]);');
            [msg, wid] = lastwarn();
            testCase.verifyEqual(wid, 'gracefoReading:readL1bMulti:noRecordsInRange');
            % the message must be derived from the run, not restated
            testCase.verifyTrue(contains(msg, 'TimeRange'), ...
                'Warning must name the filter that was actually active.');
            testCase.verifyTrue(contains(msg, '4 record(s) parsed from 2 file(s)'), ...
                'Warning must report the measured parsed-record count.');

            testCase.verifyClass(t, 'double');
            testCase.verifySize(t, [0, 2]);
            testCase.verifySize(obs, [0, 1]);
            testCase.verifyEqual(aux.fileNames, files(:));
            testCase.verifyEqual(aux.recordsPerFile, [0; 0]);
            testCase.verifyEqual(aux.numRecordsActual, [2; 2]);
            testCase.verifyEqual(aux.obsNames, {'val'});
        end

        function testMultiEmptyRangeAllTimeFormats(testCase)
            % All three branches of the monotonicity check indexed the
            % first epoch, so all three failed. The datetime range is the
            % one from the issue report: entirely before the data.
            f1 = testCase.writeSimple('day1.txt', [0; 43200], 0);
            f2 = testCase.writeSimple('day2.txt', [86400; 129600], 100);
            files = [string(f1), string(f2)];
            tr = [datetime(1999,12,31,0,0,0), datetime(1999,12,31,1,0,0)];
            wid = 'gracefoReading:readL1bMulti:noRecordsInRange';

            expected = {'mjd', 'double', [0 2]; ...
                        'datetime', 'datetime', [0 1]; ...
                        'gpsns', 'int64', [0 1]};
            for k = 1:size(expected, 1)
                fmt = expected{k, 1};
                % 3-argument form: the documented signature that also
                % returns the outputs of the called function
                t = testCase.verifyWarning(@() gracefoReading.readL1bMulti( ...
                    files, 'TimeRange', tr, 'TimeFormat', fmt), wid);
                testCase.verifyClass(t, expected{k, 2}, ...
                    sprintf('TimeFormat "%s" returned the wrong class.', fmt));
                testCase.verifySize(t, expected{k, 3}, ...
                    sprintf('TimeFormat "%s" lost its column count.', fmt));
            end
        end

        function testMultiEmptyRangeMatchesReadL1b(testCase)
            % Metamorphic: the divergence reported in issue #6 was that
            % readL1b returned empties while readL1bMulti crashed on the
            % same input. One file through both paths must now agree
            % exactly - same class, same size, same content, no tolerance.
            localQuietZeroTime(testCase);   % fixture uses tag 0
            f1 = testCase.writeSimple('day1.txt', [0; 43200], 0);
            tr = [datetime(1999,12,31,0,0,0), datetime(1999,12,31,1,0,0)];
            wid = 'gracefoReading:readL1bMulti:noRecordsInRange';

            for fmt = ["mjd", "datetime", "gpsns"]
                [t1, o1] = gracefoReading.readL1b(f1, ...
                    'TimeRange', tr, 'TimeFormat', fmt);
                [t2, o2] = testCase.verifyWarning(@() gracefoReading.readL1bMulti( ...
                    string(f1), 'TimeRange', tr, 'TimeFormat', fmt), wid);
                testCase.verifyEqual(t2, t1, sprintf( ...
                    'readL1bMulti and readL1b disagree on time for "%s".', fmt));
                testCase.verifyEqual(o2, o1, sprintf( ...
                    'readL1bMulti and readL1b disagree on obs for "%s".', fmt));
            end
        end

        function testMultiEmptyRangeWarningIsPromotable(testCase)
            % A caller that requires data converts the documented warning
            % into an error. This is the contract point the issue asked
            % for, so it must be a real identifier and not a bare crash.
            localQuietZeroTime(testCase);   % fixture uses tag 0
            f1 = testCase.writeSimple('day1.txt', [0; 43200], 0);
            wid = 'gracefoReading:readL1bMulti:noRecordsInRange';
            ws = warning('error', wid);   % returns the previous state of wid
            testCase.addTeardown(@() warning(ws));
            testCase.verifyError(@() gracefoReading.readL1bMulti( ...
                string(f1), 'TimeRange', [51000 51001]), wid);
        end

        function testMultiPartiallyEmptyRangeConcatenates(testCase)
            % Only some files emptied: the monotonicity check still runs on
            % the survivors and must stay silent. Guards the mixed case the
            % empty-guard could have broken.
            % tag 1, not 0: a zero tag is a placeholder and warns (#29)
            f1 = testCase.writeSimple('day1.txt', [1; 43200], 0);
            f2 = testCase.writeSimple('day2.txt', [86400; 129600], 100);
            [t, obs, aux] = testCase.verifyWarningFree(@() ...
                gracefoReading.readL1bMulti([string(f1), string(f2)], ...
                'TimeRange', [51545.2 51546.5]));

            testCase.verifySize(t, [2, 2]);
            testCase.verifyEqual(t, [51545, 43200; 51546, 0], 'AbsTol', 1e-9);
            testCase.verifyEqual(obs, [101; 102], 'AbsTol', 1e-9);
            testCase.verifyEqual(aux.recordsPerFile, [0; 2]);
        end

        function testMultiSingleSurvivingRecordIsMonotonic(testCase)
            % Boundary of the monotonicity check: diff of a one-element
            % series is empty, so no warning may be raised - and one record
            % is not the empty case either.
            % tag 1, not 0: a zero tag is a placeholder and warns (#29)
            f1 = testCase.writeSimple('day1.txt', [1; 43200], 0);
            f2 = testCase.writeSimple('day2.txt', [86400; 129600], 100);
            [t, obs, aux] = testCase.verifyWarningFree(@() ...
                gracefoReading.readL1bMulti([string(f1), string(f2)], ...
                'TimeRange', [51545.9 51546.5]));

            testCase.verifySize(t, [1, 2]);
            testCase.verifyEqual(obs, 102, 'AbsTol', 1e-9);
            testCase.verifyEqual(aux.recordsPerFile, [0; 1]);
        end

        function testDecodeQualFlagsMeanings(testCase)
            localQuietZeroTime(testCase);   % fixture uses tag 0
            f = testCase.writeSimple('day1.txt', [0; 1], 0);
            [~, ~, aux] = gracefoReading.readL1b(f);
            [bits, report] = gracefoReading.decodeQualFlags(aux);

            testCase.verifySize(bits, [2, 8]);
            testCase.verifyFalse(any(bits(:)));
            testCase.verifyEqual(report.meaning(1), "Test A");     % bit 0
            testCase.verifyEqual(report.meaning(2), "Test B");     % bits 1-2
            testCase.verifyEqual(report.meaning(3), "Test B");
            testCase.verifyEqual(report.meaning(4), "(not documented)");
            testCase.verifyEqual(report.countSet, zeros(8,1));

            testCase.verifyError(@() gracefoReading.decodeQualFlags(aux, 'nope'), ...
                'gracefoReading:decodeQualFlags:flagNotFound');
        end

        function testQuaternionNormOkAndViolations(testCase)
            localQuietZeroTime(testCase);   % fixture uses tag 0
            qGood = [1 0 0 0; 0.5 0.5 0.5 0.5];              % unit norm
            qBad  = [1.001 0 0 0];                            % off by 1e-3
            f = testCase.writeScaLike([qGood; qBad]);
            [~, obs, aux] = gracefoReading.readL1b(f);

            [ok, stats] = gracefoReading.checkQuaternionNorm(obs, aux);
            testCase.verifyEqual(ok, [true; true; false]);
            testCase.verifyEqual(stats.numViolations, 1);
            testCase.verifyEqual(stats.maxDeviation, 1e-3, 'RelTol', 1e-6);
            testCase.verifyEqual(stats.n, 3);

            % loose tolerance accepts everything
            okLoose = gracefoReading.checkQuaternionNorm(obs, aux, ...
                'Tolerance', 1e-2);
            testCase.verifyTrue(all(okLoose));
        end

        function testQuaternionNormNoRecordsGivesScalarNaN(testCase)
            % max([], [], 'omitnan') is empty; the statistics must stay
            % scalar so a caller can print or compare them for N = 0.
            obs = zeros(0, 4);
            aux = struct('obsNames', {{'quatangle', 'quaticoeff', ...
                'quatjcoeff', 'quatkcoeff'}});
            [ok, stats] = gracefoReading.checkQuaternionNorm(obs, aux);
            testCase.verifySize(ok, [0, 1]);
            testCase.verifyEqual(stats.numRecords, 0);
            testCase.verifyEqual(stats.numViolations, 0);
            testCase.verifySize(stats.maxDeviation, [1, 1]);
            testCase.verifySize(stats.rmsDeviation, [1, 1]);
            testCase.verifyTrue(isnan(stats.maxDeviation));
            testCase.verifyTrue(isnan(stats.rmsDeviation));
        end

        function testQuaternionNormNumRecordsAndDeprecatedN(testCase)
            localQuietZeroTime(testCase);   % fixture uses tag 0
            f = testCase.writeScaLike([1 0 0 0; 0.5 0.5 0.5 0.5]);
            [~, obs, aux] = gracefoReading.readL1b(f);
            [~, stats] = gracefoReading.checkQuaternionNorm(obs, aux);
            testCase.verifyTrue(isfield(stats, 'numRecords'));
            testCase.verifyTrue(isfield(stats, 'n'));
            testCase.verifyEqual(stats.numRecords, 2);
            testCase.verifyEqual(stats.n, stats.numRecords);
        end

        function testQuaternionNormNaNRecordIsViolationNotStatistic(testCase)
            obs = [1 0 0 0; 1.001 0 0 0; NaN 0 0 0];
            aux = struct('obsNames', {{'quatangle', 'quaticoeff', ...
                'quatjcoeff', 'quatkcoeff'}});
            [ok, stats] = gracefoReading.checkQuaternionNorm(obs, aux);
            testCase.verifyEqual(ok, [true; false; false]);
            testCase.verifyEqual(stats.numViolations, 2);
            testCase.verifyEqual(stats.maxDeviation, 1e-3, 'RelTol', 1e-9);
            testCase.verifyEqual(stats.rmsDeviation, sqrt(1e-3^2 / 2), ...
                'RelTol', 1e-9);
        end

        function testQuaternionNormWrongProductRaises(testCase)
            localQuietZeroTime(testCase);   % fixture uses tag 0
            f = testCase.writeSimple('day1.txt', [0; 1], 0);
            [~, obs, aux] = gracefoReading.readL1b(f);
            testCase.verifyError(@() gracefoReading.checkQuaternionNorm(obs, aux), ...
                'gracefoReading:checkQuaternionNorm:columnsNotFound');
        end

        function testGroopsWriterRoundtrip(testCase)
            t = [58849, 0; 58849, 43200.5; 58850, 100];
            data = [1.5, -2.5; 3.5, -4.5; 5.5, -6.5];
            f = fullfile(testCase.workDir, 'out.groops.txt');
            gracefoReading.writeGroopsInstrument(f, t, data, 'TypeCode', 7);

            % splitlines is line-ending agnostic (LF and CRLF): on Windows,
            % splitting on '\n' alone left an invisible trailing \r on each
            % line and failed the comparison (found by this test on Windows).
            lines = cellstr(splitlines(strtrim(fileread(f))));
            testCase.verifyEqual(lines{1}, 'groops instrument version=20200123');
            testCase.verifyFalse(contains(fileread(f), sprintf('\r')), ...
                'GROOPS export must use LF line endings on all platforms.');
            testCase.verifyEqual(sscanf(lines{2}, '%d %d')', [7, 2]);
            testCase.verifyEqual(sscanf(lines{3}, '%d'), 3);
            rec = sscanf(lines{4}, '%f')';
            testCase.verifyEqual(rec(1), 58849, 'AbsTol', 1e-9);
            testCase.verifyEqual(rec(2:3), data(1,:), 'AbsTol', 1e-12);
            rec2 = sscanf(lines{5}, '%f')';
            testCase.verifyEqual(rec2(1), 58849 + 43200.5/86400, 'AbsTol', 2e-11);

            % size mismatch raises
            testCase.verifyError(@() gracefoReading.writeGroopsInstrument( ...
                f, t, data(1:2,:)), ...
                'gracefoReading:writeGroopsInstrument:sizeMismatch');
        end

        function testGroopsWriterDatetimeInput(testCase)
            t = datetime(2020,1,1,0,0,0) + seconds([0; 1]);
            f = fullfile(testCase.workDir, 'out2.groops.txt');
            gracefoReading.writeGroopsInstrument(f, t, [1; 2]);
            lines = cellstr(splitlines(strtrim(fileread(f))));
            rec = sscanf(lines{4}, '%f')';
            testCase.verifyEqual(rec(1), 58849, 'AbsTol', 1e-9);
        end

        function testGroopsWriterMatchesPerRecordPrinting(testCase)
            % review P-001: one vectorised fprintf replaces the loop over
            % records; the bytes must be those of printing each record on
            % its own, special values included, and a file without
            % records keeps its three header lines
            rng(3);
            n = 500;
            t = [58849 * ones(n, 1), sort(rand(n, 1)) * 86400];
            data = randn(n, 4);
            data(5, 2) = NaN; data(6, 3) = Inf; data(7, 1) = -Inf; data(8, 4) = -0;
            f = fullfile(testCase.workDir, 'vec.groops.txt');
            gracefoReading.writeGroopsInstrument(f, t, data);
            ref = sprintf('groops instrument version=%d\n%d %d\n%d\n', 20200123, 0, 4, n);
            mjdDec = t(:, 1) + t(:, 2) / 86400;
            for r = 1:n
                ref = [ref, sprintf(['%.15f', repmat(' %.16e', 1, 4), '\n'], ...
                    mjdDec(r), data(r, :))]; %#ok<AGROW>
            end
            testCase.verifyEqual(fileread(f), ref);
            f0 = fullfile(testCase.workDir, 'empty.groops.txt');
            gracefoReading.writeGroopsInstrument(f0, zeros(0, 2), zeros(0, 3));
            testCase.verifyEqual(fileread(f0), ...
                sprintf('groops instrument version=%d\n%d %d\n%d\n', 20200123, 0, 3, 0));
        end

        function testVersion(testCase)
            % Deliberately no hardcoded version literal here: pinning the
            % release number in two places caused a test failure after the
            % 2.0.1 bump. Cross-artifact version consistency (version.m,
            % Contents.m, HTML product page) is enforced by
            % testDocConsistency; this test checks structure only.
            [v, info] = gracefoReading.version();
            testCase.verifyMatches(v, '^\d+\.\d+\.\d+$', ...
                'Version must be a semantic version string.');
            testCase.verifyEqual(info.version, v);
            testCase.verifyMatches(info.date, '^\d{4}-\d{2}-\d{2}$');
            testCase.verifyEqual(info.license, 'MIT');
            testCase.verifyTrue(contains(info.developedWith, 'Claude'));
        end

        function testVersionComesFromContents(testCase)
            % HANDOVER O-3 (3.0.0): Contents.m is the one authority;
            % version.m holds no literal and returns Contents.m's line.
            pkg = fileparts(which('gracefoReading.version'));
            tok = regexp(fileread(fullfile(pkg, 'Contents.m')), ...
                '% Version (\d+\.\d+\.\d+)\s+(\d{4}-\d{2}-\d{2})', 'tokens', 'once');
            testCase.assertNotEmpty(tok, 'Contents.m has no version line.');
            [v, info] = gracefoReading.version();
            testCase.verifyEqual(v, tok{1});
            testCase.verifyEqual(info.date, tok{2});
            code = fileread(fullfile(pkg, 'version.m'));
            testCase.verifyEmpty(regexp(code, '^[^%\n]*''\d+\.\d+\.\d+''', ...
                'lineanchors', 'once'), 'version.m carries a version literal.');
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
