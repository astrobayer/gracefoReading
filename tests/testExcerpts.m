classdef testExcerpts < matlab.unittest.TestCase
%TESTEXCERPTS  The committed test excerpts agree with their provenance record.
%
%   DESCRIPTION
%     tests/data/realdata/README.md, section "Excerpts cut by
%     tests/data/make_excerpts.m", is the provenance record of every
%     excerpt the fast tests read (plan of 2026-11-29, D4): file,
%     source below the pool, records kept, cut range, licence, SHA-256
%     of the original and of the excerpt. This suite keeps that record,
%     the cutting script and the committed files in step, and holds the
%     size limits of D4.
%
%     Run with:
%       results = runtests('testExcerpts'); table(results)
%
%   COVERAGE
%     - every row's file is committed and hashes to the recorded SHA-256
%       (of its text with LF line endings)
%     - the cutting script cuts exactly the files of the table
%     - every committed file is at most 1 MB, the excerpts at most
%       5 MB together (D4)
%     - every row names a licence, and every committed data file is
%       read by some test
%
%   ACCURACY AND LIMITATIONS
%     - The SHA-256 of an original is recorded, not re-checked: the
%       originals are in the user's pool, which the fast tier never
%       reads. make_excerpts returns it again on a recut.
%     - "Read by some test" is a text search in tests/*.m for the file
%       name, or for each of its "_"-separated parts and its extension
%       (names composed with sprintf); it proves the name is used, not
%       what is asserted.
%     - MB = 10^6 bytes.
%
%   EXAMPLE
%     results = runtests('testExcerpts');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v6.0.0
%   Created:  2026-11-29
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties (Constant)
        MAX_FILE_BYTES = 1e6        % D4: at most 1 MB per file
        MAX_TOTAL_BYTES = 5e6       % D4: at most 5 MB of new test data
    end

    properties
        here string
        rows table
    end

    methods (TestClassSetup)
        function readRecord(testCase)
            testCase.here = string(fileparts(mfilename('fullpath')));
            txt = strrep(string(fileread(fullfile(testCase.here, 'data', 'realdata', ...
                'README.md'))), sprintf('\r\n'), newline);
            lines = split(txt, newline);
            i0 = find(startsWith(lines, "## Excerpts cut by"), 1);
            testCase.assertNotEmpty(i0, 'README.md has no excerpt section');
            lines = lines(i0 + 1:end);
            lines = lines(1:find(startsWith(lines, "## "), 1) - 1);
            table0 = lines(startsWith(lines, "| `"));
            testCase.assertNotEmpty(table0, 'the excerpt section has no table rows');
            cells = strtrim(split(extractBetween(table0, 2, strlength(table0) - 1), "|", 2));
            if isrow(cells)
                cells = reshape(cells, 1, []);
            end
            strip = @(s) erase(s, "`");
            testCase.rows = table(strip(cells(:, 1)), strip(cells(:, 2)), cells(:, 5), ...
                strip(cells(:, 7)), 'VariableNames', ["file", "source", "licence", "sha256"]);
        end
    end

    methods (Static, Access = private)
        function d = sha256(file)
            % of the text with LF line endings, whatever the checkout did
            txt = strrep(fileread(file), sprintf('\r\n'), newline);
            md = java.security.MessageDigest.getInstance('SHA-256');
            md.update(typecast(unicode2native(txt, 'UTF-8'), 'int8'));
            d = string(sprintf('%02x', typecast(md.digest(), 'uint8')));
        end
    end

    methods (Test, TestTags = {'contract'})
        function testEveryRowIsCommittedWithItsDigest(testCase)
            for k = 1:height(testCase.rows)
                f = fullfile(testCase.here, 'data', 'realdata', testCase.rows.file(k));
                testCase.verifyTrue(isfile(f), sprintf('%s is not committed', f));
                if isfile(f)
                    testCase.verifyEqual(testExcerpts.sha256(f), testCase.rows.sha256(k), ...
                        sprintf('%s differs from its recorded SHA-256', testCase.rows.file(k)));
                end
            end
        end

        function testScriptCutsExactlyTheTable(testCase)
            src = string(fileread(fullfile(testCase.here, 'data', 'make_excerpts.m')));
            all0 = regexp(src, '"([A-Z0-9]+1B_[^"]+\.txt)"', 'tokens');
            cut = unique(string(cellfun(@(c) c{1}, all0, 'UniformOutput', false)));
            testCase.verifyEqual(sort(cut(:)), sort(testCase.rows.file(:)), ...
                'make_excerpts.m and the README table name different files');
        end

        function testEveryRowNamesALicence(testCase)
            testCase.verifyTrue(all(strlength(testCase.rows.licence) > 0));
            testCase.verifyTrue(all(ismember(testCase.rows.licence, ["NASA", "CC BY 3.0"])), ...
                'a licence other than the two read on 2026-11-29 needs a review first');
        end
    end

    methods (Test, TestTags = {'robustness'})
        function testSizeLimits(testCase)
            d = dir(fullfile(testCase.here, 'data', 'realdata'));
            d = d(~[d.isdir]);
            for k = 1:numel(d)
                testCase.verifyLessThanOrEqual(d(k).bytes, testCase.MAX_FILE_BYTES, ...
                    sprintf('%s is larger than 1 MB', d(k).name));
            end
            isExcerpt = ismember(string({d.name}), testCase.rows.file);
            testCase.verifyLessThanOrEqual(sum([d(isExcerpt).bytes]), ...
                testCase.MAX_TOTAL_BYTES, 'the excerpts exceed 5 MB together');
        end

        function testEveryCommittedFileIsRead(testCase)
            d = dir(fullfile(testCase.here, 'data', 'realdata'));
            names = string({d(~[d.isdir]).name});
            names(names == "README.md") = [];
            code = "";
            for f = dir(fullfile(testCase.here, '*.m'))'
                code = code + string(fileread(fullfile(f.folder, f.name)));
            end
            for n = names
                [~, stem, ext] = fileparts(n);
                % a test may compose the name from its "_"-separated parts
                % (testItsgProducts: sprintf('GRACEFO-1_%s_2020-01-01.txt', ...))
                testCase.verifyTrue(contains(code, n) || ...
                    (all(arrayfun(@(p) contains(code, p), split(stem, "_"))) ...
                     && contains(code, ext)), ...
                    sprintf('no test reads tests/data/realdata/%s', n));
            end
        end
    end
end
