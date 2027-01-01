function [files, report] = findL1bFiles(archiveRoot, product, varargin)
%FINDL1BFILES  Locate GRACE-FO L1B files in an archive by product and date.
%
%   SYNTAX
%     files = gracefoReading.findL1bFiles(archiveRoot, product)
%     [files, report] = gracefoReading.findL1bFiles(archiveRoot, product, Name, Value)
%
%   DESCRIPTION
%     Searches an archive folder for PO.DAAC-named product files, for
%     example ACT1B_2020-01-03_C_04.txt or the gzipped variant
%     ACT1B_2020-01-03_C_04.txt.gz, sorts them chronologically and
%     reports date coverage including calendar days without a file.
%     Together with readL1bMulti this reduces multi-month batch reading
%     to two lines. Files whose names do not match the PO.DAAC pattern
%     are ignored, and an empty result is returned rather than raised
%     as an error, so the function can be used to probe an archive.
%
%     The folder may also hold the archives as downloaded
%     (docs/DATA_POOL.md section 2): gracefo_1B_*.tgz, gracefo_1A_*.tgz,
%     grace_1B_*.tar.gz and the AEI v54 <yyyy>-month<mm>_RL54_Level1B.tgz.
%     Each such archive whose day (or month) can fall into 'DateRange' is
%     extracted on first use, into <DataPool>/cache/gracefoReading/...
%     when 'DataPool' is given and otherwise below tempdir, and its
%     members are searched like loose files. The returned paths of those
%     members point into the cache.
%
%   INPUT
%     archiveRoot - string | char, 1x1
%                Absolute path of the folder to search.
%                Validation: absolute (since 4.0.0), mustBeFolder.
%                Required, positional.
%
%     product - string, 1x1
%                Product identifier as it appears at the start of the
%                file name.
%                Options: "ACT1B", "ACC1B", "SCA1B", "KBR1B", "LRI1B",
%                "GNV1B", "THR1B", "MAS1B", ... Required, positional.
%
%     'DateRange' - datetime | string | char, [1 x 1] | [1 x 2]
%                Inclusive date window; order of the two elements is
%                irrelevant, one element is one day, and the time of day
%                of a datetime bound is ignored. Also defines the span
%                over which missing days are reported. "yyyy-mm-dd" text
%                is accepted as in gracefoReading.downloadL1b (since
%                2.6.0).
%                Default: datetime.empty (all dates found).
%
%     'Satellite' - string, 1x1
%                Satellite letter in the file name, compared
%                case-sensitively (upper case, as in the names). A
%                value longer than one letter is refused (badSatellite,
%                since 2.6.0).
%                Options: "C" | "D" (GRACE-FO 1 and 2), "Y" (dual-
%                satellite products such as KBR1B/LRI1B), "" for any.
%                GRACE-FO 1 = C (L1B file names) = GRACEFO-1 (ITSG) =
%                GRACEC (TN-01); GRACE-FO 2 = D = GRACEFO-2 = GRACED.
%                Default: "" (any satellite).
%
%     'Release' - string, 1x1
%                Release tag in the file name.
%                Options: "04", "03", ... Default: "04".
%
%     'Recursive' - logical, 1x1
%                Search subfolders as well, which suits archives
%                organised by year or month.
%                Options: true | false. Default: true.
%
%     'DataPool' - string | char, 1x1
%                Absolute path of the pool root that archiveRoot lies
%                in. Its cache (<DataPool>/cache/gracefoReading) takes
%                what is extracted from archives (since 4.0.0; it is
%                not looked up).
%                Default: "" (archives are extracted below tempdir).
%
%   OUTPUT
%     files  - string, [K x 1]
%                Full paths sorted by date and then satellite; empty
%                string array if nothing matches.
%     report - struct, 1x1
%                  dates        datetime [K x 1], date of each file
%                  satellites   string   [K x 1], satellite letters
%                  firstDate    datetime, NaT if no files
%                  lastDate     datetime, NaT if no files
%                  missingDates datetime [D x 1], calendar days with no
%                               file inside [firstDate, lastDate], or
%                               inside 'DateRange' when it is given
%
%   ACCURACY AND LIMITATIONS
%     - Dates come from the file NAME, not from the file content; a
%       misnamed file is placed wrongly. Content dates are available
%       from readL1b via the time output.
%     - Only the PO.DAAC naming convention
%       PROD1B_yyyy-MM-dd_S_RR.txt[.gz] (and the classic .dat / .asc) is
%       recognized. Archives using
%       other conventions need their own listing; the resulting string
%       array can be passed to readL1bMulti directly.
%     - Missing-day detection assumes daily files; it is not meaningful
%       for products delivered at another cadence.
%     - Recursive search visits every subfolder of archiveRoot and can
%       be slow on network file systems with very large archives; set
%       'Recursive' to false when the layout is flat. An extraction
%       cache below archiveRoot (a folder cache/gracefoReading) is
%       never searched directly.
%     - Without 'DateRange' every product archive in the folder is
%       extracted on the first call, which for a year of GRACE-FO
%       Level-1B is tens of GB in the cache; give the range, and give
%       'DataPool' to keep the cache off the system's temporary folder.
%     - Duplicates of the same date in different subfolders are all
%       returned; the caller decides which to keep.
%
%   ERRORS
%     gracefoReading:options:<kind>
%       an option is unknown (unknownName, with the nearest name), of the
%       wrong class, size or range (badType, badSize, badRange), not admitted
%       (notAllowed), or given with its deprecated alias (duplicateName);
%       every problem of a call in one error (since 6.0.0)
%     gracefoReading:findL1bFiles:unreadableArchive  an archive in the
%                                     folder cannot be opened or holds
%                                     no file (an empty result is not
%                                     an error)
%     gracefoReading:findL1bFiles:cacheNotWritable   no cache folder can
%                                     be written
%     gracefoReading:path:notAbsolute                archiveRoot or
%                                     'DataPool' is a relative path
%     gracefoReading:dataPool:notFolder              'DataPool' is no
%                                     existing folder
%     gracefoReading:findL1bFiles:badSatellite       'Satellite' is longer
%                                     than one letter
%     gracefoReading:findL1bFiles:badDateRange       'DateRange' is neither
%                                     datetime nor one or two
%                                     "yyyy-mm-dd" texts
%
%   EXAMPLE
%     % 1. one month of ACT1B for GRACE-FO 1, then read it
%     archive = pwd;      % an absolute path
%     files = gracefoReading.findL1bFiles(archive, "ACT1B", ...
%         'DateRange', [datetime(2020,1,1) datetime(2020,1,31)], ...
%         'Satellite', "C");
%     [t, acc, aux] = gracefoReading.readL1bMulti(files);
%
%     % 2. one day given as text; a folder of archives as downloaded, e.g.
%     %    yearDir = fullfile(pool, 'GRACEFO', 'L1B', 'RL04', '2020') with
%     %    'DataPool', pool, is searched the same way
%     files = gracefoReading.findL1bFiles(archive, "ACT1B", 'Satellite', "C", ...
%         'DateRange', "2020-01-01");
%
%     % 3. check archive completeness before a long run
%     [~, rep] = gracefoReading.findL1bFiles(archive, "KBR1B", 'Satellite', "Y");
%     fprintf('%s .. %s, %d day(s) missing\n', string(rep.firstDate), ...
%             string(rep.lastDate), numel(rep.missingDates));
%
%   See also gracefoReading.readL1bMulti, gracefoReading.readL1b,
%            gracefoReading.findGaps, gracefoReading.poolFiles
%
%   Toolbox:  gracefoReading v6.2.1
%   Created:  2026-08-01
%   Updated:  2027-01-01
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    archiveRoot (1,1) string {gracefoReading.internal.mustBeAbsolutePath, mustBeFolder}
    product (1,1) string
