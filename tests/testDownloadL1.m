classdef testDownloadL1 < matlab.unittest.TestCase
%TESTDOWNLOADL1  gracefoReading.downloadL1a / downloadL1b against a simulated ISDC server.
%
%   DESCRIPTION
%     The downloaders take their HTTP operations as the 'Transport'
%     option. This suite passes a transport that serves a simulated
%     server held in memory (containers.Map), so no test connects to the
%     network (docsrc/sourceIntegrity.py check 4). The server's index
%     pages are written in the layout of the real ISDC server (Apache
%     mod_autoindex, times in Europe/Berlin, sizes rounded as
%     apr_strfsize prints them), and every request is logged, so the
%     tests can state exactly which files were fetched.
%
%     The parser itself is checked on two real index pages committed in
%     tests/data/isdc (read 2026-12-02) against the rows the independent
%     Python reference tests/python_reference/isdc_listing.py wrote
%     (*.expected.csv); that script's --check mode compares the parse
%     with exact HTTP headers of five files.
%
%     Run with:
%       results = runtests('testDownloadL1'); table(results)
%
%   COVERAGE
%     - parseIsdcListing: real release and year pages equal the Python
%       reference (names, folders, UTC minute, nominal size, tolerance)
%     - Mode "update" on an empty pool: every listed archive lands in
%       <pool>/GRACEFO/L1B/RL04/<yyyy>/ under its upstream name, byte
%       for byte; nothing else is written there, no ".part" is left
%     - "update" again: nothing fetched, all "current"
%     - "update" after the server changed one file (newer time) and a
%       local copy was truncated: exactly those two fetched, "changed";
%       a file added on the server: fetched, "new"
%     - Mode "all": every archive fetched again, "forced"
%     - DateRange and Sets select; years outside the range are not
%       even listed; DryRun writes and fetches nothing ("planned")
%     - a short or non-gzip download fails, warns downloadFailed, keeps
%       the pool's previous copy and leaves no ".part"
%     - downloadL1a uses the Level-1A folder and URL; error identifiers
%       carry the calling function's name
%     - an index page whose rows cannot be read (date layout changed)
%       raises unparsableListing and fetches nothing
%     - a downloaded archive is read by gracefoReading.poolFiles
%     - summary.ok (2.6.0) is a logical, true for a dry run and a run
%       without failures, false when a row failed
%       (testSummaryOkSaysNoRowFailed)
%
%   ACCURACY AND LIMITATIONS
%     - The real server is not contacted here; the one real download
%       made during development is recorded in HANDOVER.md, not
%       repeated by CI.
%     - The tempdir fallback of the staging folder, and the
%       noWritableFolder error when the fallback cannot be created
%       either (2.6.0), are not exercised (making a folder unwritable is
%       not portable across runners).
%
%   EXAMPLE
%     results = runtests('testDownloadL1');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v4.1.0
%   Created:  2026-12-02
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties (Constant)
        Base1B = "https://isdc-data.gfz.de/grace-fo/Level-1B/JPL/INSTRUMENT/RL04/"
        Base1A = "https://isdc-data.gfz.de/grace-fo/Level-1A/JPL/INSTRUMENT/RL04/"
    end

    properties
        pool string
        here string
        pages      % containers.Map url -> html
        files      % containers.Map url -> struct(payload, modified)
        log        % containers.Map "list"/"head"/"get" -> string [K x 1]
    end

    methods (TestClassSetup)
        function addToPath(testCase)
            testCase.here = string(fileparts(mfilename('fullpath')));
            codeDir = fileparts(testCase.here);
            if ~any(strcmp(strsplit(path, pathsep), codeDir))
                addpath(codeDir);
                testCase.addTeardown(@() rmpath(codeDir));
            end
        end
    end

    methods (TestMethodSetup)
        function makePoolAndServer(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            testCase.pool = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.pages = containers.Map('KeyType', 'char', 'ValueType', 'any');
            testCase.files = containers.Map('KeyType', 'char', 'ValueType', 'any');
            testCase.log = containers.Map({'list', 'head', 'get'}, ...
                {strings(0, 1), strings(0, 1), strings(0, 1)});
        end
    end

    % ====================================================================
    methods (Access = private)
        function put(testCase, base, name, bytes, modified)
            % One archive on the simulated server, gzip signature first.
            y = extractBetween(name, "_1" + ("A" | "B") + "_", "-");
            url = base + y + "/" + name;
            payload = [uint8([31 139]), uint8(mod(0:bytes-3, 251))];
            m = testCase.files;
            m(char(url)) = struct('payload', payload, 'modified', localUtc(modified));
            testCase.index(base);
        end

        function putFile(testCase, base, name, file, modified)
            % A real file (an archive made by tar) on the server.
            y = extractBetween(name, "_1" + ("A" | "B") + "_", "-");
            fid = fopen(file, 'r');
            payload = fread(fid, Inf, '*uint8')';
            fclose(fid);
            m = testCase.files;
            m(char(base + y + "/" + name)) = struct('payload', payload, ...
                'modified', localUtc(modified));
            testCase.index(base);
        end

        function index(testCase, base)
            % Rebuild the release and year pages from the files.
            m = testCase.files;
            p = testCase.pages;
            urls = string(keys(m));
            urls = urls(startsWith(urls, base));
            years = unique(extractBetween(urls, base, "/"));
            rows = strings(0, 1);
            for y = reshape(years, 1, [])
                rows(end+1, 1) = localRow(y + "/", datetime(2025, 1, 22, 'TimeZone', 'UTC'), "-"); %#ok<AGROW>
                inYear = sort(urls(startsWith(urls, base + y + "/")));
                yr = strings(0, 1);
                for u = reshape(inYear, 1, [])
                    f = m(char(u));
                    yr(end+1, 1) = localRow(extractAfter(u, base + y + "/"), ...
                        f.modified, localApacheSize(numel(f.payload))); %#ok<AGROW>
                end
                p(char(base + y + "/")) = localPage(base + y + "/", yr);
            end
            rows(end+1) = localRow("README", datetime(2019, 5, 24, 'TimeZone', 'UTC'), "535");
            p(char(base)) = localPage(base, rows);
        end

        function t = transport(testCase)
            pages = testCase.pages;
            files = testCase.files;
            lg = testCase.log;
            t = struct( ...
                'listing', @(url) localListing(pages, lg, url), ...
                'head', @(url) localHead(files, lg, url), ...
                'get', @(url, file) localGet(files, lg, url, file));
        end

        function varargout = call(testCase, fn, varargin)
            % Call downloadL1a/downloadL1b with the simulated server.
            [varargout{1:max(nargout, 1)}] = fn('DataPool', testCase.pool, ...
                'Transport', testCase.transport(), 'Verbose', false, varargin{:});
        end

        function g = gets(testCase)
            g = testCase.logged('get');
        end

        function g = logged(testCase, what)
            lg = testCase.log;
            g = lg(what);
        end

        function p = payload(testCase, url)
            m = testCase.files;
            f = m(char(url));
            p = f.payload;
        end

        function clearLog(testCase)
            lg = testCase.log;
            lg('list') = strings(0, 1);
            lg('head') = strings(0, 1);
            lg('get') = strings(0, 1);
        end

        function seed2020(testCase)
            % Two days of three sets in 2020, one day in 2021.
            for d = ["2020-01-01", "2020-01-02"]
                testCase.put(testCase.Base1B, "gracefo_1B_" + d + "_RL04.ascii.noLRI.tgz", 5000, datetime(2020, 1, 20, 18, 0, 0));
                testCase.put(testCase.Base1B, "gracefo_1B_" + d + "_RL04.ascii.LRI.tgz", 3641, datetime(2020, 1, 20, 18, 5, 0));
                testCase.put(testCase.Base1B, "gracefo_1B_" + d + "_RL04.ascii.ACX.tgz", 900, datetime(2020, 7, 1, 10, 0, 0));
            end
            testCase.put(testCase.Base1B, "gracefo_1B_2021-03-01_RL04.ascii.noLRI.tgz", 4000, datetime(2021, 3, 20, 12, 0, 0));
        end

        function p = local(testCase, name)
            y = extractBetween(name, "_1" + ("A" | "B") + "_", "-");
            lvl = extractBetween(name, "gracefo_", "_");
            p = string(fullfile(testCase.pool, "GRACEFO", "L" + lvl, "RL04", y, name));
        end
    end

    % ====================================================================
    methods (Test, TestTags = {'Unit'})

        function testParserEqualsPythonReference(testCase)
            for f = ["L1B_RL04_2024_excerpt", "L1B_RL04_root"]
                html = fileread(fullfile(testCase.here, "data", "isdc", f + ".html"));
                got = gracefoReading.internal.parseIsdcListing(html);
                csv = fullfile(testCase.here, "data", "isdc", f + ".expected.csv");
                opts = detectImportOptions(csv, 'Delimiter', ',');
                opts = setvartype(opts, {'name', 'modifiedUtc', 'sizeText'}, 'string');
                opts = setvartype(opts, {'isFolder', 'sizeBytes', 'sizeTolerance'}, 'double');
                ref = readtable(csv, opts);
                testCase.verifyEqual(height(got), height(ref), f + ": rows");
                if height(got) ~= height(ref), continue; end
                testCase.verifyEqual(got.name, string(ref.name), f);
                testCase.verifyEqual(got.isFolder, logical(ref.isFolder), f);
                want = datetime(ref.modifiedUtc, 'InputFormat', 'yyyy-MM-dd''T''HH:mm', ...
                    'TimeZone', 'UTC');
                testCase.verifyEqual(got.modified, want, f + ": UTC minute");
                testCase.verifyEqual(got.sizeText, string(ref.sizeText), f);
                testCase.verifyEqual(got.sizeBytes, ref.sizeBytes, 'AbsTol', 0.05, f);
                testCase.verifyEqual(got.sizeTolerance, ref.sizeTolerance, 'AbsTol', 0.05, f);
            end
        end

        function testParserKnownRowsAgainstHttpHeaders(testCase)
            % Exact Content-Length and Last-Modified (curl -I, 2026-12-02).
            html = fileread(fullfile(testCase.here, "data", "isdc", "L1B_RL04_2024_excerpt.html"));
            e = gracefoReading.internal.parseIsdcListing(html);
            known = {
                "gracefo_1B_2024-01-01_RL04.ascii.ACX2.tgz",  6125132,  datetime(2025, 2, 6, 21, 31, 21)
                "gracefo_1B_2024-01-01_RL04.ascii.LRI.tgz",   3641,     datetime(2024, 1, 25, 17, 38, 22)
                "gracefo_1B_2024-01-01_RL04.ascii.noLRI.tgz", 142435519, datetime(2024, 1, 25, 17, 39, 54)
                "gracefo_1B_2024-05-31_RL04.ascii.ACX.tgz",   6161986,  datetime(2024, 8, 1, 22, 19, 41)   % summer time
                "gracefo_1B_2024-06-01_RL04.ascii.ACX2.tgz",  6156281,  datetime(2024, 9, 5, 17, 29, 3)};
            for k = 1:size(known, 1)
                r = e(e.name == known{k, 1}, :);
                testCase.assertEqual(height(r), 1, known{k, 1});
                testCase.verifyLessThanOrEqual(abs(r.sizeBytes - known{k, 2}), r.sizeTolerance, known{k, 1});
                lm = known{k, 3};
                lm.TimeZone = 'UTC';
                dt = seconds(lm - r.modified);
                testCase.verifyTrue(dt >= 0 && dt < 60, sprintf('%s: %g s', known{k, 1}, dt));
            end
            testCase.verifyFalse(any(e.name == "Parent Directory" | startsWith(e.name, "?")));
        end

        function testUpdateOnEmptyPoolFetchesEverything(testCase)
            testCase.seed2020();
            [r, s] = testCase.call(@gracefoReading.downloadL1b);
            testCase.verifyEqual(height(r), 7);
            testCase.verifyEqual(r.status, repmat("downloaded", 7, 1));
            testCase.verifyEqual(r.reason, repmat("new", 7, 1));
            testCase.verifyEqual(s.downloaded, 7);
            testCase.verifyEqual(s.failed, 0);
            testCase.verifyEqual(r.day, sort(r.day), 'sorted by day');
            for k = 1:height(r)
                testCase.verifyEqual(r.file(k), testCase.local(regexprep(r.url(k), '^.*/', '')), ...
                    'upstream name in its year folder');
                fid = fopen(r.file(k), 'r');
                got = fread(fid, Inf, '*uint8')';
                fclose(fid);
                testCase.verifyEqual(got, testCase.payload(r.url(k)), 'byte for byte');
            end
            y = dir(fullfile(testCase.pool, "GRACEFO", "L1B", "RL04", "2020"));
            testCase.verifyEqual(sort(string({y(~[y.isdir]).name}))', sort(regexprep( ...
                r.url(year(r.day) == 2020), '^.*/', '')), 'nothing else in the product folder');
            part = dir(fullfile(testCase.pool, "cache", "gracefoReading", "download", "*.part"));
            testCase.verifyEmpty(part, 'no .part left');
        end

        function testUpdateAgainFetchesNothing(testCase)
            testCase.seed2020();
            testCase.call(@gracefoReading.downloadL1b);
            testCase.clearLog();
            [r, s] = testCase.call(@gracefoReading.downloadL1b);
            testCase.verifyEmpty(testCase.gets(), 'nothing fetched');
            testCase.verifyEmpty(testCase.logged('head'), 'no HEAD either');
            testCase.verifyEqual(r.reason, repmat("current", 7, 1));
            testCase.verifyEqual(r.status, repmat("skipped", 7, 1));
            testCase.verifyEqual(s.current, 7);
        end

        function testUpdateFetchesChangedAndNewOnly(testCase)
            testCase.seed2020();
            testCase.call(@gracefoReading.downloadL1b);
            % reprocessed on the server (after the local copy was written)
            reproc = "gracefo_1B_2020-01-02_RL04.ascii.LRI.tgz";
            testCase.put(testCase.Base1B, reproc, 3641, datetime('now', 'TimeZone', 'UTC') + days(1));
            % a truncated local copy of another one
            trunc = testCase.local("gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz");
            fid = fopen(trunc, 'w'); fwrite(fid, uint8([31 139 0])); fclose(fid);
            % and a day added on the server
            added = "gracefo_1B_2020-01-03_RL04.ascii.ACX2.tgz";
            testCase.put(testCase.Base1B, added, 1200, datetime(2024, 9, 5, 19, 0, 0));
            testCase.clearLog();

            r = testCase.call(@gracefoReading.downloadL1b);
            fetched = sort(regexprep(testCase.gets(), '^.*/', ''));
            testCase.verifyEqual(fetched, sort([reproc; added; ...
                "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz"]));
            name = regexprep(r.url, '^.*/', '');
            testCase.verifyEqual(r.reason(name == reproc), "changed");
            testCase.verifyEqual(r.reason(endsWith(r.file, "2020-01-01_RL04.ascii.noLRI.tgz")), "changed");
            testCase.verifyEqual(r.reason(name == added), "new");
            testCase.verifyEqual(nnz(r.reason == "current"), 5);
            d = dir(trunc);
            testCase.verifyEqual(d.bytes, 5000, 'the truncated copy was replaced');
        end

        function testModeAllForcesEverything(testCase)
            testCase.seed2020();
            testCase.call(@gracefoReading.downloadL1b, 'DateRange', ["2020-01-01" "2020-01-01"]);
            testCase.clearLog();
            [r, s] = testCase.call(@gracefoReading.downloadL1b, 'Mode', "all");
            testCase.verifyNumElements(testCase.gets(), 7);
            testCase.verifyEqual(nnz(r.reason == "forced"), 3, 'the three present files');
            testCase.verifyEqual(nnz(r.reason == "new"), 4);
            testCase.verifyEqual(s.downloaded, 7);
        end

        function testDateRangeSetsAndDryRun(testCase)
            testCase.seed2020();
            r = testCase.call(@gracefoReading.downloadL1b, 'DateRange', datetime(2020, 1, 2, 15, 0, 0), ...
                'Sets', ["LRI", "ACX"], 'DryRun', true);
            testCase.verifyEqual(r.set, ["ACX"; "LRI"]);
            testCase.verifyEqual(r.day, repmat(datetime(2020, 1, 2), 2, 1));
            testCase.verifyEqual(r.status, ["planned"; "planned"]);
            testCase.verifyEmpty(testCase.gets(), 'DryRun fetches nothing');
            testCase.verifyFalse(isfolder(fullfile(testCase.pool, "GRACEFO")), 'and writes nothing');
            testCase.verifyFalse(any(contains(testCase.logged('list'), "2021/")), ...
                'a year outside the range is not listed');
            r = testCase.call(@gracefoReading.downloadL1b, 'DateRange', ["2021-01-01" "2021-12-31"]);
            testCase.verifyEqual(r.file, testCase.local("gracefo_1B_2021-03-01_RL04.ascii.noLRI.tgz"));
        end

        function testFailedDownloadKeepsPreviousCopy(testCase)
            testCase.seed2020();
            testCase.call(@gracefoReading.downloadL1b);
            name = "gracefo_1B_2020-01-01_RL04.ascii.LRI.tgz";
            before = fileread(testCase.local(name));
            % the server now says "changed", but the transfer comes short
            testCase.put(testCase.Base1B, name, 3641, datetime('now', 'TimeZone', 'UTC') + days(1));
            t = testCase.transport();
            t.get = @(url, file) localWrite(file, uint8([31 139 1 2 3]));
            testCase.verifyWarning(@() gracefoReading.downloadL1b('DataPool', testCase.pool, ...
                'Transport', t, 'Verbose', false), 'gracefoReading:downloadL1b:downloadFailed');
            r = gracefoReading.downloadL1b('DataPool', testCase.pool, 'Transport', t, ...
                'Verbose', false, 'DryRun', true);
            testCase.verifyEqual(r.reason(endsWith(r.file, name)), "changed", 'still to be fetched');
            testCase.verifyEqual(fileread(testCase.local(name)), before, 'previous copy kept');
            testCase.verifyEmpty(dir(fullfile(testCase.pool, "cache", "gracefoReading", ...
                "download", "*.part")), 'no .part left');

            % a body that is no gzip file
            t.get = @(url, file) localWrite(file, uint8(repmat('<html>', 1, 607)));
            t.head = @(url) struct('bytes', 3642, 'modified', datetime('now', 'TimeZone', 'UTC'));
            w = warning('off', 'gracefoReading:downloadL1b:downloadFailed');
            c = onCleanup(@() warning(w));
            r = gracefoReading.downloadL1b('DataPool', testCase.pool, 'Transport', t, ...
                'Verbose', false, 'DateRange', "2020-01-01", 'Sets', "LRI");
            testCase.verifyEqual(r.status, "failed");
            testCase.verifyTrue(contains(r.message, "gzip"), r.message);
            testCase.verifyEqual(fileread(testCase.local(name)), before);
        end

        function testSummaryOkSaysNoRowFailed(testCase)
            testCase.seed2020();
            [~, s] = testCase.call(@gracefoReading.downloadL1b, 'DryRun', true);
            testCase.verifyClass(s.ok, 'logical');
            testCase.verifyTrue(s.ok, 'a dry run fails nothing');
            [~, s] = testCase.call(@gracefoReading.downloadL1b);
            testCase.verifyTrue(s.ok, 'every row downloaded');

            % every transfer now comes short
            t = testCase.transport();
            t.get = @(url, file) localWrite(file, uint8([31 139 1 2 3]));
            w = warning('off', 'gracefoReading:downloadL1b:downloadFailed');
            c = onCleanup(@() warning(w)); %#ok<NASGU>
            [r, s] = gracefoReading.downloadL1b('DataPool', testCase.pool, ...
                'Transport', t, 'Verbose', false, 'Mode', "all");
            testCase.verifyEqual(s.failed, height(r));
            testCase.verifyFalse(s.ok, 'a failed row clears ok');
        end

        function testUnreadableListingIsNotTakenAsEmpty(testCase)
            % A server that changes its date layout would list nothing, and
            % up to 2.4.0 the run reported "nothing to fetch" (2.5.0).
            testCase.seed2020();
            t = testCase.transport();
            orig = t.listing;
            t.listing = @(url) regexprep(orig(url), ...
                '(\d{4})-(\d{2})-(\d{2}) (\d{2}:\d{2})', '$3-Jan-$1 $4');
            testCase.verifyError(@() gracefoReading.downloadL1b('DataPool', testCase.pool, ...
                'Transport', t, 'Verbose', false), ...
                'gracefoReading:downloadL1b:unparsableListing');
            testCase.verifyEmpty(testCase.gets(), 'nothing fetched');
        end

        function testL1aUsesItsOwnFoldersAndIds(testCase)
            testCase.put(testCase.Base1A, "gracefo_1A_2026-06-12_RL04.ascii.ACX2.tgz", 2000, datetime(2026, 7, 1, 12, 0, 0));
            testCase.put(testCase.Base1A, "gracefo_1A_2026-06-12_RL04.ascii.LRI.tgz", 2500, datetime(2026, 7, 1, 12, 0, 0));
            r = testCase.call(@gracefoReading.downloadL1a);
            testCase.verifyEqual(r.status, ["downloaded"; "downloaded"]);
            testCase.verifyTrue(all(isfile(testCase.local(["gracefo_1A_2026-06-12_RL04.ascii.ACX2.tgz"; ...
                "gracefo_1A_2026-06-12_RL04.ascii.LRI.tgz"]))));
            testCase.verifyTrue(all(startsWith(testCase.gets(), testCase.Base1A)));
            testCase.verifyEqual(r.set, ["ACX2"; "LRI"]);

            t = testCase.transport();
            t.listing = @(url) error('test:offline', 'no route to host');
            testCase.verifyError(@() gracefoReading.downloadL1a('DataPool', testCase.pool, ...
                'Transport', t, 'Verbose', false), 'gracefoReading:downloadL1a:listingFailed');
        end

        function testBadInputsAreRefused(testCase)
            testCase.seed2020();
            f = @(varargin) testCase.call(@gracefoReading.downloadL1b, varargin{:});
            testCase.verifyError(@() f('DateRange', ["2020-02-01" "2020-01-01"]), ...
                'gracefoReading:downloadL1b:badDateRange');
            testCase.verifyError(@() f('DateRange', ["2020-01-01" "2020-01-02" "2020-01-03"]), ...
                'gracefoReading:downloadL1b:badDateRange');
            testCase.verifyError(@() f('DateRange', "1 Jan 2020"), ...
                'gracefoReading:downloadL1b:badDateRange');
            % one day as text or char is a valid range
            r = f('DateRange', "2020-01-02", 'DryRun', true);
            testCase.verifyEqual(unique(r.day), datetime(2020, 1, 2));
            r = f('DateRange', '2021-03-01', 'DryRun', true);
            testCase.verifyEqual(r.day, datetime(2021, 3, 1));
            testCase.verifyError(@() f('Sets', ["LRI", "LRI"]), ...
                'gracefoReading:downloadL1b:badSets');
            testCase.verifyError(@() f('Mode', "mirror"), ?MException);
            testCase.verifyError(@() gracefoReading.downloadL1b('DataPool', ...
                fullfile(testCase.pool, "absent"), 'Transport', testCase.transport(), ...
                'Verbose', false), 'gracefoReading:dataPool:notFolder');
            % 4.0.0: the folder to fill is required and absolute; DATAPOOL
            % names it here and is not read
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', testCase.pool));
            testCase.verifyError(@() gracefoReading.downloadL1b( ...
                'Transport', testCase.transport(), 'Verbose', false), ...
                'gracefoReading:downloadL1b:dataPoolRequired');
            testCase.verifyError(@() gracefoReading.downloadL1b('DataPool', "absent", ...
                'Transport', testCase.transport(), 'Verbose', false), ...
                'gracefoReading:path:notAbsolute');
        end

        function testDownloadedArchiveIsReadByPoolFiles(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            src = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            copyfile(fullfile(testCase.here, "realdata", "ACT1B_2020-01-01_C_04.txt"), src);
            a = fullfile(src, "day.tgz");
            tar(a, {'ACT1B_2020-01-01_C_04.txt'}, src);
            testCase.putFile(testCase.Base1B, "gracefo_1B_2020-01-01_RL04.ascii.noLRI.tgz", ...
                a, datetime(2020, 1, 20, 18, 0, 0));
            testCase.call(@gracefoReading.downloadL1b);
            f = gracefoReading.poolFiles("GRACEFO-L1B", "2020-01-01", 'DataPool', testCase.pool, ...
                'Pattern', "ACT1B_*");
            testCase.verifyNumElements(f, 1);
            [t, ~, aux] = gracefoReading.readL1b(f);
            testCase.verifySize(t, [120, 2]);
            testCase.verifyEqual(aux.product, 'ACT1B');
        end
    end
end

% ========================================================================
function t = localUtc(t)
if isempty(t.TimeZone)
    t.TimeZone = 'UTC';
end
t.TimeZone = 'UTC';
end

function s = localApacheSize(b)
% apr_strfsize, as the server prints it.
if b < 973
    s = sprintf('%3d', b);
    return
end
u = 'KMGT';
k = 0;
v = b;
while v >= 973 && k < 4
    v = v / 1024;
    k = k + 1;
end
if v < 9.95
    s = sprintf('%.1f%c', v, u(k));
else
    s = sprintf('%.0f%c', v, u(k));
end
s = strtrim(s);
end

function r = localRow(name, modifiedUtc, sizeText)
t = modifiedUtc;
t.TimeZone = 'Europe/Berlin';
r = sprintf('<img src="/icons/compressed.gif" alt="[   ]"> <a href="%s">%s</a>   %s  %s  ', ...
    name, name, string(t, 'yyyy-MM-dd HH:mm'), sizeText);
r = string(r);
end

function h = localPage(url, rows)
title = "Index of " + extractAfter(url, "isdc-data.gfz.de");
h = join([ ...
    "<!DOCTYPE HTML PUBLIC ""-//W3C//DTD HTML 3.2 Final//EN"">"
    "<html><head><title>" + title + "</title></head><body>"
    "<h1>" + title + "</h1>"
    "<pre><img src=""/icons/blank.gif"" alt=""Icon ""> <a href=""?C=N;O=D"">Name</a>  <a href=""?C=M;O=A"">Last modified</a>  <a href=""?C=S;O=A"">Size</a><hr><img src=""/icons/back.gif"" alt=""[PARENTDIR]""> <a href=""/grace-fo/"">Parent Directory</a>     -"
    rows(:)
    "<hr></pre>"
    "</body></html>"], newline);
h = char(h);
end

function html = localListing(pages, lg, url)
lg('list') = [lg('list'); string(url)];
if ~isKey(pages, char(url))
    error('test:notFound', '404 Not Found: %s', url);
end
html = pages(char(url));
end

function h = localHead(files, lg, url)
lg('head') = [lg('head'); string(url)];
f = files(char(url));
h = struct('bytes', numel(f.payload), 'modified', f.modified);
end

function localGet(files, lg, url, file)
lg('get') = [lg('get'); string(url)];
f = files(char(url));
localWrite(file, f.payload);
end

function localWrite(file, bytes)
fid = fopen(file, 'w');
fwrite(fid, bytes, 'uint8');
fclose(fid);
end
