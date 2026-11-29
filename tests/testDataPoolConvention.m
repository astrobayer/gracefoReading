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
%         setupGraceFOReading prints (folder, source, files, what to do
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
%       holds its source, each of its file patterns, its "then" text and
%       its licence, exactly as the setup prints them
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
%   Toolbox:  gracefoReading v2.1.0
%   Created:  2026-11-28
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties (Constant)
        % SHA-256 of sections 1-5 of docs/DATA_POOL.md: sections 1-3 as
        % approved 2026-11-28 and amended by the owner 2026-11-29 (the
        % ITSG kinematic orbits and the AEI LRI1B go to gracefoReading,
        % section 3), sections 4 and 5 replaced by the text of
        % toolboxInstaller/PLAN_USER_DATA_LEAN_CI.md section 5 (approved
        % 2026-11-29): the lines from "## 1. One root" up to, not
        % including, "## 6.", trailing blank lines dropped, joined by LF,
        % with one final LF.
        APPROVED_SHA256 = "8cfbf369223f6414f897f80503211dac61c67ce8329ac0f2a879485768292e21"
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
                for want = ["| " + c.name + " |", "`" + c.from + "`", ...
                            "`" + c.files + "`", "| " + c.unpack + " |", ...
                            "| " + c.licence + " |"]
                    testCase.verifyTrue(contains(row, want), sprintf( ...
                        '%s: table 6.1 does not hold %s', c.id, want));
                end
            end
            nOwned = sum([gracefoReading.internal.poolCatalogue().owner] == "gracefoReading");
            testCase.verifyNumElements(rows, nOwned, 'one row per documented product');
        end
    end
end
