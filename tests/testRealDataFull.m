classdef (TestTags = {'realdata'}) testRealDataFull < matlab.unittest.TestCase
%TESTREALDATAFULL  Acceptance tests on the full published days in the user's data pool.
%
%   DESCRIPTION
%     The realdata tier (tag "realdata", docs/DATA_POOL.md section 5):
%     the golden numbers of the complete GRACE-FO Level-1B days of
%     2020-01-01 and of the full ITSG kinematic-orbit day, read from the
%     user's data pool. These are the numbers the excerpts in
%     tests/data/realdata cannot carry: 86 400 records at 1 Hz, 864 077
%     AHK1B records with a 32-character prod_flag, 1 169 274 LHK1B
%     records of which 2 886 carry a space in the sensor name, and the
%     sub-microsecond clock departures of the kinematic orbit.
%
%     It never runs on a pull request: CI runs it only when started by
%     hand (ci.yml, workflow_dispatch, tier = realdata). Each point names
%     its representative, the fast test that runs the same code path at
%     the same tolerance on a committed excerpt (ci-admin CI_GUIDE D-27,
%     kind D3; checked by tools/sourceIntegrity.py, check 5). The
%     kinematic jitter is a property of the day, not of the code: its
%     representative reads an epoch 213 ns before midnight exactly. Every point
%     skips by assumption when its file is absent from the pool, so a
%     run without a pool passes and covers nothing; tools/reportPool names
%     what was found before the suite runs.
%
%     Run with:
%       results = runtests('testRealDataFull'); table(results)
%
%   COVERAGE
%     - ACT1B, GNV1B, SCA1B, KBR1B, LRI1B of 2020-01-01: record counts,
%       last epochs, column names, orbit radius, quaternion norm
%     - AHK1B: 864 077 records, 36 declared variables, the 32-bit
%       prod_flag, the colliding declared names
%     - LHK1B: 1 169 274 records, the 2 886 space-bearing sensor names
%     - ACH1B of GRACE D: the full day, angular columns zero throughout
%     - ITSG kinematic orbit: the receiver-clock driven sampling jitter
%     - a point whose file is absent is filtered with a message that
%       names the source, the folder and how to give the data folder
%       (missingMessage, 4.0.0)
%
%   ACCURACY AND LIMITATIONS
%     - The files are looked up where the catalogue
%       (gracefoReading.internal.poolCatalogue, testFiles/testFolder)
%       puts them, and only there: the Level-1B days inside the
%       2020-01-01 archives as downloaded (GRACEFO/L1B/RL04/2020/
%       gracefo_1B_2020-01-01_RL04.ascii.<noLRI|LRI|ACX>.tgz, opened by
%       gracefoReading.poolFiles into the pool's cache), the ITSG
%       kinematic orbit in its year folder. Unpacked day folders (before
%       2.2.0) and the old layouts RawData/tests/realdata and the pool
%       root are not read. Nothing falls back to the bundled excerpts: a
%       point that cannot find the full day skips; a corrupt archive
%       fails the point.
%     - The golden numbers were measured on the runner's pool (CI runs
%       35696829972, 35697358724, 35707090459) and are unchanged from
%       testRealData of 1.7.0, where they lived until 2.0.0.
%     - Tolerances follow the ASCII precision of the products, which
%       is well within double precision.
%
%   EXAMPLE
%     results = runtests('testRealDataFull');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v6.0.1
%   Created:  2026-11-29
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties
        dataPool (1,1) string = ""
    end

    methods (TestClassSetup)
        function addToPath(testCase)
            here = fileparts(mfilename('fullpath'));
            codeDir = fileparts(here);
            if ~any(strcmp(strsplit(path, pathsep), codeDir))
                addpath(codeDir);
                testCase.addTeardown(@() rmpath(codeDir));
            end
            testCase.dataPool = testRealDataFull.resolvePool();
        end
    end

    methods (Access = private)
        function f = requireFile(testCase, name)
            % The data folder only; filtered (assumption) when the day is
            % absent, with where the file comes from and where it goes.
            f = testRealDataFull.resolveFixture(name);
            testCase.assumeTrue(strlength(f) > 0, ...
                testRealDataFull.missingMessage(name, testCase.dataPool));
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

    methods (Static)
        function msg = missingMessage(name, pool)
            %MISSINGMESSAGE  What to do about a realdata file that is absent.
            %
            % INPUT
            %   name - string | char, 1x1. Bare file name.
            %   pool - string, 1x1. The data folder in use, "" when none.
            %
            % OUTPUT
            %   msg - char, [1 x N]. Where the file comes from, the
            %         folder below the data folder where it is expected
            %         and how to name the data folder; from the
            %         catalogue (docs/DATA_POOL.md section 6).
            name = string(name);
            from = "the source docs/DATA_POOL.md section 6 names";
            to = "its product folder";
            for c = gracefoReading.internal.poolCatalogue()'
                if any(c.testFiles == name)
                    from = c.from;
                    to = "<data folder>/" + c.testFolder;
                    if c.archived
                        to = to + " (inside the day's archive, as downloaded: " + ...
                            strjoin(c.files, ", ") + ")";
                    end
                    break
                end
            end
            if strlength(pool) == 0
                where = "no data folder is set";
            else
                where = "the data folder " + pool + " does not hold it";
            end
            msg = char(name + ": " + where + "; this point is filtered, not failed. " + ...
                "Download from " + from + " into " + to + ", keep the file as " + ...
                "downloaded, and run runTest_gracefoReading(""deep"", 'DataPool', " + ...
                """<data folder>"") (or set the environment variable DATAPOOL).");
        end

        function pool = resolvePool()
            %RESOLVEPOOL  Location of the data pool, or "".
            %
            % The ORDER is gracefoReading.internal.resolvePool's, the one
            % authority for it (docs/DATA_POOL.md section 1): the
            % environment variable DATAPOOL, which runTest_gracefoReading
            % sets from its 'DataPool'. The tests are the one place that
            % reads it; every function below gets the folder by absolute
            % path. The internal resolver is used rather
            % than gracefoReading.dataPool because an unset pool must
            % skip the points, not fail them, and must not warn on every
            % test.
            %
            % OUTPUT
            %   pool - string, 1x1. "" when no candidate is set or the
            %          one that decides names no folder.
            pool = gracefoReading.internal.resolvePool("");
            if strlength(pool) == 0 || ~isfolder(pool)
                pool = "";
            end
        end

        function [f, where] = resolveFixture(name)
            %RESOLVEFIXTURE  Full path of one realdata file in the pool, or "".
            %
            % SINGLE POINT OF ACCESS for where in the pool a realdata
            % file lives. For an archived product (poolCatalogue,
            % archived) the file is a member of that day's archives in
            % <ROOT>/<testFolder>, taken out by gracefoReading.poolFiles
            % (cache below <ROOT>/cache/gracefoReading); a missing
            % archive answers "". For the ITSG kinematic orbit it is
            % <ROOT>/<testFolder>/<name>, tried before <name>.gz (ITSG
            % serves its products gzip-compressed and the readers read
            % .gz directly). Unpacked day folders and the old layouts
            % (RawData/tests/realdata, the pool root) are not read.
            %
            % INPUT
            %   name - string | char, 1x1. Bare file name.
            %
            % OUTPUT
            %   f - string, 1x1. Full path of the file (in the cache for
            %       an archive member), or "".
            %   where - string, 1x1. "archive", "product folder" or "",
            %       for the pool report (tools/reportPool.m).
            f = "";
            where = "";
            pool = testRealDataFull.resolvePool();
            if strlength(pool) == 0
                return
            end
            name = string(name);
            for c = gracefoReading.internal.poolCatalogue()'
                if ~any(c.testFiles == name)
                    continue
                end
                if c.archived
                    day = string(regexp(name, '\d{4}-\d{2}-\d{2}', 'match', 'once'));
                    try
                        hits = gracefoReading.poolFiles(c.id, day, ...
                            'DataPool', pool, 'Pattern', name);
                    catch err
                        if err.identifier ~= "gracefoReading:poolFiles:missingArchive"
                            rethrow(err);     % a corrupt archive is loud
                        end
                        hits = strings(0, 1);
                    end
                    if ~isempty(hits)
                        f = hits(1);
                        where = "archive";
                        return
                    end
                    continue
                end
                for cand = [fullfile(pool, c.testFolder, name), ...
                            fullfile(pool, c.testFolder, name + ".gz")]
                    if isfile(cand)
                        f = string(cand);
                        where = "product folder";
                        return
                    end
                end
            end
        end
    end

    methods (Test)

        function testACT1B(testCase)
            % Representative: testRealData/testACT1B
            f = testCase.requireFile('ACT1B_2020-01-01_C_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);

            testCase.verifyEqual(aux.numRecordsHeader, 86400);
            testCase.verifySize(t, [86400, 2]);
            testCase.verifyEqual(t(1,:),   [58849, 0], 'AbsTol', 1e-9);
            testCase.verifyEqual(t(end,:), [58849, 86399], 'AbsTol', 1e-9);
            testCase.verifyEqual(aux.obsNames, ...
                {'lin_accl_x','lin_accl_y','lin_accl_z', ...
                 'ang_accl_x','ang_accl_y','ang_accl_z', ...
                 'acl_x_res','acl_y_res','acl_z_res'});
            testCase.verifySize(obs, [86400, 9]);
            testCase.verifyEqual(aux.GRACEFO_id(1), 'C');
            testCase.verifyEqual(aux.timeVariable, 'gps_time');
        end


        function testGNV1B(testCase)
            % Representative: testRealData/testGNV1B
            f = testCase.requireFile('GNV1B_2020-01-01_C_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);

            testCase.verifySize(t, [86400, 2]);
            testCase.verifyEqual(numel(aux.obsNames), 12);   % pos/vel + errs
            testCase.verifyEqual(aux.coord_ref(1), 'E');
            % orbit radius sanity: |r| within 6700-7100 km
            r = sqrt(sum(obs(:,1:3).^2, 2));
            testCase.verifyGreaterThan(min(r), 6.7e6);
            testCase.verifyLessThan(max(r), 7.1e6);
        end


        function testSCA1B(testCase)
            % Representative: testRealData/testSCA1B
            f = testCase.requireFile('SCA1B_2020-01-01_C_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);

            testCase.verifySize(t, [86400, 2]);
            testCase.verifyEqual(aux.obsNames, ...
                {'quatangle','quaticoeff','quatjcoeff','quatkcoeff','qual_rss'});
            testCase.verifyEqual(aux.sca_id(1), 23);
            % quaternion norm check on real attitude data
            [ok, stats] = gracefoReading.checkQuaternionNorm(obs, aux, ...
                'Tolerance', 1e-6);
            testCase.verifyTrue(all(ok), sprintf( ...
                'Quaternion norm violations: %d (max dev %.3g)', ...
                stats.numViolations, stats.maxDeviation));
        end


        function testKBR1B(testCase)
            % Representative: testRealData/testKBR1B
            f = testCase.requireFile('KBR1B_2020-01-01_Y_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);

            testCase.verifySize(t, [17280, 2]);   % 5 s sampling
            testCase.verifyEqual(t(end,:), [58849, 86395], 'AbsTol', 1e-9);
            testCase.verifyEqual(numel(aux.obsNames), 14);
            testCase.verifyTrue(any(strcmp(aux.obsNames, 'biased_range')));
            testCase.verifyTrue(any(strcmp(aux.obsNames, 'K_A_SNR')));
        end


        function testLRI1B(testCase)
            % Representative: testRealData/testLRI1B
            f = testCase.requireFile('LRI1B_2020-01-01_Y_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);

            testCase.verifySize(t, [43200, 2]);   % 2 s sampling
            testCase.verifyEqual(numel(aux.obsNames), 14);
            testCase.verifySize(obs, [43200, 14]);
        end


        function testAHK1B(testCase)
            % Representative: testRealData/testAHK1B
            % G-04 / V-13, issue #19. The accelerometer housekeeping
            % product: which columns a record carries is set by
            % prod_flag, and its declared names are not all MATLAB
            % identifiers. The acceptance point is the invariant the
            % reader promises and that failed before 2026-09-22 -
            % every declared variable keeps its own field - rather
            % than one file's particular malformed name.
            f = testCase.requireFile('AHK1B_2020-01-01_C_04.txt');
            ws = warning('off', 'gracefoReading:readL1b:variableNameAdjusted');
            c = onCleanup(@() warning(ws)); %#ok<NASGU>
            [t, obs, aux] = gracefoReading.readL1b(f);
            testCase.verifyGenericInvariants(t, obs, aux, 'AHK1B');

            % Golden numbers, MEASURED on the runner 2026-09-22 (CI runs
            % 35696829972 and 35697358724) and not before: the file is
            % 864 077 records over 36 declared variables, with a
            % 32-character prod_flag of which six bits are set all day
            % (TFEEU_REF, Vp, icu_blk_nr, PPS_source, Sync_Qual,
            % statusflag), giving twelve tokens per record.
            testCase.verifyEqual(aux.numRecordsActual, 864077);
            testCase.verifyEqual(numel(aux.variableNames), 36);
            testCase.verifyTrue(isfield(aux, 'prod_flag'), ...
                'AHK1B is documented (R-2 pp. 31-32) as prod_flag driven.');
            testCase.verifyEqual(size(aux.prod_flag, 2), 32);
            % MEASURED 2026-09-22, CI run 35696829972: real AHK1B is
            % 864 077 records with a THIRTY-TWO character prod_flag,
            % where ACT1B and MAS1B carry eight. This assertion said 8
            % and failed, which is the right outcome for the wrong
            % reason: the width was imported from a sibling product,
            % the one inference resolveTime's rule explicitly forbids
            % ("a property of the file, not of the product family").
            % It is now read off the file, and only the relation
            % between the decoded bits and the raw column is asserted.
            [bits, report] = gracefoReading.decodeQualFlags(aux, 'prod_flag');
            nBits = size(aux.prod_flag, 2);
            testCase.verifySize(bits, [size(t, 1), nBits]);
            testCase.verifyEqual(numel(report.meaning), nBits, ...
                'decodeQualFlags must report one row per bit of the column.');
            testCase.verifyEqual(bits(:, 1), aux.prod_flag(:, end) == '1', ...
                'Bit 0 is the rightmost character of the raw bit string.');
            % The four sensor-unit temperatures, declared exactly as
            % V-13 measured them - the last with a SPACE. This is the
            % real-file evidence for the header-parser half of G-04:
            % under the pattern used until 2026-09-22, "TSU Z-" was not
            % a variable at all.
            declared = string(aux.variableNames);
            for want = ["TSU_Y+", "TSU_Y-", "TSU_Z+", "TSU Z-"]
                testCase.verifyTrue(any(declared == want), sprintf( ...
                    'AHK1B declares %s; the header parser must keep it.', want));
            end

            % And the evidence for the field-name half. makeValidName is
            % not injective, and this one file has THREE colliding pairs:
            % TSU_Y+/TSU_Y-, +15V/-15V and +48V/-48V all collapse under
            % it. Every declared variable must still own a field.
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
            % Representative: testRealData/testLHK1B
            % G-04 / V-14, issue #19. LHK1B is the LRI housekeeping
            % product; V-14 closed on it carrying LRI temperatures and
            % NO solar-array temperature, which is why L-09 takes the
            % thermal-coupling correction from AEI RTC1B instead.
            f = testCase.requireFile('LHK1B_2020-01-01_C_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);
            testCase.verifyGenericInvariants(t, obs, aux, 'LHK1B');

            % Golden numbers, MEASURED on the runner 2026-09-22 (CI run
            % 35697358724). The long format the owner described on issue
            % #19, read off the header: eight columns ending in a
            % free-text name the header itself calls the remaining
            % portion of the record.
            testCase.verifyEqual(aux.numRecordsActual, 1169274);
            testCase.verifyEqual(aux.variableNames, ...
                {'time_intg','time_frac','time_ref','GRACEFO_id', ...
                 'qualflg','sensortype','sensorvalue','sensorname'});
            testCase.verifyEqual(aux.obsNames, {'sensorvalue'});

            % The finding this row exists for: 2 886 of those records
            % carry a SPACE in the sensor name, so the record has nine
            % whitespace-separated tokens where the header declares
            % eight. Until 2026-09-22 the first of them, file line 537,
            % raised columnMismatch and the product could not be read.
            testCase.verifyClass(aux.sensorname, 'cell');
            testCase.verifyEqual(numel(aux.sensorname), 1169274);
            withSpace = contains(string(aux.sensorname), " ");
            testCase.verifyEqual(sum(withSpace), 2886, ...
                'The number of space-bearing sensor names is a golden number.');
            testCase.verifyTrue(any(string(aux.sensorname) == ...
                "fpga_state: science_state"));
            testCase.verifyTrue(any(string(aux.sensorname) == "mode: science"));
        end


        function testACH1B(testCase)
            % Representative: testRealData/testACH1B
            % The full published GRACE D day of the hybrid transplant
            % accelerometer; testRealData reads its first 120 records.
            f = testCase.requireFile('ACH1B_2020-01-01_D_04.txt');
            [t, obs, aux] = gracefoReading.readL1b(f);
            testCase.verifyGenericInvariants(t, obs, aux, 'ACH1B');
            % 1 Hz from midnight with no gap: 86 400 records, measured
            % on the published file (tests/data/realdata/README.md).
            testCase.verifyEqual(aux.numRecordsHeader, 86400);
            testCase.verifySize(t, [86400, 2]);
            testCase.verifyEqual(t(end,:), [58849, 86399], 'AbsTol', 1e-9);
            testCase.verifyEqual(numel(aux.variableNames), 12);
            testCase.verifyEqual(aux.GRACEFO_id(1), 'D');
            % the angular columns are zero over the whole day
            testCase.verifyEqual(obs(:, 4:6), zeros(86400, 3));
        end

        function testDayFile(testCase)
            % Representative: testReadL1bDay/testProductsEqualReadL1b
            % The three day files of the full published day 2020-01-01:
            % every product of C, D and Y in one .mat each, a product in
            % the file equal to readL1b on the archive's member.
            import matlab.unittest.fixtures.TemporaryFolderFixture
            f = testCase.requireFile('ACT1B_2020-01-01_C_04.txt');
            out = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            pool = testRealDataFull.resolvePool();
            must = struct('C', ["ACT1B" "GNV1B" "SCA1B" "THR1B" "MAS1B"], ...
                'D', ["ACT1B" "GNV1B" "SCA1B"], 'Y', ["KBR1B" "LRI1B"]);
            for sat = ["C" "D" "Y"]
                [d, file] = gracefoReading.readL1bDay("2020-01-01", sat, ...
                    'DataPool', pool, 'OutDir', out);
                testCase.verifyTrue(all(ismember(must.(sat), d.meta.products)), ...
                    sat + ": " + strjoin(d.meta.products, ' '));
                testCase.verifyTrue(isfile(file));
                testCase.log(sprintf('%s: %d products, %d skipped, %.1f MB', sat, ...
                    numel(d.meta.products), numel(d.meta.skipped), dir(file).bytes / 1e6));
                again = gracefoReading.readL1bDay("2020-01-01", sat, ...
                    'DataPool', pool, 'OutDir', out);
                testCase.verifyTrue(again.meta.reused);
            end
            [t, obs] = gracefoReading.readL1b(f, 'TimeFormat', "gpsns");
            s = load(fullfile(out, "2020", "gracefoL1b_C_2020-01-01.mat"), "ACT1B");
            testCase.verifyTrue(isequaln(s.ACT1B.time, t));
            testCase.verifyTrue(isequaln(s.ACT1B.obs, obs));
            testCase.verifySize(s.ACT1B.obs, [86400, 9]);
        end

        function testFullDayKinematicJitter(testCase)
            % Representative: testItsgProducts/testExactEpochsOfKinematicAndGriddedProducts
            % Needs the whole published day: the +-291 ns receiver-clock
            % variation does not occur inside the first 60 records.
            % One authority for the pool AND for the layout below it:
            % the fixture sits in its product folder
            % ITSG/operational/GRACEFO-1/kinematicOrbit/2020, kept .gz as
            % served.
            f = testRealDataFull.resolveFixture('GRACEFO-1_kinematicOrbit_2020-01-01.txt');
            testCase.assumeTrue(strlength(f) > 0, ...
                ['GRACEFO-1_kinematicOrbit_2020-01-01.txt[.gz] not found ', ...
                 'in the data pool (docs/DATA_POOL.md section 6); skipped']);
            tns = gracefoReading.readItsgProduct(f, 'TimeFormat', 'gpsns');
            steps = unique(diff(tns));
            testCase.verifyGreaterThan(numel(steps), 1, ...
                'kinematic sampling is documented as not constant');
            testCase.verifyLessThan(max(abs(steps - int64(10) * int64(1e9))), ...
                int64(1000), 'departures from 10 s should be sub-microsecond');
        end
    end
end
