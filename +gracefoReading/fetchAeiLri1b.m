function report = fetchAeiLri1b(months, options)
%FETCHAEILRI1B  Download months of the AEI alternative LRI1B v52 into the data pool.
%
%   SYNTAX
%     report = gracefoReading.fetchAeiLri1b(months)
%     report = gracefoReading.fetchAeiLri1b(months, Name, Value)
%
%   DESCRIPTION
%     gracefoReading owns the AEI LRI1B v52 folders of the data pool
%     (docs/DATA_POOL.md sections 3 and 6), and this is their fetch
%     function. AEI-LRI1B v52 is the alternative GRACE-FO laser-ranging
%     product of the Albert Einstein Institute (Misfeldt et al. 2023,
%     Remote Sensing 15:570), published by Leibniz University Hannover
%     at https://data.uni-hannover.de/dataset/aei-lri1b-v52 under
%     CC BY 3.0.
%
%     The data are served as one zip file per calendar quarter (312 MB
%     for 2020 Q1) whose download URL carries an opaque resource
%     identifier, so the function first reads the dataset's CKAN listing
%     (api/3/action/package_show), finds the resource of each quarter
%     asked for by its name, AEI-LRI1B_v52_<yyyy>_q<n>.zip, and then:
%
%       - downloads the quarter once, checks its size against the
%         listing (the publisher states no checksum) and its SHA-256
%         when 'Digests' records one;
%       - unpacks the monthly archive AEI-LRI1B_v52_<yyyy-mm>.tgz of
%         each month asked for into
%           <pool>/GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/
%         with a SHA256SUMS_AEI-LRI1B_v52_<yyyy-mm>.txt manifest of the
%         files it yielded, and discards both archives.
%
%     A month whose manifest and files are already in its folder is not
%     downloaded again (and when every month asked for is there, not
%     even the listing is read). No existing file is ever overwritten.
%
%   INPUT
%     months - datetime | string | char, [N x 1] or [1 x N]
%                Calendar months; text as "yyyy-MM". A datetime counts
%                for its month, and repeated months are fetched once.
%                Required, positional.
%
%     'Digests' - string, [D x 2]
%                Pairs [quarter zip name, lowercase hex SHA-256] for
%                quarters whose download digest is recorded.
%                Default: strings(0,2) (the size check only).
%
%     'DataPool' - string | char, 1x1
%                Pool root; resolved as gracefoReading.dataPool does.
%                Default: "" (DATAPOOL, then the astrobayer/dataPool
%                preference, then READING_DATA_POOL).
%
%     'Downloader' - function_handle | [], 1x1
%                Called as downloader(url, file) for the listing and for
%                every quarter; must leave the served bytes in file. For
%                a proxy, a mirror or a test.
%                Default: [] (websave with a 300 s timeout).
%
%   OUTPUT
%     report - table, [N x 7]
%                One row per month, in request order:
%                  month      datetime (yyyy-MM)
%                  archive    string, the quarter zip's name ("" when
%                             the month was present and no listing read)
%                  url        string, the quarter's download URL (or "")
%                  folder     string, the absolute month folder
%                  status     string, "downloaded" | "present"
%                  files      cell of string [F x 1], the month's files
%                  verified   string, which checks ran
%
%   ACCURACY AND LIMITATIONS
%     - The download unit is the quarter: one month costs the whole
%       quarter's zip (275 to 370 MB), and months of one quarter asked
%       for in one call share one download. Months not asked for are
%       not unpacked. One unpacked month is about 330 MB.
%     - Sizes and names are those of the listing on 2026-11-29: quarters
%       2018 Q4 to 2021 Q4. The 2018 Q4 resource is named with a hyphen
%       (AEI-LRI1B_v52_2018-q4.zip), which the name match accepts.
%     - The publisher states no checksum. The size is checked against
%       the listing, and a SHA-256 only when 'Digests' records one; the
%       written manifest lets gracefoReading.verifyDataPool re-check the
%       files later.
%     - The function prints nothing; setupGraceFOReading states sizes
%       before it calls it. Needs network access to data.uni-hannover.de
%       and temporary disk space of about three times the zip.
%     - The AEI-RTC1B product of the same dataset is not fetched.
%
%   ERRORS
%     gracefoReading:fetchAeiLri1b:badMonth          a text month that is
%                                         not yyyy-MM
%     gracefoReading:fetchAeiLri1b:listingUnreadable the CKAN listing could
%                                         not be read or parsed
%     gracefoReading:fetchAeiLri1b:notPublished      the listing has no zip
%                                         for the month's quarter
%     gracefoReading:fetchAeiLri1b:sizeMismatch      the quarter's download
%                                         size differs from the listing's
%     gracefoReading:fetchAeiLri1b:memberMissing     the quarter's zip holds
%                                         no archive of the month
%     gracefoReading:fetchAeiLri1b:unsafeMember      a zip member name would
%                                         land outside the extraction folder
%     gracefoReading:dataPool:notSet                 no pool is set
%     gracefoReading:dataPool:notFolder              the pool is no folder
%     gracefoReading:fetchArchive:downloadFailed     a download failed
%     gracefoReading:fetchArchive:digestMismatch     the quarter differs
%                                         from its 'Digests' entry
%     gracefoReading:fetchArchive:unsafeMember       a monthly archive
%                                         member would land outside the folder
%
%   WARNINGS
%     gracefoReading:fetchArchive:conflict   the month folder held a file
%                                         of the same name with different
%                                         bytes; the existing file is kept
%     gracefoReading:dataPool:legacyVariable the pool came from
%                                         READING_DATA_POOL
%
%   EXAMPLES
%     % 1. the reference month (one 312 MB download)
%     r = gracefoReading.fetchAeiLri1b("2020-01");
%     disp(r(:, ["month", "archive", "status", "verified"]))
%
%     % 2. the whole first quarter of 2020, still one download
%     r = gracefoReading.fetchAeiLri1b(datetime(2020,1:3,1));
%     files = dir(fullfile(r.folder(1), "LRI1B_*_Y_52.txt"));
%
%   See also gracefoReading.fetchL1b, gracefoReading.readL1b,
%            gracefoReading.dataPool, gracefoReading.verifyDataPool,
%            setupGraceFOReading
%
%   Toolbox:  gracefoReading v1.7.0
%   Created:  2026-11-29
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    months
    options.Digests (:,2) string = strings(0, 2)
    options.DataPool (1,1) string = ""
    options.Downloader = []
