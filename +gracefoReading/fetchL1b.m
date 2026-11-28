function report = fetchL1b(days, options)
%FETCHL1B  Download GRACE-FO or GRACE Level-1 day archives into the data pool.
%
%   SYNTAX
%     report = gracefoReading.fetchL1b(days)
%     report = gracefoReading.fetchL1b(days, Name, Value)
%
%   DESCRIPTION
%     gracefoReading owns the Level-1 day folders of the data pool
%     (docs/DATA_POOL.md sections 3 and 6), and this is their fetch
%     function: every toolbox that needs a Level-1B or Level-1A day
%     calls it instead of downloading the day itself.
%
%     For each day and each archive kind it downloads the day archive
%     from GFZ's ISDC mirror, verifies it, unpacks it into the day
%     folder and discards the archive:
%
%       GRACE-FO L1B  <pool>/GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/
%                     archives noLRI (147 MB on 2020-01-01), LRI (28 MB),
%                     ACX (17 MB)
%       GRACE-FO L1A  <pool>/GRACEFO/L1A/RL04/<yyyy>/<yyyy-mm-dd>/
%                     archives noLRI (423 MB), LRI (106 MB)
%       GRACE L1B     <pool>/GRACE/L1B/JPL/RL02/<yyyy>/<yyyy-mm-dd>/
%                     one archive per day (30 MB on 2008-01-01)
%
%     Upstream file names are kept. A digest is checked wherever one is
%     recorded: the MD5 list ISDC ships inside each GRACE-FO archive
%     (kept as checksum.<kind>.md5 in the day folder) and the SHA-256 of
%     an archive given in 'Digests'. An archive without a list gets a
%     SHA256SUMS_<archive>.txt written beside its files. An archive whose
%     files are already in the day folder is not downloaded again, and
%     no existing file is ever overwritten.
%
%   INPUT
%     days - datetime | string | char, [N x 1] or [1 x N]
%                Calendar days; text as "yyyy-MM-dd". The time of day is
%                ignored and repeated days are fetched once.
%                Required, positional.
%
%     'Mission' - string, 1x1
%                Options: "GRACE-FO" | "GRACE". Default: "GRACE-FO".
%
%     'Level' - string, 1x1
%                Options: "L1B" | "L1A" (GRACE: "L1B" only).
%                Default: "L1B".
%
%     'Release' - string, 1x1
%                Release folder and archive tag, "RLnn".
%                Options: "RL04" for GRACE-FO; "RL02" for GRACE (RL03 is
%                served as monthly archives, not as days).
%                Default: "" (RL04 for GRACE-FO, RL02 for GRACE).
%
%     'Archives' - string, [1 x K]
%                Archive kinds to fetch per day.
%                Options: "noLRI", "LRI", "ACX" (GRACE-FO L1B);
%                "noLRI", "LRI" (GRACE-FO L1A); GRACE has a single
%                archive per day and takes no kind.
%                Default: [] (every kind of the level).
%
%     'Digests' - string, [D x 2]
%                Pairs [archive file name, lowercase hex SHA-256] for
%                archives whose download digest is recorded, as
%                tests/data/SOURCES.json records them.
%                Default: strings(0,2) (only the archives' own MD5 lists).
%
%     'DataPool' - string | char, 1x1
%                Pool root; resolved as gracefoReading.dataPool does.
%                Default: "" (DATAPOOL, then the astrobayer/dataPool
%                preference, then READING_DATA_POOL).
%
%     'Downloader' - function_handle | [], 1x1
%                Called as downloader(url, file); must leave the served
%                bytes in file. For a proxy, a mirror or a test.
%                Default: [] (websave with a 300 s timeout).
%
%   OUTPUT
%     report - table, [N*K x 7]
%                One row per day and archive, in request order:
%                  day        datetime
%                  archive    string, the archive file name
%                  url        string
%                  folder     string, the absolute day folder
%                  status     string, "downloaded" | "present"
%                  files      cell of string [F x 1], the day files the
%                             archive yielded
%                  verified   string, which digests were checked
%
%   ACCURACY AND LIMITATIONS
%     - The function prints nothing; setupGraceFOReading states sizes
%       before it calls it. Sizes above were measured from the ISDC
%       server on 2026-11-28 for the days named and vary by day.
%     - "present" means every file the day folder's kept checksum list
%       (or written manifest) names is there; the files are not
%       re-hashed. gracefoReading.verifyDataPool re-checks them.
%     - Archives are fetched one after another; a failure stops the
%       call with an error, and the archives fetched before it stay in
%       the pool (each is complete and verified).
%     - The AEI LRI1B v52 product (GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/),
%       which this toolbox also owns, is served as quarterly zip files
%       by another host and is not fetched here (HANDOVER O-16).
%     - Needs the JVM (digests) and network access to isdc-data.gfz.de.
%
%   ERRORS
%     gracefoReading:fetchL1b:unsupportedLevel    GRACE with 'Level' "L1A"
%     gracefoReading:fetchL1b:unsupportedRelease  'Release' not "RLnn", or
%                                         a GRACE release other than RL02
%     gracefoReading:fetchL1b:unknownArchive      an 'Archives' kind the
%                                         level does not serve
%     gracefoReading:fetchL1b:badDay              a text day that is not
%                                         yyyy-MM-dd
%     gracefoReading:dataPool:notSet              no pool is set
%     gracefoReading:dataPool:notFolder           the pool is no folder
%     gracefoReading:fetchArchive:downloadFailed        the download failed
%     gracefoReading:fetchArchive:digestMismatch        the archive differs
%                                         from its 'Digests' entry
%     gracefoReading:fetchArchive:memberDigestMismatch  an unpacked file
%                                         differs from the archive's MD5 list
%     gracefoReading:fetchArchive:checksumUnreadable    the archive's MD5
%                                         list cannot be parsed
%     gracefoReading:fetchArchive:unsafeMember          an archive member
%                                         would land outside the day folder
%
%   WARNINGS
%     gracefoReading:fetchArchive:conflict   the day folder held a file of
%                                         the same name with different
%                                         bytes; the existing file is kept
%     gracefoReading:dataPool:legacyVariable the pool came from
%                                         READING_DATA_POOL
%
%   EXAMPLES
%     % 1. the reference day of the test data, all three L1B archives
%     r = gracefoReading.fetchL1b(datetime(2020,1,1));
%     disp(r(:, ["archive", "status", "verified"]))
%
%     % 2. one week of the main archive only, then read ACT1B
%     days = datetime(2020,1,1) + caldays(0:6);
%     gracefoReading.fetchL1b(days, 'Archives', "noLRI");
%     files = gracefoReading.findL1bFiles(fullfile(gracefoReading.dataPool(), ...
%         "GRACEFO", "L1B", "RL04"), "ACT1B", 'Satellite', "C");
%
%     % 3. a classic GRACE day
%     gracefoReading.fetchL1b("2008-01-01", 'Mission', "GRACE");
%
%   See also gracefoReading.dataPool, gracefoReading.findL1bFiles,
%            gracefoReading.verifyDataPool, setupGraceFOReading
%
%   Toolbox:  gracefoReading v1.6.0
%   Created:  2026-11-28
%   Updated:  2026-11-28
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    days
    options.Mission (1,1) string {mustBeMember(options.Mission, ["GRACE-FO", "GRACE"])} = "GRACE-FO"
    options.Level (1,1) string {mustBeMember(options.Level, ["L1B", "L1A"])} = "L1B"
    options.Release (1,1) string = ""
    options.Archives (1,:) string = strings(1, 0)
    options.Digests (:,2) string = strings(0, 2)
    options.DataPool (1,1) string = ""
    options.Downloader = []
end

days = localDays(days);
[release, kinds] = localValidate(options);
pool = gracefoReading.dataPool('DataPool', options.DataPool);

rows = cell(0, 7);
for i = 1:numel(days)
    for k = 1:numel(kinds)
        a = gracefoReading.internal.l1bArchive(days(i), options.Mission, ...
            options.Level, release, kinds(k));
        sha = "";
        hit = options.Digests(:, 1) == a.name;
        if any(hit)
            sha = options.Digests(find(hit, 1), 2);
        end
        folder = string(fullfile(pool, a.folder));
        rec = gracefoReading.internal.fetchArchive(a.url, folder, ...
            'Sha256', sha, 'ChecksumName', a.checksumName, ...
            'Downloader', options.Downloader);
        rows(end+1, :) = {days(i), a.name, a.url, folder, rec.status, ...
            {rec.files}, rec.verified}; %#ok<AGROW>
    end
end
report = cell2table(rows, 'VariableNames', ...
    {'day', 'archive', 'url', 'folder', 'status', 'files', 'verified'});
if isempty(rows)
    report.day = datetime.empty(0, 1);
end
end

function days = localDays(days)
if isstring(days) || ischar(days) || iscellstr(days)
    txt = string(days);
    try
        days = datetime(txt, 'InputFormat', 'yyyy-MM-dd');
    catch
        days = NaT(size(txt));
    end
    if any(isnat(days(:))) || any(strlength(txt(:)) ~= 10)
        error('gracefoReading:fetchL1b:badDay', ...
            'Days given as text must be yyyy-MM-dd; got "%s".', strjoin(txt(:)', '", "'));
    end
end
mustBeA(days, 'datetime');
days = unique(dateshift(days(:), 'start', 'day'), 'stable');
days.Format = 'yyyy-MM-dd';
end

function [release, kinds] = localValidate(o)
release = o.Release;
if o.Mission == "GRACE"
    if o.Level ~= "L1B"
        error('gracefoReading:fetchL1b:unsupportedLevel', ...
            'GRACE Level-1A is not served as day archives; only Level "L1B" is.');
    end
    if release == ""
        release = "RL02";
    end
    if release ~= "RL02"
        error('gracefoReading:fetchL1b:unsupportedRelease', ...
            ['GRACE day archives exist for RL02 only (RL03 is monthly); ', ...
             'got "%s".'], release);
    end
    if ~isempty(o.Archives) && any(o.Archives ~= "")
        error('gracefoReading:fetchL1b:unknownArchive', ...
            'GRACE serves one archive per day; ''Archives'' takes no kind.');
    end
    kinds = "";
    return
end
if release == ""
    release = "RL04";
end
if isempty(regexp(release, '^RL\d\d$', 'once'))
    error('gracefoReading:fetchL1b:unsupportedRelease', ...
        'Release must read "RLnn", e.g. "RL04"; got "%s".', release);
end
served = ["noLRI", "LRI", "ACX"];
if o.Level == "L1A"
    served = ["noLRI", "LRI"];
end
kinds = o.Archives;
if isempty(kinds)
    kinds = served;
end
bad = setdiff(kinds, served, 'stable');
if ~isempty(bad)
    error('gracefoReading:fetchL1b:unknownArchive', ...
        'GRACE-FO %s serves the archives %s; "%s" is not one of them.', ...
        o.Level, strjoin(served, ", "), strjoin(bad, '", "'));
end
kinds = unique(kinds, 'stable');
end
