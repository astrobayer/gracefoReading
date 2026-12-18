classdef testRealData < matlab.unittest.TestCase
%TESTREALDATA  Acceptance tests on real PO.DAAC RL04 and AEI files committed as excerpts.
%
%   DESCRIPTION
%     Regression suite that reads genuine GRACE-FO Level-1B files
%     committed in tests/data/realdata/ - whole small products, and excerpts
%     of the large ones cut by tests/data/make_excerpts.m - and compares
%     the result against values read off the files' text or derived
%     independently with the Python reference implementation in
%     tests/oracles/. This is the guard against the failure
%     mode that produced version 1.0: a reader built on invented header
%     conventions that works on synthetic fixtures and fails on every
%     real file.
%
%     This is the fast tier: it reads only the committed files, never
%     the data pool and never the network. The full-day golden numbers
%     (86 400 records, AHK1B's 864 077 and LHK1B's 1 169 274) are in
%     the realdata tier, testRealDataFull.
%
%     Run with:
%       results = runtests('testRealData'); table(results)
%
%   COVERAGE
%     - real header dialect: "variables:" with "- varname:" entries
%     - ACT1B, GNV1B, SCA1B, KBR1B, LRI1B excerpts of 2020-01-01:
%       record counts, sampling, column names, first values, orbit
%       radius, quaternion norm
%     - AEI LRI1B v52 excerpt: the same reader, epochs identical to JPL's
%     - the hybrid transplant accelerometer ACH1B of GRACE D, including
%       its identically zero angular columns
%     - the housekeeping products AHK1B (32-bit prod_flag, colliding
%       declared names) and LHK1B (sensor names with a space) (G-04)
%     - fractional time declared in microseconds (THR1B, MAS1B)
%     - qualflg and prod_flag as 8-character bit strings
%     - MAS1B prod_flag-controlled variable-length records, including
%       the first gas-mass values and the resulting NaN pattern
%     - char columns and identifier columns routed to aux
%     - the clock products of GRACE-FO (#29): CLK1B C of 2020-01-02 read
%       through its single rcv_time column, and TIM1B D of 2020-01-02
%       with its 31 records whose receiver time is 0 - reported by
%       zeroTime, removed by 'DropZeroTime', and flagged by the product
%       itself (qualflg bit 3)
%
%   ACCURACY AND LIMITATIONS
%     - The excerpts are the first N records of the published day with
%       num_records rewritten; tests/data/realdata/README.md lists each one's
%       source, the original's SHA-256 and the cut, and testExcerpts
%       checks that table. What depends on N is derived from the count.
%     - Expected values describe the committed files and are not claims
%       about other days or releases.
%     - The CLK1B and TIM1B extracts of 2020-01-02 (60 records each,
%       num_records rewritten) were taken byte for byte from the
%       runner's DATAPOOL by the scan of PR #31 and their expected
%       values derived with Python from the extracts' text, not with
%       this reader.
%     - A missing committed file fails its point; nothing here skips.
%     - Tolerances follow the ASCII precision of the products, which
%       is well within double precision; 'AbsTol', 0 where a value is
%       printed with 16 significant digits and so read exactly.
%
%   EXAMPLE
%     results = runtests('testRealData');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v6.0.0
%   Created:  2026-08-01
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties
        dataDir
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
            testCase.dataDir = fullfile(here, 'data', 'realdata');
        end
    end

    methods (Access = private)
        function f = requireFile(testCase, name)
            % The committed folder only: the fast tier never reads the
            % pool, so no full day can shadow an excerpt.
            f = fullfile(testCase.dataDir, name);
            testCase.assertTrue(isfile(f), sprintf( ...
                'Committed test file %s is missing from %s.', name, testCase.dataDir));
        end

        function verifyGenericInvariants(testCase, t, obs, aux, product)
            % The promises the header-driven reader makes for ANY RL04
            % product, checked on real bytes. Written as invariants and
            % not as golden numbers on purpose: a golden number for a
            % file nobody in this repository has read would be an
            % assumption dressed as a measurement, which is the failure
            % O-1 records. The numbers follow when the file does.
            testCase.verifyEqual(aux.product, product);
            testCase.verifySize(t, [size(obs, 1), 2]);
            testCase.verifyGreaterThan(size(t, 1), 0);
            testCase.verifyEqual(aux.numRecordsActual, size(t, 1));
            testCase.verifyEqual(aux.timeSystem, 'GPS');
            testCase.verifyEqual(aux.epochMJD, 51544);

            % Non-decreasing epochs, day-of-second in range. NOT strictly
            % increasing: measured 2026-09-22, the long-format
            % housekeeping products carry one record per SENSOR per
            % epoch, so real LHK1B opens with three records all tagged
            % 631108800.872776889 (pztInLoopStatus, pztOutOfLoopStatus,
            % quadDc0). Strictness is a property of the one-record-per-
            % epoch products and is asserted where it is known to hold,
            % not here.
            secs = (t(:,1) - t(1,1)) * 86400 + (t(:,2) - t(1,2));
            testCase.verifyTrue(all(diff(secs) >= 0), ...
                'Epochs of a real product must never go backwards.');
            testCase.verifyGreaterThanOrEqual(min(t(:,2)), 0);
            testCase.verifyLessThan(max(t(:,2)), 86400);

            % every declared variable is reachable under its own field
            testCase.verifyEqual(numel(aux.variableFieldNames), ...
                numel(aux.variableNames));
            testCase.verifyEqual(numel(unique(aux.variableFieldNames)), ...
                numel(aux.variableNames), ...
                'Two declared variables must never share one aux field.');
            testCase.verifyEqual(numel(aux.obsNames), size(obs, 2));
        end

    end

    methods (Test)

        % ----- Excerpts cut by tests/data/make_excerpts.m (2.0.0) -----
        % The first N records of the published 2020-01-01 day, header
        % byte for byte but num_records. What depends on N is DERIVED
        % from the count (each product samples from midnight without a
        % gap, so the last epoch is fixed by N and the step); what does
        % not is asserted outright. First-record values are read off the
        % file's text (tests/data/realdata/README.md), not off this reader.
        % The full-day golden numbers are in testRealDataFull.

        function testACT1B(testCase)
            f = testCase.requireFile('ACT1B_2020-01-01_C_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);
            testCase.verifyGenericInvariants(t, obs, aux, 'ACT1B');

            n = aux.numRecordsHeader;
            testCase.verifyEqual(n, 120, 'make_excerpts keeps 120 records');
            testCase.verifySize(t, [n, 2]);
            testCase.verifyEqual(t(1,:),   [58849, 0], 'AbsTol', 1e-9);
            testCase.verifyEqual(t(end,:), [58849, n-1], 'AbsTol', 1e-9);   % 1 Hz
            testCase.verifyEqual(aux.obsNames, ...
                {'lin_accl_x','lin_accl_y','lin_accl_z', ...
                 'ang_accl_x','ang_accl_y','ang_accl_z', ...
                 'acl_x_res','acl_y_res','acl_z_res'});
            testCase.verifySize(obs, [n, 9]);
            testCase.verifyEqual(aux.GRACEFO_id(1), 'C');
            testCase.verifyEqual(aux.timeVariable, 'gps_time');
            % first record as printed (%.16g, so exact in double)
            testCase.verifyEqual(obs(1, 1:3), [-3.160857950811383e-07, ...
                -1.125395304226135e-05, -1.627620827509331e-07], 'AbsTol', 0);
        end

        function testGNV1B(testCase)
            f = testCase.requireFile('GNV1B_2020-01-01_C_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);
            testCase.verifyGenericInvariants(t, obs, aux, 'GNV1B');

            n = aux.numRecordsHeader;
            testCase.verifyEqual(n, 60, 'make_excerpts keeps 60 records');
            testCase.verifyEqual(t(end,:), [58849, n-1], 'AbsTol', 1e-9);   % 1 Hz
            testCase.verifyEqual(numel(aux.obsNames), 12);   % pos/vel + errs
            testCase.verifyEqual(aux.coord_ref(1), 'E');
            testCase.verifyEqual(obs(1, 1), 1821292.644172022, 'AbsTol', 0);
            % orbit radius sanity: |r| within 6700-7100 km
            r = sqrt(sum(obs(:,1:3).^2, 2));
            testCase.verifyGreaterThan(min(r), 6.7e6);
            testCase.verifyLessThan(max(r), 7.1e6);
        end

        function testSCA1B(testCase)
            f = testCase.requireFile('SCA1B_2020-01-01_C_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);
            testCase.verifyGenericInvariants(t, obs, aux, 'SCA1B');

            n = aux.numRecordsHeader;
            testCase.verifyEqual(n, 120, 'make_excerpts keeps 120 records');
            testCase.verifyEqual(t(end,:), [58849, n-1], 'AbsTol', 1e-9);   % 1 Hz
            testCase.verifyEqual(aux.obsNames, ...
                {'quatangle','quaticoeff','quatjcoeff','quatkcoeff','qual_rss'});
            testCase.verifyEqual(aux.sca_id(1), 23);
            testCase.verifyEqual(obs(1, 1), 0.9521744046729262, 'AbsTol', 0);
            % quaternion norm check on real attitude data
            [ok, stats] = gracefoReading.checkQuaternionNorm(obs, aux, ...
                'Tolerance', 1e-6);
            testCase.verifyTrue(all(ok), sprintf( ...
                'Quaternion norm violations: %d (max dev %.3g)', ...
                stats.numViolations, stats.maxDeviation));
        end

        function testKBR1B(testCase)
            f = testCase.requireFile('KBR1B_2020-01-01_Y_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);
            testCase.verifyGenericInvariants(t, obs, aux, 'KBR1B');

            n = aux.numRecordsHeader;
            testCase.verifyEqual(n, 60, 'make_excerpts keeps 60 records');
            testCase.verifyEqual(t(end,:), [58849, 5*(n-1)], 'AbsTol', 1e-9);   % 5 s
            testCase.verifyEqual(numel(aux.obsNames), 14);
            testCase.verifyEqual(aux.obsNames{1}, 'biased_range');
            testCase.verifyTrue(any(strcmp(aux.obsNames, 'K_A_SNR')));
            testCase.verifyEqual(obs(1, 1), 825651.4779903677, 'AbsTol', 0);
        end

        function testLRI1B(testCase)
            f = testCase.requireFile('LRI1B_2020-01-01_Y_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);
            testCase.verifyGenericInvariants(t, obs, aux, 'LRI1B');

            n = aux.numRecordsHeader;
            testCase.verifyEqual(n, 60, 'make_excerpts keeps 60 records');
            testCase.verifyEqual(t(end,:), [58849, 2*(n-1)], 'AbsTol', 1e-9);   % 2 s
            testCase.verifyEqual(numel(aux.obsNames), 14);
            testCase.verifySize(obs, [n, 14]);
            testCase.verifyEqual(obs(1, 1), 1084.381712833634, 'AbsTol', 0);
        end

        function testAeiLRI1B(testCase)
            % AEI's alternative LRI1B v52 (CC BY 3.0) is written in the
            % same YAML dialect as JPL's and declares the same columns,
            % so the generic reader reads it unchanged. Metamorphic
            % against JPL's LRI1B of the same day: the epochs coincide
            % exactly, which a wrong time decoding of either could not
            % produce. AEI's biased_range starts at 0 (its own ambiguity
            % choice), JPL's at 1084.38 m, so only the epochs and the
            % layout are compared, not the range.
            f = testCase.requireFile('LRI1B_2020-01-01_Y_52.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);
            testCase.verifyGenericInvariants(t, obs, aux, 'LRI1B');
            fJpl = testCase.requireFile('LRI1B_2020-01-01_Y_04.txt');
            [tJpl, ~, auxJpl] = gracefoReading.readL1b(fJpl);
            testCase.verifyEqual(t, tJpl, 'AEI and JPL LRI1B share their epochs');
            testCase.verifyEqual(aux.obsNames, auxJpl.obsNames);
            testCase.verifyEqual(obs(1, 1:2), [0, 0.01195674100803975], 'AbsTol', 0);
        end

        function testAHK1B(testCase)
            % G-04 / V-13, issue #19, on the first 120 records. Which
            % columns a record carries is set by prod_flag, and the
            % declared names are not all MATLAB identifiers: every
            % declared variable must keep its own field. The header is
            % the published one, so all 36 declarations are here.
            f = testCase.requireFile('AHK1B_2020-01-01_C_04.txt');
            ws = warning('off', 'gracefoReading:readL1b:variableNameAdjusted');
            c = onCleanup(@() warning(ws)); %#ok<NASGU>
            [t, obs, aux] = gracefoReading.readL1b(f);
            testCase.verifyGenericInvariants(t, obs, aux, 'AHK1B');

            testCase.verifyEqual(aux.numRecordsActual, 120, ...
                'make_excerpts keeps 120 records');
            testCase.verifyEqual(numel(aux.variableNames), 36);
            testCase.verifyEqual(size(aux.prod_flag, 2), 32, ...
                'AHK1B carries a 32-character prod_flag (measured 2026-09-22)');
            [bits, report] = gracefoReading.decodeQualFlags(aux, 'prod_flag');
            testCase.verifySize(bits, [size(t, 1), 32]);
            testCase.verifyEqual(numel(report.meaning), 32);
            testCase.verifyEqual(bits(:, 1), aux.prod_flag(:, end) == '1', ...
                'Bit 0 is the rightmost character of the raw bit string.');
            declared = string(aux.variableNames);
            for want = ["TSU_Y+", "TSU_Y-", "TSU_Z+", "TSU Z-"]
                testCase.verifyTrue(any(declared == want), sprintf( ...
                    'AHK1B declares %s; the header parser must keep it.', want));
            end
            testCase.verifyEqual(numel(unique(aux.variableFieldNames)), ...
                numel(aux.variableNames), ...
                'Colliding declared names must map to distinct aux fields.');
            for pair = ["+15V" "-15V"; "+48V" "-48V"; "TSU_Y+" "TSU_Y-"]'
                i1 = find(declared == pair(1), 1);
                i2 = find(declared == pair(2), 1);
                testCase.verifyNotEmpty(i1, sprintf('%s not declared', pair(1)));
                testCase.verifyNotEmpty(i2, sprintf('%s not declared', pair(2)));
                if isempty(i1) || isempty(i2), continue; end
                testCase.verifyNotEqual(aux.variableFieldNames{i1}, ...
                    aux.variableFieldNames{i2}, sprintf( ...
                    '%s and %s must not share one field.', pair(1), pair(2)));
            end
        end

        function testLHK1B(testCase)
            % G-04 / V-14, issue #19, on the first 600 records: the long
            % format of eight declared columns ending in a free-text
            % sensor name. Records 427 and 429 of the day (file lines
            % 537 and 539) carry a SPACE in the name, so they have nine
            % whitespace-separated tokens where the header declares
            % eight; the first of them raised columnMismatch until
            % 2026-09-22. Counted on the text with Python (2 of 600).
            f = testCase.requireFile('LHK1B_2020-01-01_C_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);
            testCase.verifyGenericInvariants(t, obs, aux, 'LHK1B');

            testCase.verifyEqual(aux.numRecordsActual, 600, ...
                'make_excerpts keeps 600 records');
            testCase.verifyEqual(aux.variableNames, ...
                {'time_intg','time_frac','time_ref','GRACEFO_id', ...
                 'qualflg','sensortype','sensorvalue','sensorname'});
            testCase.verifyEqual(aux.obsNames, {'sensorvalue'});
            testCase.verifyClass(aux.sensorname, 'cell');
            names = string(aux.sensorname);
            testCase.verifyEqual(numel(names), 600);
            testCase.verifyEqual(find(contains(names, " ")), [427; 429]);
            testCase.verifyEqual(names(427), "fpga_state: science_state");
            testCase.verifyEqual(names(429), "mode: science");
            testCase.verifyEqual(names(1), "pztInLoopStatus");
        end

        function testTHR1B(testCase)
            f = testCase.requireFile('THR1B_2020-01-01_C_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);

            testCase.verifyEqual(aux.numRecordsHeader, 471);
            testCase.verifySize(t, [471, 2]);
            testCase.verifyEqual(aux.timeVariable, 'time_intg+time_frac');
            % microsecond scaling: first epoch 250.090489 s of day
            testCase.verifyEqual(t(1,:), [58849, 250.090489], 'AbsTol', 1e-6);
            testCase.verifyEqual(t(end,:), [58849, 86365.089535], 'AbsTol', 1e-6);
            testCase.verifyEqual(numel(aux.obsNames), 42);
            testCase.verifyEqual(aux.time_ref(1), 'G');
            % thruster counts are non-negative integers
            testCase.verifyGreaterThanOrEqual(min(obs(:)), 0);
        end


        function testMAS1B(testCase)
            f = testCase.requireFile('MAS1B_2020-01-01_C_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);

            testCase.verifyEqual(aux.numRecordsHeader, 24);
            testCase.verifySize(t, [24, 2]);
            % microsecond frac + 00:59:59.990452 first epoch
            testCase.verifyEqual(t(1,:), [58849, 3599.990452], 'AbsTol', 1e-6);
            testCase.verifyEqual(t(end,:), [58849, 86399.989534], 'AbsTol', 1e-6);
            % prod_flag "11000000": only gas_mass_tnk1/2 present
            i1 = strcmp(aux.obsNames, 'gas_mass_tnk1');
            i2 = strcmp(aux.obsNames, 'gas_mass_tnk2');
            testCase.verifyTrue(all(~isnan(obs(:, i1))));
            testCase.verifyTrue(all(~isnan(obs(:, i2))));
            iThr = strcmp(aux.obsNames, 'mass_thr');
            testCase.verifyTrue(all(isnan(obs(:, iThr))));
            % first record values from the file itself
            testCase.verifyEqual(obs(1, i1), 15.25970067419259, 'AbsTol', 1e-12);
            testCase.verifyEqual(obs(1, i2), 15.23406422398089, 'AbsTol', 1e-12);
            % flag decoding from header metadata
            [bits, report] = gracefoReading.decodeQualFlags(aux, 'prod_flag');
            testCase.verifyTrue(all(bits(:, 7) & bits(:, 8)));  % bits 6,7
            testCase.verifyEqual(report.meaning(7), "gas_mass_tnk1");
            testCase.verifyEqual(report.meaning(8), "gas_mass_tnk2");
        end

        function testACH1B(testCase)
            % G-04 / V-16, issue #19. ACH1B is the hybrid transplant
            % accelerometer product used by gravity RL06.3
            % (ACH = ACU + ACS + ACM + AC0). It is an ordinary RL04
            % YAML product, so what this row verifies is the GENERIC
            % READER on the real bytes, not a layout.
            %
            % The file is GRACE D, not C: satellite D is the one whose
            % accelerometer failed and therefore the one the transplant
            % exists for. It is bundled trimmed to 120 records, so this
            % row no longer waits on the pool.
            %
            % Until 2.0.0 the lookup was pool first, and the owner's
            % pool holds the full published day under this very name
            % (CI run 35707090459 read 86 400 records here). The fast
            % tier no longer reads the pool; what is length dependent
            % stays DERIVED from the record count, and the full day is
            % testRealDataFull/testACH1B.
            f = testCase.requireFile('ACH1B_2020-01-01_D_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);
            testCase.verifyGenericInvariants(t, obs, aux, 'ACH1B');

            n = size(t, 1);
            testCase.verifyEqual(n, 120, 'the bundled extract is 120 records');

            % 1 Hz from midnight with no gap anywhere, so the
            % last epoch is fixed by the record count alone.
            testCase.verifyEqual(aux.numRecordsHeader, n);
            testCase.verifyEqual(t(1,:),   [58849,   0], 'AbsTol', 1e-9);
            testCase.verifyEqual(t(end,:), [58849, n-1], 'AbsTol', 1e-9);

            % Independent of length: twelve declared variables, nine
            % observation columns - exactly classic ACC1B's, which is
            % what makes this file confirmation of that measured
            % layout rather than only a reader check.
            testCase.verifyEqual(numel(aux.variableNames), 12);
            testCase.verifyEqual(aux.obsNames, ...
                {'lin_accl_x','lin_accl_y','lin_accl_z', ...
                 'ang_accl_x','ang_accl_y','ang_accl_z', ...
                 'acl_x_res','acl_y_res','acl_z_res'});
            testCase.verifyEqual(aux.GRACEFO_id(1), 'D');
            testCase.verifyEqual(aux.timeVariable, 'gps_time');
            testCase.verifyEqual(obs(1, 1:3), ...
                [3.146952561383804e-07, 1.125335240065487e-05, ...
                 -1.781514495161417e-07], 'AbsTol', 1e-20);

            % The transplant carries LINEAR accelerations only: the
            % three angular columns are declared, so the reader must
            % return them, and are identically zero - over all 86 400
            % records of the published day, not only over the extract.
            iAng = 4:6;
            testCase.verifyEqual(obs(:, iAng), zeros(n, 3));
        end


        function testCLK1B(testCase)
            % Issue #29: v1.1.0 refused CLK1B with noTime, because its
            % time tag is one integer receiver-time column, rcv_time.
            f = testCase.requireFile('CLK1B_2020-01-02_C_04.txt');
            [t, obs, aux] = testCase.verifyWarningFree(@() gracefoReading.readL1b(f));
            testCase.verifyGenericInvariants(t, obs, aux, 'CLK1B');
            testCase.verifyEqual(aux.numRecordsHeader, 60, ...
                'The bundled extract has 60 records; a pool file would shadow it.');
            testCase.verifyEqual(aux.timeVariable, 'rcv_time');
            testCase.verifyEqual(aux.obsNames, ...
                {'eps_time', 'eps_err', 'eps_drift', 'drift_err'});
            tns = gracefoReading.readL1b(f, 'TimeFormat', 'gpsns');
            testCase.verifyEqual(tns([1 2 end]), ...
                int64([631194900; 631194900; 631195480]) * int64(1e9));
            iEps = strcmp(aux.obsNames, 'eps_time');
            testCase.verifyEqual(obs([1 end], iEps), ...
                [-0.0104623276378565; -0.01046875679691837], 'AbsTol', 1e-17);
            % the first epoch is written twice; only the first copy has
            % bit 1 ("extrapolation of eps_time not valid BEFORE rcv_time")
            testCase.verifyEqual(aux.qualflg(1:2, :), ['00000010'; '00000000']);
        end

        function testTIM1BZeroTime(testCase)
            % Issue #29: real TIM1B D of 2020-01-02 carries 31 records
            % whose receiver time is 0 - records 7872..7902 of the day,
            % 11..41 of the extract. The product flags every one of them
            % with qualflg bit 3, "Receiver Time mapping not defined".
            f = testCase.requireFile('TIM1B_2020-01-02_D_04.txt');
            [t, ~, aux] = testCase.verifyWarning(@() ...
                gracefoReading.readL1b(f, 'TimeFormat', 'gpsns'), ...
                'gracefoReading:readL1b:zeroTime');
            testCase.verifyEqual(aux.numRecordsHeader, 60, ...
                'The bundled extract has 60 records; a pool file would shadow it.');
            testCase.verifyEqual(aux.timeVariable, 'rcvtime_intg+rcvtime_frac');
            testCase.verifyEqual(aux.numRecordsZeroTime, 31);
            testCase.verifyEqual(find(t == 0), (11:41)');

            [t2, ~, aux2] = testCase.verifyWarning(@() ...
                gracefoReading.readL1b(f, 'TimeFormat', 'gpsns', 'DropZeroTime', true), ...
                'gracefoReading:readL1b:zeroTime');
            testCase.verifySize(t2, [29, 1]);
            % int64 arithmetic: a literal 631258091000000119 is parsed as
            % a double first and would round to ...128 (above 2^53)
            testCase.verifyEqual(t2([1 end]), ...
                int64([631258091; 631258563]) * int64(1e9) + int64([119; 0]));
            testCase.verifyTrue(all(diff(t2) > 0), 'Without them the tags increase.');
            testCase.verifyEqual(aux2.numRecordsZeroTime, 31);
            testCase.verifyEqual(aux2.numRecordsActual, 60);

            % The product's own flag selects exactly the same records.
            ws = warning('off', 'gracefoReading:readL1b:zeroTime');
            testCase.addTeardown(@() warning(ws));
            t3 = gracefoReading.readL1b(f, 'TimeFormat', 'gpsns', 'QualityBitMask', 3);
            testCase.verifyEqual(t3, t2);
        end

        function testMultiFileMixedProductsRejected(testCase)
            f1 = testCase.requireFile('ACT1B_2020-01-01_C_04.txt');
            f2 = testCase.requireFile('SCA1B_2020-01-01_C_04.txt');
            testCase.verifyError(@() gracefoReading.readL1bMulti( ...
                [string(f1), string(f2)]), ...
                'gracefoReading:readL1bMulti:inconsistentVariables');
        end

    end
end
