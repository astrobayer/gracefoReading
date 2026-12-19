function report = make_excerpts(pool, outDir)
%MAKE_EXCERPTS  Cut the committed test excerpts from the published products.
%
%   SYNTAX
%     report = make_excerpts(pool)
%     report = make_excerpts(pool, outDir)
%
%   DESCRIPTION
%     Writes the Level-1B excerpts the fast tests read (tests/data/realdata)
%     from the full published days in the user's data pool, and returns
%     their provenance: source file, SHA-256 of the original, cut range
%     and SHA-256 of the excerpt. tests/data/realdata/README.md section
%     "Excerpts cut by tests/data/make_excerpts.m" holds the same table,
%     and testExcerpts checks it against the committed files.
%
%     Each excerpt is the YAML header of the original byte for byte,
%     except num_records, which is rewritten to the number of records
%     kept, followed by the first N records of the original unchanged.
%     Upstream names are kept, so the readers are tested as they are.
%     Lines are written with LF endings, as published.
%
%   INPUT
%     pool   - string | char, 1x1
%                Pool root holding the 2020-01-01 archives as downloaded,
%                GRACEFO/L1B/RL04/2020/gracefo_1B_2020-01-01_RL04.ascii.
%                <noLRI|LRI>.tgz; gracefoReading.poolFiles opens them.
%                The AEI v52 excerpt is frozen: v52 is not read from the
%                pool since 2.2.0, so it is not recut.
%     outDir - string | char, 1x1
%                Where to write. Default: tests/data/realdata.
%
%   OUTPUT
%     report - table, [E x 6]
%                file, source (the member's path below the pool's
%                cache: <archive path>/<member>), records (N kept of the
%                total), cut ("1..N"), sha256Original, sha256Excerpt
%                (of the LF text)
%
%   ACCURACY AND LIMITATIONS
%     - Hashing the originals reads them whole (up to ~120 MB each).
%     - Header fields that describe the full day (time_coverage_end and
%       the like) are kept as published; the readers must not depend on
%       them, and keeping them proves they do not.
%
%   ERRORS
%     gracefoReading:make_excerpts:sourceMissing  an original is not in
%                                                 the pool
%     gracefoReading:make_excerpts:noHeaderEnd    an original has no
%                                                 "# End of YAML header"
%
%   EXAMPLE
%     r = make_excerpts("E:\DATAPOOL");
%     disp(r)
%
%   See also testExcerpts, testRealData, testRealDataFull
%
%   Toolbox:  gracefoReading v6.0.1
%   Created:  2026-11-29
%   Updated:  2026-12-01
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    pool (1,1) string
    outDir (1,1) string = fullfile(fileparts(mfilename('fullpath')), 'realdata')
end
pool = gracefoReading.dataPool('DataPool', pool);    % absolute, as poolFiles answers

% name, product whose archives hold it ("" = frozen), records kept, and why
cuts = {
    "ACT1B_2020-01-01_C_04.txt", "GRACEFO-L1B", 120   % 2 min at 1 Hz
    "GNV1B_2020-01-01_C_04.txt", "GRACEFO-L1B", 60    % 1 min at 1 Hz
    "SCA1B_2020-01-01_C_04.txt", "GRACEFO-L1B", 120   % 2 min at 1 Hz
    "KBR1B_2020-01-01_Y_04.txt", "GRACEFO-L1B", 60    % 5 min at 5 s
    "LRI1B_2020-01-01_Y_04.txt", "GRACEFO-L1B", 60    % 2 min at 2 s
    "AHK1B_2020-01-01_C_04.txt", "GRACEFO-L1B", 120   % one prod_flag pattern, 36 variables
    "LHK1B_2020-01-01_C_04.txt", "GRACEFO-L1B", 600   % past record 427, the first space in a name
    "LRI1B_2020-01-01_Y_52.txt", "", 60               % AEI v52, frozen (not read since 2.2.0)
    };

n = size(cuts, 1);
report = table('Size', [n, 6], ...
    'VariableTypes', ["string", "string", "string", "string", "string", "string"], ...
    'VariableNames', ["file", "source", "records", "cut", "sha256Original", "sha256Excerpt"]);
keepRow = true(n, 1);
for k = 1:n
    [name, product, keep] = cuts{k, :};
    if product == ""
        fprintf('%s: frozen, not recut (its release is no longer read from the pool)\n', name);
        keepRow(k) = false;
        continue
    end
    day = string(regexp(name, '\d{4}-\d{2}-\d{2}', 'match', 'once'));
    try
        hit = gracefoReading.poolFiles(product, day, 'DataPool', pool, 'Pattern', name);
    catch err
        if err.identifier ~= "gracefoReading:poolFiles:missingArchive"
            rethrow(err);
        end
        hit = strings(0, 1);
    end
    if isempty(hit)
        error('gracefoReading:make_excerpts:sourceMissing', ...
            '%s is in none of the %s archives of %s below %s.', name, product, day, pool);
    end
    srcFile = hit(1);
    src = extractAfter(srcFile, strlength(fullfile(pool, "cache", "gracefoReading")) + 1);
    txt = strrep(string(fileread(srcFile)), sprintf('\r\n'), newline);
    lines = split(txt, newline);
    if lines(end) == ""
        lines(end) = [];
    end
    iEnd = find(startsWith(lines, "# End of YAML header"), 1);
    if isempty(iEnd)
        error('gracefoReading:make_excerpts:noHeaderEnd', ...
            '%s has no "# End of YAML header" line.', src);
    end
    header = lines(1:iEnd);
    total = numel(lines) - iEnd;
    header = regexprep(header, "^(\s*num_records:\s*)\d+\s*$", "$1" + keep);
    out = strjoin([header; lines(iEnd + 1:iEnd + keep)], newline) + newline;
    fid = fopen(fullfile(outDir, name), 'w', 'n', 'UTF-8');
    fwrite(fid, unicode2native(char(out), 'UTF-8'));
    fclose(fid);
    report(k, :) = {name, src, sprintf("%d of %d", keep, total), ...
        sprintf("1..%d", keep), ...
        gracefoReading.internal.fileDigest(srcFile, "SHA-256"), ...
        localSha(out)};
end
report = report(keepRow, :);
end

function d = localSha(txt)
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(typecast(unicode2native(char(txt), 'UTF-8'), 'int8'));
d = string(sprintf('%02x', typecast(md.digest(), 'uint8')));
end