end

[m, ok] = gracefoReading.internal.parseDays(months, "month");
if ~ok
    txt = string(months);
    error('gracefoReading:fetchAeiLri1b:badMonth', ...
        'Months given as text must be yyyy-MM; got "%s".', strjoin(txt(:)', '", "'));
end
pool = gracefoReading.dataPool('DataPool', options.DataPool);

n = numel(m);
rows = cell(n, 7);
missing = false(n, 1);
folders = strings(n, 1);
a = repmat(gracefoReading.internal.aeiMonth(datetime(2020, 1, 1)), 0, 1);
for i = 1:n
    a(i, 1) = gracefoReading.internal.aeiMonth(m(i));
    folders(i) = string(fullfile(pool, a(i).folder));
    rec = gracefoReading.internal.fetchArchive(a(i).listingUrl, folders(i), ...
        'Name', a(i).member, 'CheckOnly', true);
    rows(i, :) = {a(i).month, "", "", folders(i), rec.status, {rec.files}, ...
        rec.verified};
    missing(i) = rec.status ~= "present";
end

if any(missing)
    listing = localListing(a(1).listingUrl, options.Downloader);
    quarters = unique([[a(missing).year]', [a(missing).quarter]'], 'rows', 'stable');
    for q = 1:size(quarters, 1)
        hit = listing.year == quarters(q, 1) & listing.quarter == quarters(q, 2);
        if ~any(hit)
            error('gracefoReading:fetchAeiLri1b:notPublished', ...
                ['The AEI LRI1B v52 listing has no zip for %d Q%d (it lists ', ...
                 '%s).'], quarters(q, 1), quarters(q, 2), strjoin(listing.name, ", "));
        end
        res = listing(find(hit, 1), :);
        sel = find(missing & [a.year]' == quarters(q, 1) ...
            & [a.quarter]' == quarters(q, 2));
        rows(sel, :) = localQuarter(res, a(sel), folders(sel), options);
    end
end

report = cell2table(rows, 'VariableNames', ...
    {'month', 'archive', 'url', 'folder', 'status', 'files', 'verified'});
if n == 0
    report.month = datetime.empty(0, 1);
end
end

% -------------------------------------------------------------------------
function rows = localQuarter(res, a, folders, options)
% one quarter: download, check, unpack the months asked for
tmp = string(tempname);
mkdir(tmp);
cleanTmp = onCleanup(@() rmdir(tmp, 's'));
sha = "";
hit = options.Digests(:, 1) == res.name;
if any(hit)
    sha = options.Digests(find(hit, 1), 2);
end
z = gracefoReading.internal.fetchArchive(res.url, fullfile(tmp, "zip"), ...
    'Name', res.name, 'Sha256', sha, 'Downloader', options.Downloader);
zipFile = fullfile(tmp, "zip", res.name);
info = dir(zipFile);
got = info.bytes;
checks = strings(0, 1);
if ~isnan(res.bytes)
    if got ~= res.bytes
        error('gracefoReading:fetchAeiLri1b:sizeMismatch', ...
            ['The download of %s has %d bytes, the listing says %d; nothing ', ...
             'was written to the pool.'], res.url, got, res.bytes);
    end
    checks(end+1, 1) = "size of the quarter against the listing";
end
if z.verified ~= "none recorded"
    checks(end+1, 1) = z.verified;
end

x = fullfile(tmp, "x");
localCheckZipNames(zipFile, res.url);
unzip(zipFile, x);

rows = cell(numel(a), 7);
for i = 1:numel(a)
    src = fullfile(x, a(i).member);
    if ~isfile(src)
        error('gracefoReading:fetchAeiLri1b:memberMissing', ...
            '%s holds no %s.', res.url, a(i).member);
    end
    rec = gracefoReading.internal.fetchArchive(res.url, folders(i), ...
        'Name', a(i).member, 'Downloader', @(~, f) copyfile(src, f));
    rows(i, :) = {a(i).month, res.name, res.url, folders(i), rec.status, ...
        {rec.files}, strjoin([checks; rec.verified], "; ")};
end
end

function listing = localListing(url, downloader)
if isempty(downloader)
    downloader = @(u, f) websave(f, u, weboptions('Timeout', 300));
end
tmp = string(tempname);
mkdir(tmp);
cleanTmp = onCleanup(@() rmdir(tmp, 's'));
file = fullfile(tmp, "listing.json");
try
    downloader(url, file);
    j = jsondecode(fileread(file));
    res = j.result.resources;
catch err
    error('gracefoReading:fetchAeiLri1b:listingUnreadable', ...
        'The AEI LRI1B v52 listing %s could not be read: %s', url, err.message);
end
if isstruct(res)
    res = num2cell(res);
end
name = strings(0, 1);
link = strings(0, 1);
yr = zeros(0, 1);
qt = zeros(0, 1);
bytes = zeros(0, 1);
for k = 1:numel(res)
    r = res{k};
    if ~isfield(r, 'name') || ~isfield(r, 'url')
        continue
    end
    tok = regexp(string(r.name), '^AEI-LRI1B_v52_(\d{4})[_-]q([1-4])\.zip$', ...
        'tokens', 'once');
    if isempty(tok)
        continue
    end
    name(end+1, 1) = string(r.name); %#ok<AGROW>
    link(end+1, 1) = string(r.url); %#ok<AGROW>
    yr(end+1, 1) = str2double(tok(1)); %#ok<AGROW>
    qt(end+1, 1) = str2double(tok(2)); %#ok<AGROW>
    b = NaN;
    if isfield(r, 'size') && isnumeric(r.size) && isscalar(r.size)
        b = double(r.size);
    end
    bytes(end+1, 1) = b; %#ok<AGROW>
end
listing = table(name, link, yr, qt, bytes, ...
    'VariableNames', {'name', 'url', 'year', 'quarter', 'bytes'});
end

function localCheckZipNames(zipFile, url)
% refuse a member that would leave the extraction folder before unzip
% writes anything
zf = java.util.zip.ZipFile(char(zipFile));
closeZip = onCleanup(@() zf.close());
e = zf.entries();
while e.hasMoreElements()
    nm = string(e.nextElement().getName());
    parts = split(nm, ["/", "\"]);
    if any(parts == "..") || startsWith(nm, ["/", "\"]) || contains(nm, ":")
        error('gracefoReading:fetchAeiLri1b:unsafeMember', ...
            '%s has a member that would land outside the extraction folder: %s', ...
            url, nm);
    end
end
end
