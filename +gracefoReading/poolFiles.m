function files = poolFiles(product, day, varargin)
%POOLFILES  The files of a day of a product, taken from its archives in the pool.
%
%   SYNTAX
%     files = gracefoReading.poolFiles(product, day)
%     files = gracefoReading.poolFiles(product, day, Name, Value)
%
%   DESCRIPTION
%     Answers "give me the files of day D of this product from the data
%     pool" for the products the pool keeps as downloaded archives
%     (docs/DATA_POOL.md sections 2 and 6, revised 2026-12-01): nothing
%     in the pool is unpacked or renamed, so a day's Level-1B and
%     Level-1A files sit inside the day's archives (.tgz, .tar.gz), and
%     this function opens them.
%
%     For every day asked for it composes the expected archive names
%     from the catalogue (the same table setup_gracefoReading prints and
%     section 6 shows), extracts each archive that is present into
%     <pool>/cache/gracefoReading/<path of the archive below the pool>/
%     on first use (below tempdir where the pool is not writable) and
%     reuses that extraction while the archive is unchanged. The members
%     are then found by file name, recursively, so the archive's
%     internal folder layout does not matter. The result can be passed
%     to readL1b, readL1bMulti and the other readers directly.
%
%     Archives per product and day:
%       "GRACEFO-L1B"  GRACEFO/L1B/RL04/<yyyy>/
%                      gracefo_1B_<yyyy-mm-dd>_RL04.ascii.<noLRI|LRI|ACX|ACX2>.tgz
%       "GRACEFO-L1A"  GRACEFO/L1A/RL04/<yyyy>/
%                      gracefo_1A_<yyyy-mm-dd>_RL04.ascii.<noLRI|LRI|ACX2>.tgz
%       "GRACE-L1B"    GRACE/L1B/JPL/RL02/<yyyy>/grace_1B_<yyyy-mm-dd>_02.tar.gz
%       "AEI-LRI1B"    GRACEFO/LRI1B/AEI_v54/<yyyy>/
%                      <yyyy>-month<mm>_RL54_Level1B.tgz (release v54)
%     A day's instrument files may be spread over several archives of
%     that day (noLRI, LRI, ACX, ACX2); every one present is opened. The AEI
%     archive holds a whole month, so of its members only those whose
%     name contains the day (yyyy-mm-dd) are returned.
%
%   INPUT
%     product - string | char, 1x1
%                Which product's archives to open.
%                Options: "GRACEFO-L1B" | "GRACEFO-L1A" | "GRACE-L1B" |
%                "AEI-LRI1B". Required, positional.
%
%     day - datetime | string | char, [N x 1] | [1 x N]
%                The day(s), as datetime (the time of day is ignored) or
%                as "yyyy-mm-dd" text. Repeated days count once.
%                Required, positional.
%
%     'DataPool' - string | char, 1x1
%                Absolute path of the pool root, an existing folder.
%                Required (since 4.0.0 it is not looked up: no
%                environment variable and no preference is read).
%                gracefoReading.dataPool() returns the folder named by
%                DATAPOOL, for those who keep one.
%                Default: "" (refused, dataPoolRequired).
%
%     'Pattern' - string | char, 1x1
%                File-name pattern the members must match, with the
%                wildcard "*", e.g. "ACC1B_*_C_04.txt" or "LRI1B_*".
%                Default: "*" (every member of the day; nested
%                archives themselves are never returned).
%
%     'Products' - string | char, 1xP
%                Products to return, e.g. ["KBR1B" "LRI1B"]: the text before
%                the first "_" of a file's name. It also decides what stays
%                in the cache, see below.
%                Default: "" (every product 'Pattern' matches).
%
%   OUTPUT
%     files - string, [K x 1]
%                Absolute paths of the extracted member files that
%                match, in the cache, sorted; empty when every archive
%                of every day is present and none holds a match.
%
%   ACCURACY AND LIMITATIONS
%     - Only what is asked for stays in the cache (6.2.0): the members of
%       'Products', or of the product 'Pattern' begins with ("KBR1B_*"),
%       and the small ones of an orbit and its ranging (ACC1B, ACH1B,
%       ACT1B, GNV1B, KBR1B, LRI1B, MAS1B, SCA1B, THR1B). For GRACE-FO
%       Level-1B that is a tenth of the 0.9 GB of a day. Another product
%       is added when it is asked for. A call that names no product keeps
%       the whole archive, and so does a cache made before 6.2.0 until it
%       is deleted.
%     - The first call for a day extracts its archives (seconds for a
%       GRACE-FO Level-1B day of about 190 MB); later calls only list
%       the cache. The cache is reused while the archive's size and
%       modification time are unchanged, and is safe to delete.
%     - A day with no archive at all, or with no match while one of its
%       archives is absent, is refused (missingArchive), naming the archive
%       path(s) expected: the file asked for may be in the absent one.
%       A day whose archives are all present but hold no match adds
%       nothing and is not an error.
%     - Only the archives as downloaded are read. A day folder that an
%       older layout unpacked (GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/) is
%       not read (no fallback, docs/DATA_POOL.md section 3).
%     - Nothing is ever written into a product folder; the cache is
%       below <pool>/cache/gracefoReading/ or below tempdir.
%     - The AEI v54 members are found by name and filtered by the day
%       in their name; their internal folder and release suffix are not
%       assumed.
%
%   ERRORS
%     gracefoReading:options:<kind>
%       an option is unknown (unknownName, with the nearest name), of the
%       wrong class, size or range (badType, badSize, badRange), not admitted
%       (notAllowed), or given with its deprecated alias (duplicateName);
%       every problem of a call in one error (since 6.0.0)
%     gracefoReading:poolFiles:missingArchive     no archive of a day is
%                                                 in the pool, or none
%                                                 holds the pattern while
%                                                 some are absent (named
%                                                 poolFiles:Missing up
%                                                 to 2.6.0)
%     gracefoReading:poolFiles:badDay             a day is not a
%                                                 datetime or yyyy-mm-dd
%     gracefoReading:poolFiles:unreadableArchive  an archive cannot be
%                                                 opened or holds no file
%     gracefoReading:poolFiles:cacheNotWritable   no cache folder can be
%                                                 written
%     gracefoReading:poolFiles:dataPoolRequired   'DataPool' was not
%                                                 given
%     gracefoReading:path:notAbsolute             'DataPool' is a
%                                                 relative path
%     gracefoReading:dataPool:notFolder           the pool is no folder
%
%   EXAMPLE
%     % These examples need a data pool holding the archives of the
%     % days named; pool is its absolute path (your own folder in
%     % place of E:\DATAPOOL, or pool = gracefoReading.dataPool()).
%     pool = "E:\DATAPOOL";
%     % 1. the ACT1B file of GRACE-FO 1 on 2020-01-01, then read it
%     f = gracefoReading.poolFiles("GRACEFO-L1B", "2020-01-01", ...
%         'DataPool', pool, 'Pattern', "ACT1B_*_C_04.txt");
%     [t, acc, aux] = gracefoReading.readL1b(f);
%
%     % 2. a week of KBR1B, read as one series
%     days = datetime(2020,1,1) + caldays(0:6);
%     f = gracefoReading.poolFiles("GRACEFO-L1B", days, ...
%         'DataPool', pool, 'Pattern', "KBR1B_*");
%     [t, kbr] = gracefoReading.readL1bMulti(f);
%
%     % 3. the AEI v54 LRI1B of one day
%     f = gracefoReading.poolFiles("AEI-LRI1B", datetime(2019,6,1), ...
%         'DataPool', pool, 'Pattern', "LRI1B_*");
%
%   See also gracefoReading.downloadL1b, gracefoReading.downloadL1a,
%            gracefoReading.findL1bFiles, gracefoReading.readL1bMulti,
%            gracefoReading.dataPool, gracefoReading.verifyDataPool
%
%   Toolbox:  gracefoReading v6.2.0
%   Created:  2026-12-01
%   Updated:  2027-01-01
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    product (1,1) string {mustBeMember(product, ...
        ["GRACEFO-L1B", "GRACEFO-L1A", "GRACE-L1B", "AEI-LRI1B"])}
    day
