classdef testDownloadItsg < matlab.unittest.TestCase
%TESTDOWNLOADITSG  gracefoReading.downloadItsg against a simulated TU Graz server.
%
%   DESCRIPTION
%     downloadItsg takes its HTTP operations as the 'Transport' option,
%     as downloadL1b does. This suite passes a transport that serves a
%     simulated server held in memory (containers.Map), so no test
%     connects to the network (docsrc/sourceIntegrity.py check 4). The
%     index pages are written in the layout of the real TU Graz server
%     (Apache mod_autoindex, <table> layout, times in Europe/Vienna,
%     sizes rounded as apr_strfsize prints them), and every request is
%     logged, so the tests can state exactly which pages were read and
%     which files were fetched.
%
%     The parser itself is checked on two real index pages of
%     ftp.tugraz.at committed in tests/data/itsg (read 2026-12-05)
%     against the rows the independent Python reference
%     tests/python_reference/isdc_listing.py wrote (*.expected.csv),
%     and against the exact HTTP headers of seven files.
%
%     Run with:
%       results = runtests('testDownloadItsg'); table(results)
%
%   COVERAGE
%     - parseIsdcListing on the <table> layout: real product and year
%       pages equal the Python reference; seven rows agree with their
%       Content-Length and Last-Modified (summer and winter time)
%     - Mode "update" on an empty pool: every listed file of both
%       default satellites lands in
%       <pool>/ITSG/operational/<sat>/kinematicOrbit/<yyyy>/ under its
%       upstream name, byte for byte; report has satellite and product
%       columns; no ".part" is left
%     - "update" again: nothing fetched, all "current"; a reprocessed
%       and a new file: exactly those fetched
%     - Products: only the asked-for product folders are read; the
%       covariance folder's kinematicOrbitCovariance files land in
%       .../covariance/<yyyy>/; files of another satellite or with
%       another name in a folder are not taken
%     - DateRange and DryRun; a year outside the range is not listed
%     - an absent satellite or product raises notOnServer before
%       anything is fetched; bad Satellites/Products/Mode are refused
%     - a short transfer fails, warns downloadFailed, keeps the pool's
%       copy
%     - a downloaded kinematic orbit is found by findItsgFiles and read
%       by readItsgProduct exactly as the original
%
%   ACCURACY AND LIMITATIONS
%     - The real server is not contacted here; the real check of
%       2026-12-05 (index pages and headers) is recorded in HANDOVER.md
%       and frozen in tests/data/itsg.
%
%   EXAMPLE
%     results = runtests('testDownloadItsg');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v4.0.0
%   Created:  2026-12-05
%   Updated:  2026-12-05
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Opus 5.5, 2026-12-05)

    properties (Constant)
        Root = "https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/"
    end

    properties
        pool string
        here string
        pages      % containers.Map url -> html
        files      % containers.Map url -> struct(payload, modified)
        folders    % containers.Map url of a folder -> "" (empty folders too)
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
            testCase.folders = containers.Map('KeyType', 'char', 'ValueType', 'any');
            testCase.log = containers.Map({'list', 'head', 'get'}, ...
                {strings(0, 1), strings(0, 1), strings(0, 1)});
        end
    end

    % ====================================================================
    methods (Access = private)
        function put(testCase, sat, product, name, bytes, modified)
            % One daily file on the simulated server, gzip signature first.
            payload = [uint8([31 139]), uint8(mod(0:bytes-3, 251))];
            testCase.putBytes(sat, product, name, payload, modified);
        end

        function putBytes(testCase, sat, product, name, payload, modified)
            y = string(regexp(name, '\d{4}(?=-\d{2}-\d{2})', 'match', 'once'));
            url = testCase.Root + sat + "/" + product + "/" + y + "/" + name;
            m = testCase.files;
            m(char(url)) = struct('payload', payload, 'modified', localUtc(modified));
            testCase.index();
        end

        function folder(testCase, url)
            % An (empty) folder the server lists, e.g. a product without files.
            f = testCase.folders;
            f(char(url)) = "";
            testCase.index();
        end

        function index(testCase)
            % Rebuild every index page from the files and folders.
            m = testCase.files;
            urls = string(keys(m));
            dirs = string(keys(testCase.folders));
            % every folder on the way from the root to each file
            dirsAll = strings(0, 1);
            for u = [reshape(urls, 1, []), reshape(dirs, 1, [])]
                rest = extractAfter(u, testCase.Root);
                parts = split(rest, "/");
                for k = 1:numel(parts) - 1
                    dirsAll(end+1, 1) = testCase.Root + join(parts(1:k), "/") + "/"; %#ok<AGROW>
                end
            end
            dirsAll = unique([testCase.Root; dirsAll]);
            p = testCase.pages;
            for d = reshape(dirsAll, 1, [])
                rows = strings(0, 1);
                subs = unique(dirsAll(startsWith(dirsAll, d) & dirsAll ~= d));
                subs = subs(~contains(extractAfter(subs, d), "/" + wildcardPattern + "/"));
                for s = reshape(subs, 1, [])
                    rows(end+1, 1) = localRow(extractAfter(s, d), ...
                        datetime(2026, 1, 23, 9, 3, 0, 'TimeZone', 'UTC'), "-"); %#ok<AGROW>
                end
                inHere = sort(urls(startsWith(urls, d) & ~contains(extractAfter(urls, d), "/")));
                for u = reshape(inHere, 1, [])
                    f = m(char(u));
                    rows(end+1, 1) = localRow(extractAfter(u, d), f.modified, ...
                        localApacheSize(numel(f.payload))); %#ok<AGROW>
                end
                if d == testCase.Root
                    rows(end+1, 1) = localRow("README.txt", ...
                        datetime(2026, 9, 13, 5, 39, 0, 'TimeZone', 'UTC'), "8.3K"); %#ok<AGROW>
                end
                p(char(d)) = localPage(d, rows);
            end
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

        function varargout = call(testCase, varargin)
            [varargout{1:max(nargout, 1)}] = gracefoReading.downloadItsg( ...
                'DataPool', testCase.pool, 'Transport', testCase.transport(), ...
                'Verbose', false, varargin{:});
        end

        function g = logged(testCase, what)
            lg = testCase.log;
            g = lg(what);
        end

        function clearLog(testCase)
            lg = testCase.log;
            lg('list') = strings(0, 1);
            lg('head') = strings(0, 1);
            lg('get') = strings(0, 1);
        end

        function p = payload(testCase, url)
            m = testCase.files;
            f = m(char(url));
            p = f.payload;
        end

        function p = local(testCase, sat, product, name)
            y = string(regexp(name, '\d{4}(?=-\d{2}-\d{2})', 'match', 'once'));
            p = string(fullfile(testCase.pool, "ITSG", "operational", sat, product, y, name));
        end

        function seed(testCase)
            % Two satellites, two days in 2020 and one in 2021 of the
            % kinematic orbit; covariance and reduced-dynamic of one day;
            % a README and a file of another satellite among them.
            for s = ["GRACEFO-1", "GRACEFO-2"]
                for d = ["2020-01-01", "2020-01-02", "2021-03-01"]
                    testCase.put(s, "kinematicOrbit", s + "_kinematicOrbit_" + d + ".txt.gz", ...
                        3000 + strlength(s), datetime(2026, 1, 23, 9, 3, 0));
                end
                testCase.put(s, "covariance", s + "_kinematicOrbitCovariance_2020-01-01.txt.gz", ...
                    2500, datetime(2026, 1, 23, 9, 3, 0));
                testCase.put(s, "reducedDynamicOrbit", s + "_reducedDynamicOrbit_2020-01-01.txt.gz", ...
                    1500, datetime(2026, 1, 23, 9, 3, 0));
            end
            % a stray file of the other satellite and a non-product file
            testCase.put("GRACEFO-1", "kinematicOrbit", "GRACEFO-2_kinematicOrbit_2020-01-03.txt.gz", ...
                900, datetime(2026, 1, 23, 9, 3, 0));
            testCase.put("GRACEFO-1", "kinematicOrbit", "notes_2020-01-01.pdf", ...
                900, datetime(2026, 1, 23, 9, 3, 0));
            testCase.put("GRACE-1", "kinematicOrbit", "GRACE-1_kinematicOrbit_2008-01-01.txt.gz", ...
                900, datetime(2026, 1, 23, 9, 3, 0));
        end
    end

    % ====================================================================
    methods (Test, TestTags = {'Unit'})

        function testParserTableLayoutEqualsPythonReference(testCase)
            for f = ["GRACEFO-1_kinematicOrbit_2026_excerpt", "GRACEFO-1_kinematicOrbit_root"]
                html = fileread(fullfile(testCase.here, "data", "itsg", f + ".html"));
                got = gracefoReading.internal.parseIsdcListing(html);
                csv = fullfile(testCase.here, "data", "itsg", f + ".expected.csv");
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

        function testParserTableLayoutAgainstHttpHeaders(testCase)
            % Exact Content-Length and Last-Modified (curl -I, 2026-12-05).
            html = fileread(fullfile(testCase.here, "data", "itsg", ...
                "GRACEFO-1_kinematicOrbit_2026_excerpt.html"));
            e = gracefoReading.internal.parseIsdcListing(html);
            known = {
                "GRACEFO-1_kinematicOrbit_2026-01-01.txt.gz", 376343, datetime(2026, 5, 1, 8, 24, 52)
                "GRACEFO-1_kinematicOrbit_2026-04-01.txt.gz", 370399, datetime(2026, 7, 21, 10, 25, 12)   % summer time
                "GRACEFO-1_kinematicOrbit_2026-07-20.txt.gz", 376229, datetime(2026, 9, 13, 5, 25, 36)
                "GRACEFO-1_kinematicOrbit_2026-09-15.txt.gz", 373341, datetime(2026, 10, 29, 8, 50, 4)    % winter time
                "GRACEFO-1_kinematicOrbit_2026-10-31.txt.gz", 377249, datetime(2026, 12, 3, 12, 39, 23)};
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
            testCase.seed();
            [r, s] = testCase.call();
            testCase.verifyEqual(height(r), 6, 'three days x two satellites, kinematicOrbit only');
            testCase.verifyEqual(r.Properties.VariableNames, {'file', 'url', 'day', ...
                'satellite', 'product', 'remoteModified', 'bytes', 'reason', 'status', 'message'});
            testCase.verifyEqual(r.status, repmat("downloaded", 6, 1));
            testCase.verifyEqual(r.reason, repmat("new", 6, 1));
            testCase.verifyEqual(r.product, repmat("kinematicOrbit", 6, 1));
            testCase.verifyEqual(r.satellite, repmat(["GRACEFO-1"; "GRACEFO-2"], 3, 1), ...
                'sorted by day, then satellite');
            testCase.verifyEqual(s.downloaded, 6);
            testCase.verifyTrue(s.ok);
            for k = 1:height(r)
                name = regexprep(r.url(k), '^.*/', '');
                testCase.verifyEqual(r.file(k), testCase.local(r.satellite(k), "kinematicOrbit", name));
                fid = fopen(r.file(k), 'r');
                got = fread(fid, Inf, '*uint8')';
                fclose(fid);
                testCase.verifyEqual(got, testCase.payload(r.url(k)), 'byte for byte');
            end
            testCase.verifyFalse(any(contains(r.url, "_2020-01-03") | contains(r.url, ".pdf")), ...
                'another satellite''s file and a non-product file are not taken');
            testCase.verifyFalse(any(contains(testCase.logged('list'), ...
                ["covariance", "reducedDynamicOrbit", "GRACE-1/"])), ...
                'folders not asked for are not read');
            part = dir(fullfile(testCase.pool, "cache", "gracefoReading", "download", "*.part"));
            testCase.verifyEmpty(part, 'no .part left');
        end

        function testUpdateAgainAndChangedAndNew(testCase)
            testCase.seed();
            testCase.call();
            testCase.clearLog();
            r = testCase.call();
            testCase.verifyEmpty(testCase.logged('get'), 'nothing fetched');
            testCase.verifyEqual(r.reason, repmat("current", 6, 1));

            reproc = "GRACEFO-2_kinematicOrbit_2020-01-02.txt.gz";
            testCase.put("GRACEFO-2", "kinematicOrbit", reproc, 3009, ...
                datetime('now', 'TimeZone', 'UTC') + days(1));
            added = "GRACEFO-1_kinematicOrbit_2020-01-04.txt.gz";
            testCase.put("GRACEFO-1", "kinematicOrbit", added, 3009, datetime(2026, 2, 1));
            testCase.clearLog();
            r = testCase.call();
            fetched = sort(regexprep(testCase.logged('get'), '^.*/', ''));
            testCase.verifyEqual(fetched, sort([reproc; added]));
            name = regexprep(r.url, '^.*/', '');
            testCase.verifyEqual(r.reason(name == reproc), "changed");
            testCase.verifyEqual(r.reason(name == added), "new");
            testCase.verifyEqual(nnz(r.reason == "current"), 5);
        end

        function testProductsAndCovarianceFolder(testCase)
            testCase.seed();
            r = testCase.call('Satellites', "GRACEFO-2", 'DateRange', "2020-01-01", ...
                'Products', ["covariance", "kinematicOrbit", "reducedDynamicOrbit"]);
            testCase.verifyEqual(r.product, ["covariance"; "kinematicOrbit"; "reducedDynamicOrbit"]);
            testCase.verifyEqual(r.status, repmat("downloaded", 3, 1));
            cov = testCase.local("GRACEFO-2", "covariance", ...
                "GRACEFO-2_kinematicOrbitCovariance_2020-01-01.txt.gz");
            testCase.verifyTrue(isfile(cov), 'covariance files go to the covariance folder');
            testCase.verifyEqual(r.file(1), cov);
            testCase.verifyFalse(any(contains(testCase.logged('list'), "GRACEFO-1/")), ...
                'the other satellite is not read');
        end

        function testDateRangeAndDryRun(testCase)
            testCase.seed();
            r = testCase.call('DateRange', ["2020-01-02" "2020-01-02"], 'DryRun', true);
            testCase.verifyEqual(r.day, repmat(datetime(2020, 1, 2), 2, 1));
            testCase.verifyEqual(r.status, ["planned"; "planned"]);
            testCase.verifyEmpty(testCase.logged('get'), 'DryRun fetches nothing');
            testCase.verifyFalse(isfolder(fullfile(testCase.pool, "ITSG")), 'and writes nothing');
            testCase.verifyFalse(any(contains(testCase.logged('list'), "/2021/")), ...
                'a year outside the range is not listed');
            [r, s] = testCase.call('DateRange', datetime(2021, 3, 1, 12, 0, 0), ...
                'Satellites', "GRACEFO-1");
            testCase.verifyEqual(r.file, testCase.local("GRACEFO-1", "kinematicOrbit", ...
                "GRACEFO-1_kinematicOrbit_2021-03-01.txt.gz"));
            testCase.verifyEqual(s.downloaded, 1);
        end

        function testAbsentSatelliteOrProductIsRefused(testCase)
            testCase.seed();
            testCase.verifyError(@() testCase.call('Satellites', ["GRACEFO-1", "GRACEFO-3"]), ...
                'gracefoReading:downloadItsg:notOnServer');
            testCase.verifyError(@() testCase.call('Satellites', "GRACE-1", ...
                'Products', "attitude"), 'gracefoReading:downloadItsg:notOnServer');
            testCase.verifyEmpty(testCase.logged('get'), 'nothing fetched');
            % a product folder that is there but empty is not an error
            testCase.folder(testCase.Root + "GRACE-1/attitude/");
            r = testCase.call('Satellites', "GRACE-1", 'Products', "attitude");
            testCase.verifyEqual(height(r), 0);
        end

        function testBadInputsAreRefused(testCase)
            testCase.seed();
            testCase.verifyError(@() testCase.call('Satellites', ["GRACEFO-1", "GRACEFO-1"]), ...
                'gracefoReading:downloadItsg:badSatellites');
            testCase.verifyError(@() testCase.call('Satellites', strings(1, 0)), ...
                'gracefoReading:downloadItsg:badSatellites');
            testCase.verifyError(@() testCase.call('Products', ["attitude", "attitude"]), ...
                'gracefoReading:downloadItsg:badProducts');
            testCase.verifyError(@() testCase.call('Products', "neutralDensity"), ?MException);
            testCase.verifyError(@() testCase.call('Mode', "mirror"), ?MException);
            testCase.verifyError(@() testCase.call('DateRange', ["2020-02-01" "2020-01-01"]), ...
                'gracefoReading:downloadItsg:badDateRange');
            testCase.verifyError(@() gracefoReading.downloadItsg('DataPool', ...
                fullfile(testCase.pool, "absent"), 'Transport', testCase.transport(), ...
                'Verbose', false), 'gracefoReading:dataPool:notFolder');
            % 4.0.0: the folder to fill is required and absolute; DATAPOOL
            % names it here and is not read
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture('DATAPOOL', testCase.pool));
            testCase.verifyError(@() gracefoReading.downloadItsg( ...
                'Transport', testCase.transport(), 'Verbose', false), ...
                'gracefoReading:downloadItsg:dataPoolRequired');
            testCase.verifyError(@() gracefoReading.downloadItsg('DataPool', "absent", ...
                'Transport', testCase.transport(), 'Verbose', false), ...
                'gracefoReading:path:notAbsolute');
            t = testCase.transport();
            t.listing = @(url) error('test:offline', 'no route to host');
            testCase.verifyError(@() gracefoReading.downloadItsg('DataPool', testCase.pool, ...
                'Transport', t, 'Verbose', false), 'gracefoReading:downloadItsg:listingFailed');
        end

        function testFailedDownloadKeepsPreviousCopy(testCase)
            testCase.seed();
            testCase.call('Satellites', "GRACEFO-1");
            name = "GRACEFO-1_kinematicOrbit_2020-01-01.txt.gz";
            target = testCase.local("GRACEFO-1", "kinematicOrbit", name);
            fid = fopen(target, 'r'); before = fread(fid, Inf, '*uint8')'; fclose(fid);
            testCase.put("GRACEFO-1", "kinematicOrbit", name, 3009, ...
                datetime('now', 'TimeZone', 'UTC') + days(1));
            t = testCase.transport();
            t.get = @(url, file) localWrite(file, uint8([31 139 1 2 3]));
            [r, s] = testCase.verifyWarning(@() gracefoReading.downloadItsg( ...
                'DataPool', testCase.pool, 'Transport', t, 'Verbose', false, ...
                'Satellites', "GRACEFO-1"), 'gracefoReading:downloadItsg:downloadFailed');
            testCase.verifyEqual(r.status(endsWith(r.file, name)), "failed");
            testCase.verifyFalse(s.ok);
            fid = fopen(target, 'r'); after = fread(fid, Inf, '*uint8')'; fclose(fid);
            testCase.verifyEqual(after, before, 'previous copy kept');
            testCase.verifyEmpty(dir(fullfile(testCase.pool, "cache", "gracefoReading", ...
                "download", "*.part")), 'no .part left');
        end

        function testDownloadedOrbitIsReadAsTheOriginal(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            src = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            name = "GRACEFO-1_kinematicOrbit_2020-01-01.txt";
            orig = fullfile(testCase.here, "realdata", name);
            copyfile(orig, src);
            gz = gzip(fullfile(src, name));
            fid = fopen(gz{1}, 'r');
            bytes = fread(fid, Inf, '*uint8')';
            fclose(fid);
            testCase.putBytes("GRACEFO-1", "kinematicOrbit", name + ".gz", bytes, ...
                datetime(2026, 1, 23, 9, 3, 0));
            testCase.call('Satellites', "GRACEFO-1");
            folder = fullfile(testCase.pool, "ITSG", "operational", "GRACEFO-1", "kinematicOrbit");
            f = gracefoReading.findItsgFiles(folder, "kinematicOrbit");
            testCase.verifyNumElements(f, 1);
            [t1, o1] = gracefoReading.readItsgProduct(f);
            [t0, o0] = gracefoReading.readItsgProduct(orig);
            testCase.verifyEqual(t1, t0);
            testCase.verifyEqual(o1, o0);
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
    s = sprintf('%d', b);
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
end

function r = localRow(name, modifiedUtc, sizeText)
% One <table> row as ftp.tugraz.at writes it (Europe/Vienna time).
t = modifiedUtc;
t.TimeZone = 'Europe/Vienna';
if endsWith(name, "/")
    icon = '<img src="/icons/folder.gif" alt="[DIR]">';
else
    icon = '<img src="/icons/compressed.gif" alt="[   ]">';
end
r = string(sprintf(['<tr><td valign="top">%s</td><td><a href="%s">%s</a></td>', ...
    '<td align="right">%s  </td><td align="right">%s</td><td>&nbsp;</td></tr>'], ...
    icon, name, name, string(t, 'yyyy-MM-dd HH:mm'), sizeText));
end

function h = localPage(url, rows)
title = "Index of " + extractAfter(url, "ftp.tugraz.at");
h = join([ ...
    "<!DOCTYPE HTML PUBLIC ""-//W3C//DTD HTML 4.01//EN"" ""http://www.w3.org/TR/html4/strict.dtd"">"
    "<html><head><title>" + title + "</title></head><body>"
    "<h1>" + title + "</h1>"
    "  <table>"
    "   <tr><th valign=""top""><img src=""/icons/blank.gif"" alt=""[ICO]""></th><th><a href=""?C=N;O=D"">Name</a></th><th><a href=""?C=M;O=A"">Last modified</a></th><th><a href=""?C=S;O=A"">Size</a></th><th><a href=""?C=D;O=A"">Description</a></th></tr>"
    "   <tr><th colspan=""5""><hr></th></tr>"
    "<tr><td valign=""top""><img src=""/icons/back.gif"" alt=""[PARENTDIR]""></td><td><a href=""/pub/ITSG/"">Parent Directory</a></td><td>&nbsp;</td><td align=""right"">  - </td><td>&nbsp;</td></tr>"
    rows(:)
    "   <tr><th colspan=""5""><hr></th></tr>"
    "</table>"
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
