function [data, file] = readL1bDay(day, satellite, varargin)
%READL1BDAY  All Level-1B products of one day and satellite, kept as ONE daily .mat file.
%
%   SYNTAX
%     data = gracefoReading.readL1bDay(day, satellite, 'DataPool', pool)
%     [data, file] = gracefoReading.readL1bDay(day, satellite, ...
%         'DataPool', pool, 'OutDir', folder)
%     [data, file] = gracefoReading.readL1bDay(___, Name, Value)
%     [data, file] = gracefoReading.readL1bDay(day, satellite, opts)
%     [data, file] = gracefoReading.readL1bDay(day, satellite, opts, Name, Value)
%
%   DESCRIPTION
%     Reads every GRACE-FO Level-1B product file of one calendar day and
%     one satellite from the day's archives in the data pool
%     (gracefoReading.poolFiles, readL1b) and returns them as one struct
%     with one field per product. With 'OutDir' the struct is also
%     written as ONE .mat file per day and satellite,
%
%       <OutDir>/<yyyy>/gracefoL1b_<satellite>_<yyyy-mm-dd>.mat
%
%     so that a day is read from the archives once and loaded from one
%     file afterwards. The file holds one variable per product (ACT1B,
%     SCA1B, GNV1B, ...) and the variable meta, so one product can be
%     loaded alone: s = load(file, "ACT1B").
%
%     The satellite is the identifier of the Level-1B file names:
%       "C", "D"  the products of GRACE-FO 1 and 2 (ACT1B, ACH1B, SCA1B,
%                 GNV1B, GNI1B, THR1B, MAS1B, CLK1B, IMU1B, MAG1B, ...),
%       "Y"       the products of the pair (KBR1B, LRI1B, ...).
%     A day therefore has three files, C, D and Y.
%
%     Each product is read with readL1b's defaults and the 'TimeFormat'
%     given: every record, nothing removed by a quality flag, the time
%     tag as the file gives it. A product whose file cannot be read (a
%     file without records, a damaged file) is not an error of the day:
%     it is left out and named in meta.skipped with the identifier and
%     the message.
%
%     With 'Reuse' (the default) an existing day file is loaded instead
%     of read again, as long as it was written by this toolbox version
%     from the same archives (name, size and modification time of each
%     archive of the day), with the same 'Products' and 'TimeFormat'.
%     Anything else, and the day is read again and the file replaced.
%
%   INPUT
%     day - datetime | string | char, 1x1
%                The calendar day (GPS), as datetime (the time of day is
%                ignored; no time zone) or as "yyyy-mm-dd".
%                Required, positional.
%
%     satellite - string | char, 1x1
%                The satellite identifier of the Level-1B file names.
%                Options: "C" | "D" | "Y". Required, positional.
%
%     opts - struct, 1x1
%                Optional, before the name-value pairs (since 5.0.0):
%                the options below as fields, some of them or all;
%                typically the struct gracefoReading.optionSet("readL1bDay")
%                returns. A name-value pair overrides its field.
%                Default: none (every option from its default).
%
%     'DataPool' - string | char, 1x1
%                Absolute path of the pool root, an existing folder
%                (docs/DATA_POOL.md; gracefoReading.dataPool() returns
%                the folder DATAPOOL names). Always required: the
%                day's archives decide whether a day file is current.
%                Default: "" (refused, dataPoolRequired).
%
%     'OutDir' - string | char, 1x1
%                Absolute path of the folder for the day files; it and
%                its year folder are created. Never a folder of the
%                pool's products: keep it outside the pool or below
%                <pool>/cache.
%                Default: "" (nothing is written or reused).
%
%     'Products' - string, 1xP
%                The products to read, by their name in the file name
%                ("ACT1B", "SCA1B", ...), or "all".
%                Default: "all" (every product of the day and
%                satellite found in the archives).
%
%     'TimeFormat' - string, 1x1
%                readL1b's 'TimeFormat' for every product.
%                Options: "mjd" | "datetime" | "gpsns". Default: "gpsns".
%
%     'Reuse' - logical, 1x1
%                true: load a current day file instead of reading the
%                archives. false: read and replace.
%                Default: true.
%
%   OUTPUT
%     data - struct, 1x1
%                One field per product read, named as the product, each
%                a struct with
%                  time  readL1b's time ('TimeFormat': "gpsns" int64
%                        [N x 1], "mjd" [N x 2], "datetime" [N x 1]),
%                  obs   double [N x M], the observation columns,
%                  aux   struct, readL1b's aux (column names and units,
%                        header, flags as bit strings and bit matrices),
%                  file  string, the product file's name;
%                and the field meta, a struct with
%                  day        datetime, the day
%                  satellite  string
%                  products   string [1 x P], the products read
%                  skipped    struct [1 x S]: product, file, identifier
%                             (readL1b's error identifier, or
%                             "duplicateProduct" for a second file of
%                             one product), message
%                  archives   struct [1 x A]: name, bytes, datenum of
%                             the day's archives in the pool
%                  timeFormat string
%                  requested  string [1 x R], 'Products' as given
%                  toolbox    string, the toolbox version
%                  created    datetime, when the archives were read
%                  reused     logical, true when loaded from the file
%
%     file - string, 1x1
%                Absolute path of the day file; "" without 'OutDir'.
%
%   ACCURACY AND LIMITATIONS
%     - Changed in 5.0.0: the options are declared once, in a schema
%       (gracefoReading.optionSet, target "readL1bDay"). An unknown option
%       is refused with the nearest name as a hint
%       (gracefoReading:options:unknownName), a wrong value with
%       gracefoReading:options:badType, :badSize, :badRange or
%       :notAllowed instead of MATLAB's validator identifiers, and every
%       problem of a call is reported in one error.
%     - The values are readL1b's, unchanged: the day file adds no
%       arithmetic. A product loaded from the file equals the one read
%       from the archive bit for bit (tests/testReadL1bDay.m).
%     - One day and one satellite per call; the arc of several days is
%       the caller's (readL1bMulti reads a product over many days).
%     - A day file is current for the archives it was read from. The
%       check is on name, size and modification time, not on content.
%     - The file is written in MAT format 7 (compressed). A product of
%       one day stays far below its 2 GB limit per variable.
%     - The product files are the archives' .txt members; the report
%       (.rpt) and RINEX (.rnx) files beside them are not read.
%     - Measured on the published day 2020-01-05 (R2026a, Windows, one
%       process): every product of C 200 s and 68 MB (16 products), of
%       D 229 s and 83 MB (22), of Y 5 s and 3.4 MB (2); a current day
%       file loads in 3 s, 6 s and 0.3 s, one product of it in 0.02 to
%       2 s. AHK1B (398 MB in memory), LHK1B (213 MB) and IMU1B
%       (108 MB) are most of the time and size: name the products you
%       need in 'Products' when you do not need them.
%     - On that day GPS1B (C, D) and IHK1B (C) are refused by readL1b
%       (columnMismatch) and are therefore in meta.skipped.
%     - GRACE-FO Level-1B only ("GRACEFO-L1B" of poolFiles); classic
%       GRACE, Level-1A and the AEI LRI1B release are not read here.
%
%   ERRORS
%     gracefoReading:readL1bDay:dataPoolRequired   'DataPool' was not
%                                                  given
%     gracefoReading:readL1bDay:badDay             day is not one day as
%                                                  datetime or
%                                                  yyyy-mm-dd, or
%                                                  carries a time zone
%     gracefoReading:readL1bDay:noProducts         the day's archives
%                                                  in the pool hold no
%                                                  file of the satellite
%                                                  or none of 'Products',
%                                                  or none of them
%                                                  could be read
%     gracefoReading:readL1bDay:outDirInPool       'OutDir' lies in the
%                                                  pool outside
%                                                  <pool>/cache
%     gracefoReading:poolFiles:missingArchive      no archive of the day
%                                                  is in the pool
%     gracefoReading:path:notAbsolute              'DataPool' or
%                                                  'OutDir' is relative
%     gracefoReading:dataPool:notFolder            the pool is no folder
%
%   EXAMPLE
%     % These lines need a data pool holding the archives of the day;
%     % pool is its absolute path (your own folder in place of
%     % E:\DATAPOOL, or pool = gracefoReading.dataPool()).
%     pool = "E:\DATAPOOL";
%     out = fullfile(tempdir, "gracefoDays");
%     % 1. the three day files of 2020-01-01
%     for s = ["C" "D" "Y"]
%         [d, f] = gracefoReading.readL1bDay("2020-01-01", s, ...
%             'DataPool', pool, 'OutDir', out);
%         fprintf('%s: %s\n', f, strjoin(d.meta.products, ' '));
%     end
%     % 2. one product from a day file, without the others
%     s = load(f, "KBR1B");
%     plot(s.KBR1B.obs(:, s.KBR1B.aux.obsNames == "range_accl"));
%     % 3. only two products, as datetime, without a file
%     d = gracefoReading.readL1bDay(datetime(2020,1,1), "C", ...
%         'DataPool', pool, 'Products', ["ACT1B" "SCA1B"], ...
%         'TimeFormat', "datetime");
%
%   See also gracefoReading.poolFiles, gracefoReading.readL1b,
%            gracefoReading.readL1bMulti, gracefoReading.dataPool
%
%   Toolbox:  gracefoReading v6.2.1
%   Created:  2026-12-15
%   Updated:  2027-01-01
%   Author:   Matthias Weigelt with support of Anthropic Claude (Fable 5.2)

