classdef testZzFollowupProbes < matlab.unittest.TestCase
%TESTZZFOLLOWUPPROBES  Probes of the follow-up to the numerics review (2.5.0).
%
%   DESCRIPTION
%     Temporary probe suite, removed before merge. Fault injection on a
%     temporary copy of the toolbox (34 mutants over the time path, the
%     2.4.0 and the 2.5.0 fixes), run WITH warnings on, so the tests that
%     check warnings take part (the review's run had to exclude 17).
%     Profile of readL1b without the coverage plugin. Digests of the
%     parsed outputs of bundled files, for a comparison on a second
%     machine. Lines start with "FAULT", "PROFILE" or "DIGEST".
%
%     Run with:
%       results = runtests('testZzFollowupProbes'); table(results)
%
%   COVERAGE
%     - fault injection: detection per mutant, the unchanged copy first
%     - readL1b hot spots by self time
%     - SHA-256 of time and observations of six bundled files
%
%   ACCURACY AND LIMITATIONS
%     - Timings are of the machine the suite runs on, printed only.
%
%   EXAMPLE
%     results = runtests('testZzFollowupProbes');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v2.5.0
%   Created:  2026-12-03
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties
        root string
        realDir string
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
            fprintf('PROBE env: MATLAB %s, %s, threads %d\n', version, computer, maxNumCompThreads);
        end
    end

    methods (Static, Access = private)
        function varargout = quiet(fun)
            w = warning('off', 'all');
            c = onCleanup(@() warning(w));
            [varargout{1:nargout}] = fun();
        end

        function h = sha(varargin)
            md = java.security.MessageDigest.getInstance('SHA-256');
            for k = 1:numel(varargin)
                x = varargin{k};
                if isdatetime(x), x = posixtime(x); end
                if isnumeric(x) || islogical(x)
                    b = typecast(double(x(:)), 'uint8');
                    if isa(x, 'int64'), b = typecast(x(:), 'uint8'); end
                    md.update(typecast(b, 'int8'));
                end
            end
            h = lower(string(sprintf('%02x', typecast(md.digest(), 'uint8'))));
        end
    end

    methods (Test)
        function probeDigests(tc)
            files = ["ACT1B_2020-01-01_C_04.txt", "LHK1B_2020-01-01_C_04.txt", ...
                     "SCA1B_2020-01-01_C_04.txt", "MAS1B_2020-01-01_C_04.txt", ...
                     "KBR1B_2008-01-01_X_02.dat", "GRACEFO-1_kinematicOrbit_2020-01-01.txt"];
            for f = files
                p = fullfile(tc.realDir, f);
                if ~isfile(p), fprintf('DIGEST %s absent\n', f); continue; end
                if startsWith(f, "GRACEFO-1")
                    [t, o] = tc.quiet(@() gracefoReading.readItsgProduct(p, 'TimeFormat', 'gpsns'));
                    [tm, ~] = tc.quiet(@() gracefoReading.readItsgProduct(p));
                else
                    [t, o] = tc.quiet(@() gracefoReading.readL1b(p, 'TimeFormat', 'gpsns'));
                    [tm, ~] = tc.quiet(@() gracefoReading.readL1b(p));
                end
                fprintf('DIGEST %s n=%d gpsns %s mjd %s obs %s\n', f, numel(t), ...
                    tc.sha(t), tc.sha(tm), tc.sha(o));
            end
        end

        function probeProfileReadL1b(tc)
            n = 20000;
            f = fullfile(tempdir, 'ACT1B_2020-01-01_C_04_prof.txt');
            fid = fopen(f, 'w');
            fprintf(fid, 'header:\n  dimensions:\n    num_records: %d\n', n);
            fprintf(fid, '  variables:\n    - gps_time:\n        units: second\n');
            fprintf(fid, '    - GRACEFO_id:\n        units: char\n');
            for c = ["lin_accl_x", "lin_accl_y", "lin_accl_z", "ang_accl_x", "ang_accl_y", "ang_accl_z"]
                fprintf(fid, '    - %s:\n        units: m/s2\n', c);
            end
            fprintf(fid, '    - qualflg:\n        comment: column\n# End of YAML header\n');
            fprintf(fid, '%d C %.15e %.15e %.15e %.15e %.15e %.15e 00000000\n', ...
                [631108800 + (0:n-1); randn(6, n) * 1e-7]);
            fclose(fid);
            c = onCleanup(@() delete(f));
            tc.quiet(@() gracefoReading.readL1b(f));
            t0 = tic; tc.quiet(@() gracefoReading.readL1b(f)); wall = toc(t0);
            profile clear; profile on;
            tc.quiet(@() gracefoReading.readL1b(f));
            profile off;
            info = profile('info');
            ft = info.FunctionTable;
            self = arrayfun(@(x) x.TotalTime - sum([x.Children.TotalTime]), ft);
            tot = max([ft.TotalTime]);
            fprintf('PROFILE readL1b %d records x 8 columns: %.3f s wall (%.1f us/record), profiled total %.3f s\n', ...
                n, wall, 1e6 * wall / n, tot);
            [~, o] = sort(self, 'descend');
            for q = reshape(o(1:min(10, numel(o))), 1, [])
                fprintf('PROFILE self %.3f s (%4.1f %%) %s\n', self(q), 100 * self(q) / tot, ft(q).FunctionName);
            end
            % lines of the heaviest toolbox function
            isTb = contains({ft.FileName}, '+gracefoReading');
            selfTb = self; selfTb(~isTb) = -Inf;
            [~, qMax] = max(selfTb);
            ex = ft(qMax).ExecutedLines;
            if ~isempty(ex)
                [~, ol] = sort(ex(:, 3), 'descend');
                for r = ol(1:min(8, numel(ol)))'
                    fprintf('PROFILE line %s:%d %.3f s (%d calls)\n', ft(qMax).FunctionName, ...
                        ex(r, 1), ex(r, 3), ex(r, 2));
                end
            end
            tc.verifyGreaterThan(tot, 0, 'profiler returned no times');
        end

        function probeFaultInjection(tc)
            import matlab.unittest.TestSuite
            import matlab.unittest.TestRunner
            suites = ["testReadL1b", "testClassicProducts", "testRealData", ...
                "testUtilities", "testBatchTools", "testEventLists", "testItsgProducts", ...
                "testItsgBatch", "testDataPool", "testExcerpts", "testTimeAccuracy", ...
                "testDownloadL1"];
            P = '+gracefoReading/';
            I = '+gracefoReading/+internal/';
            M = {
              'F00', '', '', ''
              'F01', [I 'gpsSecondsToMjd.m'], 'noonSec = wholeSec + 43200;', 'noonSec = wholeSec - 43200;'
              'F02', [I 'gpsSecondsToMjd.m'], 'mjdEpoch = 51544;', 'mjdEpoch = 51544.051544;'
              'F03', [I 'gpsSecondsToMjd.m'], '* 1000000000 + int64(round(fracSeconds * 1e9));', '* 1000000000;'
              'F04', [I 'gpsSecondsToMjd.m'], 'daysFull = floor(noonSec / 86400);', 'daysFull = floor(noonSec / 86400) + 1;'
              'F05', [I 'gpsSecondsToMjd.m'], 'secOfDay = (noonSec - daysFull * 86400) + fracSec;', 'secOfDay = (noonSec + fracSec) - daysFull * 86400;'
              'F06', [I 'resolveTime.m'], 'case {''microsecond'',''microseconds''}, s = 1e-6;', 'case {''microsecond'',''microseconds''}, s = 1e-3;'
              'F07', [I 'parseDataSection.m'], 'fracPart = fracScale * data(:, timeColIdx(2));', 'fracPart = data(:, timeColIdx(2));'
              'F08', [I 'parseDataSection.m'], 'gpsSecondsToMjd(intPart, fracPart);', 'gpsSecondsToMjd(fracPart, intPart);'
              'F09', [I 'parseClassicBinary.m'], 'values{iIntg}, values{iFrac} * 1e-6);', 'values{iIntg}, values{iFrac} * 1e-3);'
              'F10', [I 'parseClassicBinary.m'], 'flat = flipud(flat);', 'flat = flat;'
              'F11', [P 'findGaps.m'], 'missing = max(round(durationSec / rate) - 1, 1);', 'missing = max(round(durationSec / rate), 1);'
              'F12', [P 'findGaps.m'], 'gaps = table(idxB(:), idxB(:) + 1, ...', 'gaps = table(idxB(:), idxB(:), ...'
              'F13', [P 'findGaps.m'], 'dt = double(diff(t)) * 1e-9;', 'dt = double(diff(t)) * 1e-6;'
              'F14', [P 'findGaps.m'], 'sec = double(x - d * dayNs) / 1e9;', 'sec = double(x - d * dayNs) / 1e6;'
              'F15', [P 'checkQuaternionNorm.m'], 'dev = sqrt(sum(q.^2, 2)) - 1;', 'dev = sqrt(sum(q(:, 2:4).^2, 2)) - 1;'
              'F16', [P 'checkQuaternionNorm.m'], 'dev = sqrt(sum(q.^2, 2)) - 1;', 'dev = sqrt(sum(q.^2, 2)) - 1.000001;'
              'F17', [P 'decodeQualFlags.m'], 'bits = raw(:, end:-1:1) == ''1'';', 'bits = raw == ''1'';'
              'F18', [P 'writeGroopsInstrument.m'], 'mjdDec = time(:,1) + time(:,2) / 86400;', 'mjdDec = time(:,1) + time(:,2) / 86400.0864;'
              'F19', [I 'formatEpoch.m'], 'time = datetime(2000, 1, 1, 0, 0, 0) ...', 'time = datetime(2000, 1, 1, 12, 0, 0) ...'
              'F20', [P 'readL1b.m'], 'lo = ns(1) - spacing(1);', 'lo = ns(1) + spacing(1);'
              'F21', [P 'readL1b.m'], 'hi = ns(2) + spacing(2);', 'hi = ns(2);'
              'F22', [P 'readL1b.m'], 'ns = nDay * nsDay - noon + int64(round(seconds(tr - day0) * 1e9));', 'ns = nDay * nsDay + noon + int64(round(seconds(tr - day0) * 1e9));'
              'F23', [I 'parseDataSection.m'], 'bad = find(~isfinite(tv), 1);', 'bad = [];'
              'F24', [P 'findGaps.m'], 'bad = find(~isfinite(mjd) | ~isfinite(sec), 1);', 'bad = [];'
              'F25', [P 'findGaps.m'], '    if ~(rate > 0)', '    if false'
              'F26', [P 'readEventList.m'], 'fracSec = str2double("0." + fracDigits);', 'fracSec = str2double(token) - intSec;'
              'F27', [I 'parseGroopsInstrument.m'], 'nsOfDay = a .* int64(864) + idivide(b .* int64(864), int64(1e7), ''round'');', 'nsOfDay = a .* int64(864) + idivide(b .* int64(864), int64(1e7), ''floor'');'
              'F28', [I 'parseGroopsInstrument.m'], 'badLine = find(perLine ~= expectedCols + 1, 1);', 'badLine = [];'
              'F29', [I 'filterAuxRecords.m'], '''cacheHit'', ''variableFieldNames'', ''classicHeaderFields''};', '''cacheHit''};'
              'F30', [I 'isdcDownload.m'], 'if numel(links) > height(lst)', 'if false'
              'F31', [P 'readL1bMulti.m'], 'localAssertSameIdentity(fileNames);', ''
              'F32', [P 'readItsgProductMulti.m'], 'localAssertSame({ref.satellite}, {auxAll{i}.satellite}, ...', 'localAssertSame({ref.product}, {auxAll{i}.product}, ...'
              'F33', [I 'resolveTime.m'], '    if numel(parts) > 2 || any(strlength(parts) == 0)', '    if false'
              'F34', [I 'contentHash.m'], 'md.update(typecast(typecast(uint64(numel(bytes)), ''uint8''), ''int8''));', ''
              };
            oldPath = path;
            cP = onCleanup(@() path(oldPath));
            here = pwd; cD = onCleanup(@() cd(here));
            detected = 0; applied = 0; baseFail = strings(0); missed = strings(0);
            for m = 1:size(M, 1)
                id = M{m, 1};
                tmp = string(tempname);
                mkdir(tmp);
                cT = onCleanup(@() rmdir(tmp, 's'));
                copyfile(fullfile(tc.root, '+gracefoReading'), fullfile(tmp, '+gracefoReading'));
                copyfile(fullfile(tc.root, 'tests'), fullfile(tmp, 'tests'));
                delete(fullfile(tmp, 'tests', 'testZzFollowupProbes.m'));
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
                % warnings stay ON (verifyWarning needs them); evalc only
                % keeps their text out of the log
                res = []; %#ok<NASGU>
                evalc('res = runner.run(suite);');
                failedNames = regexprep(string({res([res.Failed] | [res.Incomplete]).Name}), '^fiF\d\d_', '');
                if id == "F00"
                    baseFail = failedNames;
                    fprintf('FAULT F00 (unchanged copy): %d tests, %d fail on the copy, %.1f s\n', ...
                        numel(res), numel(baseFail), toc(t0));
                    for q = 1:numel(baseFail)
                        fprintf('FAULT F00 excluded: %s\n', baseFail(q));
                    end
                    tc.assertLessThan(numel(baseFail), numel(res) / 2, 'harness: most of the copy fails');
                else
                    failedNames = setdiff(failedNames, baseFail);
                    nFail = numel(failedNames);
                    applied = applied + 1;
                    detected = detected + (nFail > 0);
                    if nFail == 0, missed(end+1) = string(id); end %#ok<AGROW>
                    shown = failedNames(1:min(3, nFail));
                    fprintf('FAULT %s %s | detected %d (%d of %d: %s) %.1f s\n', ...
                        id, M{m, 2}, nFail > 0, nFail, numel(res), strjoin(shown, ', '), toc(t0));
                end
                path(oldPath);
                rehash path;
                clear cT
            end
            fprintf('FAULT summary: %d applied, %d detected, missed: %s\n', applied, detected, strjoin(missed, ' '));
            tc.verifyEqual(detected, applied, 'every mutant detected');
        end
    end
end
