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
%         gracefoReading.internal.poolCatalogue, the authority for the
%         folders setupGraceFOReading downloads into;
%       - section 6's test-data table against tests/data/SOURCES.json.
%
%     Run with:
%       results = runtests('testDataPoolConvention'); table(results)
%
%   COVERAGE
%     - sections 1 to 5 hash to the approved digest
%     - every catalogue folder and every SOURCES.json folder is named in
%       section 6
%     - every download of the catalogue's default extent (bulkItems,
%       composed by l1bArchive, itsgKinematicFile, aeiMonth) lands in a
%       folder its entry's pattern describes, and every entry has one
%       size per download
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
%   Toolbox:  gracefoReading v1.6.0
%   Created:  2026-11-28
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties (Constant)
        % SHA-256 of sections 1-5 of toolboxInstaller/DATA_POOL_CONVENTION.md
        % as approved 2026-11-28 and amended by the owner 2026-11-29 (the
        % ITSG kinematic orbits and the AEI fetch go to gracefoReading,
        % section 3): the lines from "## 1. One root" up to, not
        % including, "## 6.", trailing blank lines dropped, joined by LF,
        % with one final LF.
        APPROVED_SHA256 = "fae107ce03a2d2703e55f87c7ebd80f17a589ed6e7b4dfe2f8ba19317fad170e"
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
            s = gracefoReading.internal.readSources(fullfile(testCase.root, ...
                'tests', 'data', 'SOURCES.json'));
            for e = s'
                testCase.verifyTrue(contains(six, "`" + e.folder + "`"), ...
                    sprintf('section 6 does not name %s (%s)', e.folder, e.id));
            end
        end

        function testFetchesComposeTheirFolderPattern(testCase)
            c = gracefoReading.internal.poolCatalogue();
            items = gracefoReading.internal.bulkItems(c);
            for e = c'
                mine = items([items.id] == e.id);
                testCase.verifyNotEmpty(mine, sprintf('%s has no fetch', e.id));
                testCase.verifyEqual(numel(e.MB), numel(mine), e.id);
                % placeholders become plain tokens before escaping, since
                % regexptranslate escapes "<" and ">" (word anchors)
                holders = ["<yyyy-mm-dd>", "<yyyy-mm>", "<yyyy>", "<sat>"];
                tokens = ["QDAYQ", "QMONTHQ", "QYEARQ", "QSATQ"];
                pattern = "^" + replace(regexptranslate('escape', ...
                    replace(e.folder, holders, tokens)), tokens, ...
                    ["\d{4}-\d{2}-\d{2}", "\d{4}-\d{2}", "\d{4}", "GRACE(FO)?-[12]"]) + "$";
                for it = mine'
                    testCase.verifyNotEmpty(regexp(it.folder + "/", pattern, 'once'), ...
                        sprintf('%s: %s is not %s', e.id, it.folder, e.folder));
                end
            end
        end
    end
end