arguments
    day
    satellite (1,1) string {mustBeMember(satellite, ["C", "D", "Y"])}
end
arguments (Repeating)
    varargin
end
% the options: declared once in private/optionsSchemas.m, completed and checked here
options = gracefoReading.internal.optionsEntry("readL1bDay", string.empty, varargin);
options.Products = reshape(options.Products, 1, []);

d = localDay(day);
if strlength(options.DataPool) == 0
    error('gracefoReading:readL1bDay:dataPoolRequired', ...
        ['''DataPool'' is required: the absolute path of the folder that ', ...
         'holds the day''s archives (docs/DATA_POOL.md section 1); pass ', ...
         '''DataPool'', gracefoReading.dataPool() to use the folder DATAPOOL names.']);
end
pool = gracefoReading.dataPool('DataPool', options.DataPool);
dayText = string(d, 'yyyy-MM-dd');
requested = unique(upper(options.Products), 'stable');
if any(requested == "ALL")
    requested = "all";
end

file = "";
if strlength(options.OutDir) > 0
    % absolute: the schema's Kind "outputDir" (gracefoReading:path:notAbsolute)
    localMustNotBeProductFolder(options.OutDir, pool);
    file = string(fullfile(options.OutDir, string(d, 'yyyy'), ...
        "gracefoL1b_" + satellite + "_" + dayText + ".mat"));
end
archives = localArchives(pool, d);

% ---- a current day file is loaded, not read again -----------------------
if file ~= "" && options.Reuse && isfile(file)
    old = load(file);
    if localIsCurrent(old, archives, requested, options.TimeFormat)
        data = old;
        data.meta.reused = true;
        return
    end
end

% ---- the day's files of the satellite, from the archives ----------------
wanted = requested;
if isequal(requested, "all")
    wanted = "";
end
try
    found = gracefoReading.poolFiles("GRACEFO-L1B", d, 'DataPool', pool, ...
        'Pattern', "*_" + dayText + "_" + satellite + "_*.txt", 'Products', wanted);
catch err
    % poolFiles refuses a pattern without a match while one of the day's four
    % archive sets is absent (ACX2 does not exist before 2024). With an archive
    % of the day in the pool that is "no file of this satellite", said below.
    if err.identifier ~= "gracefoReading:poolFiles:missingArchive" || isempty(archives)
        rethrow(err);
    end
    found = strings(0, 1);
end
[~, names, ext] = fileparts(found);
names = names + ext;
product = extractBefore(names, "_");
ok = ~ismissing(product) & strlength(product) > 0;
found = found(ok);  names = names(ok);  product = upper(product(ok));
if ~isequal(requested, "all")
    keep = ismember(product, requested);
    found = found(keep);  names = names(keep);  product = product(keep);
end
if isempty(found)
    error('gracefoReading:readL1bDay:noProducts', ...
        ['The archives of %s in the pool %s hold no Level-1B file of satellite ', ...
         '%s%s.'], dayText, pool, satellite, localAsked(requested));
end

data = struct();
skipped = struct('product', {}, 'file', {}, 'identifier', {}, 'message', {});
read = strings(1, 0);
for k = 1:numel(found)
    name = product(k);
    if ~isvarname(name) || name == "meta" || isfield(data, name)
        % a second file of one product (another release in the same day's
        % archives) or a name MATLAB cannot use: named, not guessed at
        skipped(end + 1) = struct('product', name, 'file', names(k), ...
            'identifier', "duplicateProduct", ...
            'message', "a second file of this product, or a product name " + ...
            "that is no field name; the first file was read"); %#ok<AGROW>
        continue
    end
    try
        [t, obs, aux] = gracefoReading.readL1b(found(k), ...
            'TimeFormat', options.TimeFormat);
    catch err
        skipped(end + 1) = struct('product', name, 'file', names(k), ...
            'identifier', string(err.identifier), ...
            'message', string(err.message)); %#ok<AGROW>
        continue
    end
    data.(name) = struct('time', t, 'obs', obs, 'aux', aux, 'file', names(k));
    read(end + 1) = name; %#ok<AGROW>
end
if isempty(read)
    error('gracefoReading:readL1bDay:noProducts', ...
        ['None of the %d Level-1B file(s) of satellite %s on %s could be read; ', ...
         'the first: %s (%s).'], numel(found), satellite, dayText, ...
        skipped(1).file, skipped(1).identifier);
end
data.meta = struct('day', d, 'satellite', satellite, 'products', read, ...
    'skipped', skipped, 'archives', archives, ...
    'timeFormat', options.TimeFormat, 'requested', requested, ...
    'toolbox', string(gracefoReading.version()), ...
    'created', datetime('now'), 'reused', false);

if file ~= ""
    folder = fileparts(file);
    if ~isfolder(folder), mkdir(folder); end
    % written beside its name and moved, so that a reader never meets half a file
    % written beside the target and renamed, so a killed run leaves no day file
    % that looks whole; the name ends in .mat, or save would not treat it as one
    part = extractBefore(file, strlength(file) - 3) + ".part.mat";
    save(part, '-struct', 'data', '-v7');
    movefile(part, file, 'f');
end
end

% ========================================================================
function d = localDay(day)
% One calendar day as datetime without a time zone.
if isdatetime(day) && isscalar(day) && ~isnat(day)
    if ~isempty(day.TimeZone)
        error('gracefoReading:readL1bDay:badDay', ...
            'day carries the time zone %s; give the GPS day without a time zone.', ...
            day.TimeZone);
    end
    d = dateshift(day, 'start', 'day');
    return
end
txt = "";
if (ischar(day) && isrow(day)) || (isstring(day) && isscalar(day))
    txt = string(day);
end
if isempty(regexp(txt, '^\d{4}-\d{2}-\d{2}$', 'once'))
    error('gracefoReading:readL1bDay:badDay', ...
        'day must be ONE day, as a datetime or as "yyyy-mm-dd" text.');
end
d = datetime(txt, 'InputFormat', 'yyyy-MM-dd');
end

% ========================================================================
function archives = localArchives(pool, d)
% Name, size and modification time of the day's archives in the pool, as
% the catalogue names them (the same names poolFiles opens).
c = gracefoReading.internal.poolCatalogue();
e = c([c.id] == "GRACEFO-L1B");
names = replace(e.folder + e.files, "<yyyy-mm-dd>", string(d, 'yyyy-MM-dd'));
names = unique(replace(names, "<yyyy>", string(d, 'yyyy')), 'stable');
archives = struct('name', {}, 'bytes', {}, 'datenum', {});
for k = 1:numel(names)
    q = dir(fullfile(pool, replace(names(k), "/", filesep)));
    if isscalar(q) && ~q.isdir
        archives(end + 1) = struct('name', names(k), 'bytes', q.bytes, ...
            'datenum', q.datenum); %#ok<AGROW>
    end
end
end

% ========================================================================
function tf = localIsCurrent(old, archives, requested, timeFormat)
% A day file serves when this toolbox version wrote it from the same
% archives with the same request.
tf = isfield(old, 'meta') && isstruct(old.meta) && isscalar(old.meta) && ...
    all(isfield(old.meta, {'archives', 'requested', 'timeFormat', 'toolbox', 'products'}));
if ~tf, return, end
m = old.meta;
tf = isequal(string(m.toolbox), string(gracefoReading.version())) && ...
    isequal(string(m.timeFormat), timeFormat) && ...
    isequal(string(m.requested), requested) && ...
    isequal(m.archives, archives) && ...
    all(isfield(old, cellstr(m.products)));
end

% ========================================================================
function localMustNotBeProductFolder(outDir, pool)
% Nothing is ever written into a product folder of the pool.
o = lower(replace(string(outDir), "/", filesep));
p = lower(replace(string(pool), "/", filesep));
o = regexprep(o, '[\\/]+$', '');  p = regexprep(p, '[\\/]+$', '');
inPool = o == p || startsWith(o, p + filesep);
inCache = startsWith(o + filesep, p + filesep + "cache" + filesep);
if inPool && ~inCache
    error('gracefoReading:readL1bDay:outDirInPool', ...
        ['''OutDir'' %s lies in the data pool %s: day files are derived data and ', ...
         'never go into a product folder. Use a folder outside the pool, or one ', ...
         'below %s.'], outDir, pool, fullfile(pool, "cache"));
end
end

% ========================================================================
function s = localAsked(requested)
% " among the products asked for (...)" for the noProducts message.
s = "";
if ~isequal(requested, "all")
    s = " among the products asked for (" + strjoin(requested, ", ") + ")";
end
end
