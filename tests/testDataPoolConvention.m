classdef testDataPoolConvention < matlab.unittest.TestCase
%TESTDATAPOOLCONVENTION  docs/DATA_POOL.md agrees with the convention and the code.
%
%   DESCRIPTION
%     docs/DATA_POOL.md carries the astrobayer data-pool convention
%     (sections 1 to 5, the same text in every toolbox repository, as
%     the owner approved it on 2026-11-28) and this toolbox's own
%     section 6. Three things can drift, and each is checked here:
%
%       - sections 1 to 5 against the approved text, by its SHA-256
%         (the approved file lives outside this repository, so the
%         digest is what travels; it was computed from that file and
%         compared with it byte for byte when it was recorded);
%       - section 6's product table against
%         gracefoReading.internal.poolCatalogue, the authority for what
%         setup_gracefoReading prints (folder, source, files, what to do
%         with them, licence);
%       - section 6's test-data table against the catalogue's realdata
%         files (testFiles, testFolder).
%
%     Run with:
%       results = runtests('testDataPoolConvention'); table(results)
%
%   COVERAGE
%     - sections 1 to 5 hash to the approved digest
%     - every catalogue folder and every realdata folder is named in
%       section 6
%     - every product the toolbox documents has a row in table 6.1 that
%       holds its source, each of its file patterns and its licence
%       (and its "then" text, should one ever be non-empty again),
%       exactly as the setup prints them
%     - no product tells the user to unpack, rename, move or delete a
%       download (the revision of 2026-12-01: files stay as downloaded)
%
%   ACCURACY AND LIMITATIONS
%     - A change of the convention is a change of APPROVED_SHA256 here,
%       made in the same commit as the new text, from the new approved
%       file; a failure means the copy and the record disagree, not
%       which one is right.
%     - Line endings are normalised to LF before hashing, so a CRLF
%       checkout passes.
%
%   EXAMPLE
%     results = runtests('testDataPoolConvention');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v4.2.0
%   Created:  2026-11-28
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties (Constant)
        % SHA-256 of sections 1-5 of docs/DATA_POOL.md: the convention's
        % sections 1-5 as revised 2026-12-01 (sections 2-5: every file
        % stays as it was downloaded; AEI LRI1B v54 in its year folders)
        % and amended 2026-12-04 by the owner (HANDOVER O-20: the ACX2
        % set in section 3; four download functions in section 4, with
        % gracefoReading.downloadL1b/downloadL1a), and amended
        % 2026-12-05 by the owner (O-76: gracefoReading.downloadItsg in
        % section 4), and revised 2026-12-11 by the owner's decision
        % (sections 1, 4 and 5: setup_<reponame>.m, runTest_<reponame>.m,
        % absolute paths, nothing looked up; approved by the owner on
        % 2026-12-11 with the pilot pull request of gracefoReading 4.0.0,
        % #68), the same text in every repository that carries it:
        % the lines from "## 1. One root" up to, not including, "## 6.",
        % trailing blank lines dropped, joined by LF, with one final LF.
        APPROVED_SHA256 = "2bc851fc12ad51d49567ef9ed0f78d8d138f9d76c328036329894d09aa2713f7"   % 2026-12-11, 4.1.0: bare file names on the MATLAB path
    end

    properties
        root string
        lines string
    end

    methods (TestClassSetup)
        function readDoc(testCase)
            testCase.root = string(fileparts(fileparts(mfilename('fullpath'))));
            f = fullfile(testCase.root, 'docs', 'DATA_POOL.md');
            testCase.assertTrue(isfile(f), 'docs/DATA_POOL.md is missing');
            txt = strrep(string(fileread(f)), sprintf('\r\n'), newline);
            testCase.lines = split(txt, newline);
        end
    end

    methods (Access = private)
        function s = section(testCase, first, stop)
            i0 = find(startsWith(testCase.lines, first), 1);
            testCase.assertNotEmpty(i0, sprintf('no line "%s..."', first));
            rest = testCase.lines(i0 + 1:end);
            i1 = find(startsWith(rest, stop), 1);
            if isempty(i1)
                body = rest;
            else
                body = rest(1:i1 - 1);
            end
            s = [testCase.lines(i0); body];
            while ~isempty(s) && strlength(strtrim(s(end))) == 0
                s(end) = [];
            end
        end
    end

    methods (Test, TestTags = {'contract'})
        function testSectionsOneToFiveAsApproved(testCase)
            s = testCase.section("## 1. One root", "## 6.");
            bytes = unicode2native(char(strjoin(s, newline) + newline), 'UTF-8');
            md = java.security.MessageDigest.getInstance('SHA-256');
            md.update(typecast(bytes(:), 'int8'));
            got = string(sprintf('%02x', typecast(md.digest(), 'uint8')));
            testCase.verifyEqual(got, testCase.APPROVED_SHA256, ...
                'docs/DATA_POOL.md sections 1-5 differ from the approved convention.');
        end

        function testSectionSixNamesEveryOwnedFolder(testCase)
            six = strjoin(testCase.section("## 6.", "## 7."), newline);
            for c = gracefoReading.internal.poolCatalogue()'
                testCase.verifyTrue(contains(six, "`" + c.folder + "`"), ...
                    sprintf('section 6 does not name %s', c.folder));
            end
        end

        function testSectionSixNamesEveryTestDataFolder(testCase)
            six = strjoin(testCase.section("## 6.", "## 7."), newline);
            for c = gracefoReading.internal.poolCatalogue()'
                if strlength(c.testFolder) == 0
                    continue
                end
                testCase.verifyTrue(contains(six, "`" + c.testFolder + "`"), ...
                    sprintf('section 6 does not name %s (%s)', c.testFolder, c.id));
            end
        end

        function testSectionSixTableIsTheCatalogue(testCase)
            % Table 6.1 has one row per documented product; the row holds
            % what the setup prints. "|" inside a cell is escaped "\|".
            t = testCase.section("### 6.1", "### 6.2");
            rows = replace(t(startsWith(t, "| `")), "\|", "|");
            for c = gracefoReading.internal.poolCatalogue()'
                if c.owner ~= "gracefoReading"
                    continue
                end
                row = rows(startsWith(rows, "| `" + c.folder + "` |"));
                testCase.verifyNumElements(row, 1, ...
                    sprintf('table 6.1 has no single row for %s', c.folder));
                if numel(row) ~= 1, continue; end
                % unpack is "" since 2.2.0 (nothing is unpacked) and the
                % table has no "Then" column; a non-empty one must appear
                wants = ["| " + c.name + " |", "`" + c.from + "`", ...
                        "`" + c.files + "`", "| " + c.licence + " |"];
                if strlength(c.unpack) > 0
                    wants(end+1) = "| " + c.unpack + " |"; %#ok<AGROW>
                end
                for want = wants
                    testCase.verifyTrue(contains(row, want), sprintf( ...
                        '%s: table 6.1 does not hold %s', c.id, want));
                end
            end
            nOwned = sum([gracefoReading.internal.poolCatalogue().owner] == "gracefoReading");
            testCase.verifyNumElements(rows, nOwned, 'one row per documented product');
        end

        function testNoProductAsksToChangeADownload(testCase)
            % docs/DATA_POOL.md section 2 (2026-12-01): the code adapts to
            % the download, the user never unpacks, renames or sorts.
            bad = "unpack|unzip|rename|move |delete|save as|put side by side";
            for c = gracefoReading.internal.poolCatalogue()'
                testCase.verifyEqual(c.unpack, "", sprintf('%s: unpack is set', c.id));
                txt = strjoin([c.name, c.from, c.files, c.licence], " ");
                testCase.verifyEmpty(regexpi(txt, bad, 'once'), ...
                    sprintf('%s asks to change a download: %s', c.id, txt));
            end
            s61 = testCase.section("### 6.1", "### 6.2");
            rows = s61(startsWith(s61, "| `"));
            testCase.verifyEmpty(regexpi(strjoin(rows, newline), bad, 'once'), ...
                'table 6.1 asks to change a download');
        end
    end
end
