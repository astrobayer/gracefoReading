function [report, summary] = isdcDownload(product, caller, options)
%ISDCDOWNLOAD  Mirror the ISDC archives of a GRACE-FO Level-1 product into the pool.
%
%   SYNTAX
%     [report, summary] = gracefoReading.internal.isdcDownload(product, caller, options)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for downloading from the ISDC server
%     (https://isdc-data.gfz.de/) over HTTPS; gracefoReading.downloadL1a
%     and gracefoReading.downloadL1b are its two public faces. Where to
%     read and where to write come from the catalogue
%     (gracefoReading.internal.poolCatalogue): the entry's "from" without
%     its "<yyyy>/" is the server folder of the release, and its
%     "folder" is the folder below the pool, so a file lands exactly
%     where gracefoReading.poolFiles looks for it and where a download
%     by hand would put it (docs/DATA_POOL.md section 2: upstream name,
%     archive kept as it is).
%
%     Which files exist is read from the server's directory index, not
%     composed: the release folder lists the year folders, each year
%     folder lists its archives (gracefo_1<A|B>_<yyyy-mm-dd>_RL04.ascii.
%     <set>.tgz). The sets are taken as listed (measured 2026-12-02:
%     Level-1B noLRI, LRI, ACX up to 2024-05-31 and ACX2 from
%     2024-01-01; Level-1A noLRI, LRI and ACX2 from 2026-06-12).
%
%     Mode "all" downloads every listed archive of the range and
%     replaces the copy in the pool. Mode "update" downloads only what
%     is new or changed: an archive is CURRENT, and skipped, when the
%     pool holds a file of that name whose size agrees with the size
%     the index prints (within its rounding, see parseIsdcListing) and
%     whose modification time is not older than the index's time minus
%     60 s. Otherwise it is NEW (absent) or CHANGED (other size, or
%     modified on the server after the local copy was written) and is
%     downloaded again.
%
%     Every download goes first to
%     <pool>/cache/gracefoReading/download/<name>.part (below tempdir
%     where the pool's cache cannot be written), is checked, and only
%     then moved into the product folder. The checks: the byte count
%     equals the Content-Length of a HEAD request made just before, and
%     the file starts with the gzip signature 1F 8B. A file that fails
%     is deleted, the copy already in the pool (if any) stays, and the
%     row is reported as failed; the remaining files continue.
%     Internal function - the public interfaces are
%     gracefoReading.downloadL1a and gracefoReading.downloadL1b.
%
%   INPUT
%     product - string, 1x1
%                Catalogue id, "GRACEFO-L1A" | "GRACEFO-L1B".
%                Required, positional.
%     caller - string, 1x1
%                Public function name, used in error and warning
%                identifiers gracefoReading:<caller>:<id>.
%                Required, positional.
%     options - struct, 1x1
%                The public function's name-value options, fields Mode,
%                DateRange, Sets, DataPool, DryRun, Transport, Timeout,
%                Verbose (see gracefoReading.downloadL1b).
%                Required, positional.
%
%   OUTPUT
%     report - table, [F x 9]
%                One row per listed archive of the range (and sets),
%                sorted by day and set, variables:
%                  file      string, absolute path in the pool
%                  url       string
%                  day       datetime, the day in the name
%                  set       string, "noLRI" | "LRI" | "ACX" | "ACX2" | ...
%                  remoteModified  datetime UTC, from the index
%                  bytes     double, Content-Length for a downloaded row,
%                            otherwise the index's rounded size (e.g.
%                            "136M" = 142606336)
%                  reason    string, "new" | "changed" | "current" |
%                            "forced" (Mode "all" on a present file)
%                  status    string, "downloaded" | "skipped" |
%                            "planned" (DryRun) | "failed"; lowercase,
%                            because it names the action taken (the
%                            verdicts of verifyDataPool are UPPERCASE)
%                  message   string, why a row failed, else ""
%     summary - struct, 1x1
%                Fields listed, new, changed, current, forced,
%                downloaded, failed (counts), bytesDownloaded (double),
%                pool (string), seconds (double, wall time), ok
%                (logical, true when no row failed; since 2.6.0).
%
%   ACCURACY AND LIMITATIONS
%     - The update test uses the index's minute-resolution time and
%       rounded size; it does not download or hash anything. A file
%       replaced on the server by one of the same rounded size within
%       the same minute is not seen as changed (Mode "all" then
%       forces it). gracefoReading.verifyDataPool checks the members
%       against the checksum list inside each archive.
%     - A local copy written later than the server's time and with the
%       right size counts as current, whoever wrote it (wget -N, a
%       browser, a copy from a colleague).
%     - Files are fetched one after the other; an interrupted transfer
%       starts again (the HTTP client used cannot resume).
%     - Archives in the pool that the server no longer lists are left
%       alone and not reported.
%
%   ERRORS
%     gracefoReading:<caller>:listingFailed  an index page could not be
%                                            read
%     gracefoReading:<caller>:unparsableListing  an index page links
%                                            entries it cannot read
%     gracefoReading:<caller>:noListing      an index page holds no
%                                            entries
%     gracefoReading:<caller>:badDateRange   DateRange is not one or two
%                                            days, or ends before it
%                                            starts
%     gracefoReading:<caller>:badSets        Sets names a set twice or
%                                            is empty text
%     gracefoReading:<caller>:noWritableFolder  neither the pool's cache
%                                            nor tempdir can hold the
%                                            staging folder (since 2.6.0)
%
%   WARNINGS
%     gracefoReading:<caller>:downloadFailed  at least one file
%                                            failed (listed in report)
%
%   EXAMPLE
%     % internal use only; called by gracefoReading.downloadL1b:
%     o = struct('Mode', "update", 'DateRange', [], 'Sets', strings(1,0), ...
%         'DataPool', "", 'DryRun', true, 'Transport', [], 'Timeout', 600, ...
%         'Verbose', true);
%     r = gracefoReading.internal.isdcDownload("GRACEFO-L1B", "downloadL1b", o);
%
%   See also gracefoReading.downloadL1a, gracefoReading.downloadL1b,
%            gracefoReading.internal.parseIsdcListing,
%            gracefoReading.internal.isdcTransport,
%            gracefoReading.poolFiles, gracefoReading.verifyDataPool
%
%   Toolbox:  gracefoReading v2.6.0
%   Created:  2026-12-02
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    product (1,1) string {mustBeMember(product, ["GRACEFO-L1A", "GRACEFO-L1B"])}
    caller (1,1) string
    options (1,1) struct
end

clock0 = tic;
id = @(s) "gracefoReading:" + caller + ":" + s;

[first, last, sets, transport] = localCheckOptions(options, id);

pool = gracefoReading.dataPool('DataPool', options.DataPool);
c = gracefoReading.internal.poolCatalogue();
e = c([c.id] == product);
base = extractBefore(e.from, "<yyyy>/");
level = extractAfter(product, "GRACEFO-L");
% the release as the catalogue's folder names it ("GRACEFO/L1B/RL04/<yyyy>/")
releaseTag = string(regexp(e.folder, "RL\d+", 'match', 'once'));
namePattern = "^gracefo_" + level + "_(\d{4}-\d{2}-\d{2})_" + releaseTag + ...
    "\.ascii\.([A-Za-z0-9]+)\.tgz$";

listed = localListServer(transport, base, namePattern, pool, e, first, last, sets, id);
[report, reason, fetch] = localPlan(listed, options.Mode);
if options.Verbose
    localPrintPlan(caller, base, options, first, last, listed, fetch);
end
report = localFetchAll(report, listed, reason, fetch, transport, pool, options, id);
summary = localSummary(report, reason, fetch, pool, clock0, caller, options, id);
end

% ========================================================================
function [first, last, sets, transport] = localCheckOptions(options, id)
% DateRange as [first, last], Sets checked, the transport to use.
[first, last] = localRange(options.DateRange, id);
sets = string(options.Sets);
if any(strlength(sets) == 0) || numel(unique(sets)) ~= numel(sets)
    error(id("badSets"), 'Sets must name each set once, e.g. ["noLRI", "LRI"].');
end
transport = options.Transport;
if isempty(transport)
    transport = gracefoReading.internal.isdcTransport(options.Timeout);
end
end

function listed = localListServer(transport, base, namePattern, pool, e, first, last, ...
        sets, id)
% The archives the server lists for the range and sets, sorted by day
% and set, with their url and the pool folder they go to.
top = localListing(transport, base, id);
years = top.name(top.isFolder & ~cellfun(@isempty, regexp(cellstr(top.name), '^\d{4}$', 'once')));
years = sort(str2double(years));
years = years(years >= year(first) & years <= year(last));

rows = cell(numel(years), 1);
for k = 1:numel(years)
    url = base + string(years(k)) + "/";
    lst = localListing(transport, url, id, true);
    lst = lst(~lst.isFolder, :);
    tok = regexp(cellstr(lst.name), char(namePattern), 'tokens', 'once');
    isArchive = ~cellfun(@isempty, tok);
    lst = lst(isArchive, :);
    if isempty(lst)
        continue
    end
    tok = string(vertcat(tok{isArchive}));
    lst.day = datetime(tok(:, 1), 'InputFormat', 'yyyy-MM-dd');
    lst.set = tok(:, 2);
    lst.url = url + lst.name;
    lst.folder = repmat(pool + filesep + replace(strip(replace(e.folder, ...
        "<yyyy>", string(years(k))), 'right', '/'), "/", filesep), height(lst), 1);
    rows{k} = lst;
end
listed = vertcat(rows{:});
if isempty(listed)
    listed = gracefoReading.internal.parseIsdcListing("");
    listed.day = datetime.empty(0, 1);
    listed.set = strings(0, 1);
    listed.url = strings(0, 1);
    listed.folder = strings(0, 1);
end
keep = listed.day >= first & listed.day <= last;
if ~isempty(sets)
    keep = keep & ismember(listed.set, sets);
end
listed = sortrows(listed(keep, :), {'day', 'set'});
end

function [report, reason, fetch] = localPlan(listed, mode)
% The reason per listed archive, which to fetch, and the report with
% every row "skipped" so far.
n = height(listed);
file = listed.folder + filesep + listed.name;
reason = strings(n, 1);
for k = 1:n
    reason(k) = localReason(file(k), listed(k, :), mode);
end
fetch = reason ~= "current";

report = table(file, listed.url, listed.day, listed.set, listed.modified, ...
    listed.sizeBytes, reason, repmat("skipped", n, 1), strings(n, 1), ...
    'VariableNames', ["file", "url", "day", "set", "remoteModified", ...
    "bytes", "reason", "status", "message"]);
end

function localPrintPlan(caller, base, options, first, last, listed, fetch)
% The plan line: archives listed, to download, volume.
n = height(listed);
if isempty(options.DateRange)
    span = "all days";
else
    span = string(first, 'yyyy-MM-dd') + " to " + string(last, 'yyyy-MM-dd');
end
fprintf(['%s: %d archive(s) listed on %s (%s, Mode "%s"); ', ...
    '%d to download (~%s), %d current.\n'], ...
    caller, n, base, span, options.Mode, nnz(fetch), ...
    localFormatBytes(sum(listed.sizeBytes(fetch))), nnz(~fetch));
end

function report = localFetchAll(report, listed, reason, fetch, transport, pool, ...
        options, id)
% Download the rows to fetch ("planned" under DryRun), one line each
% when Verbose.
file = report.file;
if options.DryRun
    report.status(fetch) = "planned";
else
    idx = find(fetch);
    if ~isempty(idx)
        staging = localStaging(pool, id);
    end
    for j = 1:numel(idx)
        k = idx(j);
        if options.Verbose
            fprintf('  [%d/%d] %s (%s, %s) ... ', j, numel(idx), listed.name(k), ...
                reason(k), listed.sizeText(k));
        end
        [fetched, bytes, msg] = localFetch(transport, report.url(k), file(k), ...
            fullfile(staging, listed.name(k) + ".part"));
        if fetched
            report.status(k) = "downloaded";
            report.bytes(k) = bytes;
        else
            report.status(k) = "failed";
            report.message(k) = msg;
        end
        if options.Verbose
            if fetched, fprintf('ok\n'); else, fprintf('FAILED: %s\n', msg); end
        end
    end
end
end

function summary = localSummary(report, reason, fetch, pool, clock0, caller, options, id)
% The counts, the downloadFailed warning and the closing line.
n = height(report);
failed = report.status == "failed";
summary = struct('listed', n, 'new', nnz(reason == "new"), ...
    'changed', nnz(reason == "changed"), 'current', nnz(reason == "current"), ...
    'forced', nnz(reason == "forced"), ...
    'downloaded', nnz(report.status == "downloaded"), 'failed', nnz(failed), ...
    'bytesDownloaded', sum(report.bytes(report.status == "downloaded")), ...
    'pool', pool, 'seconds', toc(clock0), 'ok', ~any(failed));
if any(failed)
    warning(id("downloadFailed"), ...
        '%d of %d download(s) failed; the pool keeps its previous copy of each:\n  %s', ...
        nnz(failed), nnz(fetch), strjoin(report.file(failed) + ": " + ...
        report.message(failed), newline + "  "));
end
if options.Verbose && ~options.DryRun
    fprintf('%s: %d downloaded (%s), %d failed, %d current, in %.0f s.\n', caller, ...
        summary.downloaded, localFormatBytes(summary.bytesDownloaded), summary.failed, ...
        summary.current, summary.seconds);
end
end

% ========================================================================
function [first, last] = localRange(range, id)
% DateRange: [] (everything), one day or [first last].
if isempty(range)
    first = datetime(1900, 1, 1);
    last = datetime(9999, 12, 31);
    return
end
try
    if isdatetime(range)
        d = dateshift(range(:), 'start', 'day');
        d.TimeZone = '';
    else
        txt = string(range);
        assert(all(~cellfun(@isempty, regexp(cellstr(txt(:)), '^\d{4}-\d{2}-\d{2}$', 'once'))));
        d = datetime(txt(:), 'InputFormat', 'yyyy-MM-dd');
    end
    assert(any(numel(d) == [1 2]) && ~any(isnat(d)));
catch
    error(id("badDateRange"), ['DateRange must be [] or one or two days, ', ...
        'as datetime or "yyyy-mm-dd" text.']);
end
first = d(1);
last = d(end);
if last < first
    error(id("badDateRange"), 'DateRange ends (%s) before it starts (%s).', ...
        string(last, 'yyyy-MM-dd'), string(first, 'yyyy-MM-dd'));
end
end

function lst = localListing(transport, url, id, allowEmpty)
% One index page, parsed.
if nargin < 4
    allowEmpty = false;
end
try
    html = transport.listing(url);
catch err
    error(id("listingFailed"), 'The index %s could not be read: %s', url, err.message);
end
lst = gracefoReading.internal.parseIsdcListing(html);
if isempty(lst) && ~allowEmpty && ~contains(string(html), "Index of")
    error(id("noListing"), 'The page %s holds no directory index.', url);
end
% Every entry link must have become a row. A server that changes its date
% or size layout would otherwise list nothing and the run would report
% "nothing to fetch" (no query links, no parent, no absolute paths).
links = regexp(string(html), '<a href="(?![?/]|\.\./)[^"]+">', 'match');
if numel(links) > height(lst)
    error(id("unparsableListing"), ...
        ['The index %s links %d entries, of which %d could be read (date ', ...
         'and size layout "yyyy-MM-dd HH:mm  <size>"). Refusing to treat ', ...
         'the rest as absent.'], url, numel(links), height(lst));
end
end

function r = localReason(file, row, mode)
% new | changed | current | forced, for one listed archive.
if ~isfile(file)
    r = "new";
    return
end
if mode == "all"
    r = "forced";
    return
end
d = dir(file);
if abs(d.bytes - row.sizeBytes) > row.sizeTolerance
    r = "changed";
    return
end
local = datetime(d.datenum, 'ConvertFrom', 'datenum', 'TimeZone', 'local');
local.TimeZone = 'UTC';
if local < row.modified - seconds(60)
    r = "changed";
else
    r = "current";
end
end

function folder = localStaging(pool, id)
% <pool>/cache/gracefoReading/download, else below tempdir.
folder = fullfile(pool, "cache", "gracefoReading", "download");
[made, ~] = mkdir(folder);
if made
    probe = fullfile(folder, ".write-probe");
    fid = fopen(probe, 'w');
    if fid > 0
        fclose(fid);
        delete(probe);
        return
    end
end
poolCache = folder;
folder = fullfile(tempdir, "astrobayer-cache", "gracefoReading", "download");
[made, why] = mkdir(folder);
if ~made
    error(id("noWritableFolder"), ...
        ['No staging folder for the downloads can be written: %s is not ', ...
         'writable and %s cannot be created (%s).'], poolCache, folder, why);
end
end

function [ok, bytes, msg] = localFetch(transport, url, target, part)
% HEAD, GET into the staging file, check, move into the product folder.
ok = false;
bytes = NaN;
msg = "";
cleaner = onCleanup(@() localDelete(part));
try
    h = transport.head(url);
    if isfile(part)
        delete(part);
    end
    transport.get(url, part);
    d = dir(part);
    if isempty(d)
        msg = "no file was written";
        return
    end
    if d.bytes ~= h.bytes
        msg = sprintf("incomplete: %d of %d bytes", d.bytes, h.bytes);
        return
    end
    fid = fopen(part, 'r');
    magic = fread(fid, 2, '*uint8');
    fclose(fid);
    if numel(magic) < 2 || magic(1) ~= 0x1F || magic(2) ~= 0x8B
        msg = "not a gzip file (no 1F 8B signature)";
        return
    end
    folder = fileparts(target);
    if ~isfolder(folder)
        mkdir(folder);
    end
    [moved, why] = movefile(part, target, 'f');
    if ~moved
        msg = "could not move into the pool: " + why;
        return
    end
    ok = true;
    bytes = h.bytes;
catch err
    msg = string(err.message);
end
end

function localDelete(f)
if isfile(f)
    delete(f);
end
end

function s = localFormatBytes(b)
% Human-readable byte count.
u = ["B", "KB", "MB", "GB", "TB"];
k = 1;
while b >= 1024 && k < numel(u)
    b = b / 1024;
    k = k + 1;
end
s = sprintf('%.1f %s', b, u(k));
end