end
arguments (Repeating)
    varargin
end
options = gracefoReading.internal.optionsEntry("findL1bFiles", string.empty, varargin);
options.DateRange = localDateRange(options.DateRange);
% The name carries one letter ([A-Z] below), so a longer value - "GRACEC" of
% TN-01, "GRACEFO-1" of ITSG - matched nothing and returned an empty list
% that read as "no files". Refused instead, naming the vocabulary.
if strlength(options.Satellite) > 1
    error('gracefoReading:findL1bFiles:badSatellite', ...
        ['''Satellite'' is the one-letter code of the L1B file name: "C" ', ...
         '(GRACE-FO 1), "D" (GRACE-FO 2) or "Y" (both, e.g. KBR1B); got "%s". ', ...
         'GRACE-FO 1 = C = GRACEFO-1 (ITSG) = GRACEC (TN-01); ', ...
         'GRACE-FO 2 = D = GRACEFO-2 = GRACED.'], options.Satellite);
end

cachePool = "";
if strlength(options.DataPool) > 0
    cachePool = gracefoReading.dataPool('DataPool', options.DataPool);
end

d = localListing(archiveRoot, product + "_*", options.Recursive);

% Archives as downloaded (docs/DATA_POOL.md section 2): open the ones
% whose name can hold a day of the window, and search their members.
for a = localArchives(archiveRoot, options.Recursive, options.DateRange)'
    folder = gracefoReading.internal.extractArchive(a, cachePool, "findL1bFiles", product);
    d = [d; localListing(folder, product + "_*", true)]; %#ok<AGROW>
end

% parse names: PROD1B_yyyy-MM-dd_S_RR.(txt|dat|asc)[.gz]
rx = "^" + product + "_(\d{4}-\d{2}-\d{2})_([A-Z])_(\w+)\.(txt|dat|asc)(\.gz)?$";
dates = NaT(numel(d), 1);
sats = strings(numel(d), 1);
keep = false(numel(d), 1);
for i = 1:numel(d)
    tok = regexp(d(i).name, rx, 'tokens', 'once');
    if isempty(tok), continue; end
    if options.Satellite ~= "" && ~strcmp(tok{2}, options.Satellite), continue; end
    if ~strcmp(tok{3}, options.Release), continue; end
    dates(i) = datetime(tok{1}, 'InputFormat', 'yyyy-MM-dd');
    sats(i) = string(tok{2});
    keep(i) = true;
end
d = d(keep); dates = dates(keep); sats = sats(keep);

if ~isempty(options.DateRange)
    % the lower bound at the start of its day, as for missingDates below: a
    % bound with a time of day dropped the first day's file and then
    % reported that day missing (up to 2.5.2)
    inRange = dates >= dateshift(min(options.DateRange), 'start', 'day') & ...
              dates <= max(options.DateRange);
    d = d(inRange); dates = dates(inRange); sats = sats(inRange);
end

% Guard the empty case: char(strings(0,1) + " ") is 0x0, so the sort key
% has a single column and sortrows(..., [1 2]) raises COLmismatchX. The
% documented contract is an empty result, not an error, and the report
% branch below already provides for it.
if ~isempty(d)
    [~, order] = sortrows([datenum(dates), double(char(sats + " "))], [1 2]); %#ok<DATNM>
    d = d(order); dates = dates(order); sats = sats(order);
end

files = strings(numel(d), 1);
for i = 1:numel(d)
    files(i) = string(fullfile(d(i).folder, d(i).name));
end

report = struct();
report.dates = dates;
report.satellites = sats;
if isempty(dates)
    report.firstDate = NaT; report.lastDate = NaT;
    report.missingDates = datetime.empty(0, 1);
else
    report.firstDate = min(dates);
    report.lastDate = max(dates);
    if isempty(options.DateRange)
        span = (report.firstDate : caldays(1) : report.lastDate)';
    else
        span = (dateshift(min(options.DateRange),'start','day') : caldays(1) : ...
                dateshift(max(options.DateRange),'start','day'))';
    end
    report.missingDates = span(~ismember(span, dates));
end
end

% ========================================================================
function d = localListing(root, pattern, recursive)
% Regular files matching the pattern; never the pool's extraction cache,
% whose members are added from their archives instead.
if recursive
    d = dir(fullfile(root, '**', pattern));
else
    d = dir(fullfile(root, pattern));
end
d = d(~[d.isdir]);
d = d(:);
% An extraction cache below root is never listed as data, unless root
% itself lies in one (the members of an extracted archive are searched
% that way). The cache is known by its name, not looked up (4.0.0).
mark = string(filesep) + "cache" + filesep + "gracefoReading" + filesep;
if ~isempty(d) && ~contains(string(root) + filesep, mark)
    d = d(~contains(string({d.folder}') + filesep, mark));
end
end

function a = localArchives(root, recursive, range)
% The product archives below root whose day (or month) can fall in range.
pats = ["gracefo_1B_*.tgz", "gracefo_1A_*.tgz", "grace_1B_*.tar.gz", ...
        "*-month*_RL54_Level1B.tgz"];
a = strings(0, 1);
for p = pats
    d = localListing(root, p, recursive);
    if isempty(d)
        continue
    end
    a = [a; string(fullfile({d.folder}, {d.name}))']; %#ok<AGROW>
end
a = unique(a);
if isempty(range) || isempty(a)
    return
end
lo = dateshift(min(range), 'start', 'day');
hi = dateshift(max(range), 'start', 'day');
keep = true(size(a));
for k = 1:numel(a)
    [~, name] = fileparts(a(k));
    dTok = regexp(name, '_(\d{4}-\d{2}-\d{2})_', 'tokens', 'once');
    mTok = regexp(name, '^(\d{4})-month(\d{2})_', 'tokens', 'once');
    if ~isempty(dTok)
        t = datetime(dTok{1}, 'InputFormat', 'yyyy-MM-dd');
        keep(k) = t >= lo && t <= hi;
    elseif ~isempty(mTok)
        t0 = datetime(str2double(mTok{1}), str2double(mTok{2}), 1);
        keep(k) = t0 <= hi && t0 + calmonths(1) > lo;
    end
end
a = a(keep);
end

function range = localDateRange(range)
% 'DateRange' as datetime: a datetime unchanged, "yyyy-mm-dd" text (one or
% two elements, as downloadL1b takes it) parsed to midnight (2.6.0).
if isempty(range) || isdatetime(range)
    return
end
if isstring(range) && all(strlength(range) == 0)
    range = datetime.empty;          % "" means no range, as '' and [] do
    return
end
try
    txt = string(range);
    ok = any(numel(txt) == [1 2]) && all(matches(txt(:), ...
        digitsPattern(4) + "-" + digitsPattern(2) + "-" + digitsPattern(2)));
    if ok
        d = datetime(txt(:), 'InputFormat', 'yyyy-MM-dd');
        ok = ~any(isnat(d));
    end
catch
    ok = false;
end
if ~ok
    error('gracefoReading:findL1bFiles:badDateRange', ...
        ['''DateRange'' must be datetime, or one or two days as "yyyy-mm-dd" ', ...
         'text.']);
end
range = d';
end