end
arguments (Repeating)
    varargin
end
options = gracefoReading.internal.optionsEntry("poolFiles", string.empty, varargin);
days = localDays(day);
if strlength(options.DataPool) == 0
    error('gracefoReading:poolFiles:dataPoolRequired', ...
        ['''DataPool'' is required: the absolute path of the folder that ', ...
         'holds the archives (docs/DATA_POOL.md section 1). The pool is not ', ...
         'looked up since 4.0.0; pass ''DataPool'', gracefoReading.dataPool() ', ...
         'to use the folder the environment variable DATAPOOL names.']);
end
pool = gracefoReading.dataPool('DataPool', options.DataPool);
c = gracefoReading.internal.poolCatalogue();
e = c([c.id] == product);
monthly = product == "AEI-LRI1B";
archiveExt = [".tgz", ".tar.gz", ".tar", ".zip"];

files = strings(0, 1);
missing = strings(0, 1);
for k = 1:numel(days)
    d = days(k);
    names = unique(localCompose(e.folder + e.files, d), 'stable');
    paths = pool + filesep + replace(names, "/", filesep);
    present = arrayfun(@isfile, paths);
    if ~any(present)
        missing = [missing; paths(:)]; %#ok<AGROW>
        continue
    end
    found = strings(0, 1);
    for a = reshape(paths(present), 1, [])
        folder = gracefoReading.internal.extractArchive(a, pool, "poolFiles", ...
            localProducts(options));
        hits = dir(fullfile(folder, '**', options.Pattern));
        hits = hits(~[hits.isdir]);
        if isempty(hits)
            continue
        end
        names = string({hits.name})';
        keep = ~endsWith(lower(names), archiveExt) & ...
            ~startsWith(names, ".gracefoReading-extracted");
        if ~any(options.Products == "")
            keep = keep & startsWith(names, options.Products + "_", 'IgnoreCase', true);
        end
        if monthly
            keep = keep & contains(names, string(d, 'yyyy-MM-dd'));
        end
        hits = hits(keep);
        if isempty(hits)
            continue
        end
        found = [found; string(fullfile({hits.folder}, {hits.name}))']; %#ok<AGROW>
    end
    if isempty(found) && ~all(present)
        missing = [missing; paths(~present)]; %#ok<AGROW>
    end
    files = [files; found(:)]; %#ok<AGROW>
end

if ~isempty(missing)
    error('gracefoReading:poolFiles:missingArchive', ...
        ['%s: %d archive(s) expected in the pool %s are not there (see ', ...
         'docs/DATA_POOL.md section 6 for where to download them):\n  %s'], ...
        product, numel(missing), pool, strjoin(missing, newline + "  "));
end
files = unique(files);
files = files(:);
end

% ========================================================================
function days = localDays(day)
% Calendar days as datetime, unique and sorted.
if isdatetime(day)
    days = dateshift(day(:), 'start', 'day');
    days.TimeZone = '';
elseif ischar(day) || isstring(day) || iscellstr(day)
    txt = string(day);
    txt = txt(:);
    days = NaT(numel(txt), 1);
    for k = 1:numel(txt)
        if ~isempty(regexp(txt(k), '^\d{4}-\d{2}-\d{2}$', 'once'))
            days(k) = datetime(txt(k), 'InputFormat', 'yyyy-MM-dd');
        end
    end
else
    error('gracefoReading:poolFiles:badDay', ...
        'day must be a datetime or "yyyy-mm-dd" text, not a %s.', class(day));
end
if isempty(days) || any(isnat(days))
    error('gracefoReading:poolFiles:badDay', ...
        'day must name at least one day, each as a datetime or as "yyyy-mm-dd".');
end
days = unique(days);
end

function p = localProducts(options)
% The products the cache must hold: 'Products', else the one 'Pattern' begins
% with ("KBR1B_*": KBR1B); "" where neither names one, so that the whole archive
% is kept.
p = options.Products;
if any(p == "")
    p = string(regexp(options.Pattern, '^[A-Za-z0-9]+(?=_)', 'match', 'once'));
    if ismissing(p)
        p = "";
    end
end
end

function s = localCompose(pattern, d)
% The catalogue placeholders for one day.
s = replace(pattern, "<yyyy-mm-dd>", string(d, 'yyyy-MM-dd'));
s = replace(s, "<yyyy>", string(d, 'yyyy'));
s = replace(s, "<mm>", string(d, 'MM'));
s = replace(s, "<n>", string(ceil(month(d) / 3)));
end
