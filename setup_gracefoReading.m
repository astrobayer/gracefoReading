function setup_gracefoReading(options)
%SETUP_GRACEFOREADING  Set up gracefoReading: path, documentation, and where its data come from.
%
%   SYNTAX
%     setup_gracefoReading
%     setup_gracefoReading(Name, Value)
%     setup_gracefoReading(Save = tf, DataPool = folder)
%     run(fullfile(toolboxRoot, 'setup_gracefoReading.m'))
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for setting the toolbox up. Every astrobayer
%     toolbox has exactly one setup, setup_<reponame>.m in the root of
%     its repository, and every one does the same five things, in this
%     order (docs/DATA_POOL.md section 5, revised 2026-12-11):
%
%       1. checks the MATLAB release and the toolboxes this one needs.
%          gracefoReading needs none. A toolbox that is missing or too
%          old is never fetched or set up from here: the setup stops
%          with an error that names the repository to clone and the
%          setup_<reponame>.m to run first;
%       2. adds the toolbox root (which holds the +gracefoReading
%          namespace) to the path and saves the path with savepath, so
%          the toolbox is there in every later session ('Save');
%       3. registers the HTML documentation with the doc browser (the
%          toolbox compiles nothing);
%       4. prints, for every product the toolbox reads, where to
%          download it, which files, in which format, and in which
%          folder below a data folder of your choice they are expected,
%          exactly as downloaded (nothing is unpacked or renamed,
%          docs/DATA_POOL.md section 2). Given 'DataPool', it also
%          prints [ok] or [missing] per product for that folder;
%       5. prints a "Try:" hint: how to read a file, and how to run the
%          tests (runTest_gracefoReading).
%
%     The setup downloads nothing, creates no folder and stores no data
%     location: no environment variable is read or written and no
%     preference is kept. Every function of the toolbox takes the
%     absolute path of the file or folder it works on. The download
%     functions (gracefoReading.downloadL1b, downloadL1a, downloadItsg)
%     run only when you call them, with the absolute folder to fill.
%     Missing data never make the setup fail.
%
%     Nothing is copied outside the toolbox folder, so removing the
%     folder (and the path entry) removes the toolbox. The tests/
%     folder is intentionally NOT added to the path, so that test
%     fixture names can never shadow toolbox or user functions; run the
%     tests with runTest_gracefoReading.
%
%   INPUT
%     'Save' - logical, 1x1
%                Save the path with savepath and register the
%                documentation. false writes nothing to disk: pathdef.m
%                stays untouched, the documentation search database is
%                not built, and the path change lasts for this session
%                only. CI and runTest_gracefoReading pass false.
%                Options: true | false. Default: true.
%
%     'DataPool' - string | char, 1x1
%                Absolute path of an existing folder that holds your
%                data in the layout step 4 prints. It is only inspected
%                for the [ok] / [missing] report of this call: it is
%                not created, not stored, and nothing is written to it.
%                Default: "" (print the instructions without a report).
%
%     'FileID' - double, 1x1
%                File identifier from fopen the printed lines also go
%                to (ci-admin R8, logbook). Default: -1, none.
%
%     'ShowOnScreen' - logical, 1x1
%                Print the lines on screen. Default: true.
%
%   OUTPUT
%     (none) - the MATLAB path is modified (and saved, see 'Save'), and
%              the data instructions are printed
%
%   ACCURACY AND LIMITATIONS
%     - savepath writes the pathdef.m MATLAB reads at startup; on an
%       installation where that file is not writable it fails, and the
%       failure is reported by a warning, not raised: the toolbox IS on
%       the path for this session. Make pathdef.m writable, or put
%       setup_gracefoReading('Save', false) in startup.m.
%     - [ok] means the product's folder holds at least one file named
%       like its downloads; it says nothing about which days are there.
%       gracefoReading.verifyDataPool checks files against their
%       published checksums on request.
%     - The folder layout that is printed is the one the download
%       functions write and gracefoReading.poolFiles reads. The readers
%       themselves (readL1b, readItsgProduct, ...) do not depend on it:
%       they read any file named by its absolute path.
%     - Documentation registration calls builddocsearchdb, which is
%       unavailable in some deployments; its failure is caught and
%       non-fatal, the HTML pages remaining usable from html/.
%     - MATLAB R2020b or later is required (arguments blocks); older
%       releases are warned. The Name = Value call form needs R2021a.
%     - Changed in 4.0.0: the file was setupGraceFOReading.m; 'DataPool'
%       is no longer created or stored in the preference
%       astrobayer/dataPool, and 'MovePool' is gone.
%
%   ERRORS
%     gracefoReading:setup:missingDependency  a toolbox this one needs
%                                         is not on the path or is too
%                                         old; the message says what to
%                                         clone and which setup to run
%     gracefoReading:path:notAbsolute     'DataPool' is a relative path
%     gracefoReading:setup:poolNotFolder  'DataPool' is no existing
%                                         folder
%     MATLAB:validation:IncompatibleSize  an option of the wrong size
%     MATLAB:validation:UnableToConvert   'Save' not convertible to
%                                         logical
%     MATLAB:TooManyInputs                an unknown option name
%
%   WARNINGS
%     gracefoReading:setup:savepath     savepath failed; the path is set
%                                       for this session only
%     gracefoReading:setup:oldRelease   MATLAB older than R2020b
%
%   EXAMPLE
%     % 1. from the toolbox root: path (saved), documentation, and the
%     %    data instructions
%     setup_gracefoReading
%
%     % 2. the same, with a report on a data folder you already have
%     %    (your own folder in place of E:\DATAPOOL)
%     setup_gracefoReading('DataPool', "E:\DATAPOOL")
%
%     % 3. this session only, nothing written to disk (CI, tests)
%     setup_gracefoReading('Save', false)
%
%   See also runTest_gracefoReading, gracefoReading.dataPool,
%            gracefoReading.poolFiles, gracefoReading.verifyDataPool,
%            gracefoReading.downloadL1b, gracefoReading.downloadL1a,
%            gracefoReading.downloadItsg, savepath
%
%   Toolbox:  gracefoReading v6.1.0
%   Created:  2026-08-01
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Fable 5.2, 2026-12-11)

arguments
    options.Save (1,1) logical = true
    options.DataPool (1,1) string = ""
    options.FileID (1,1) double {mustBeInteger} = -1
    options.ShowOnScreen (1,1) logical = true
end
say = @(varargin) gracefoReading.internal.logbook(sprintf(varargin{:}), ...
    options.FileID, options.ShowOnScreen);                 % R8

here = fileparts(mfilename('fullpath'));

if verLessThan('matlab', '9.9')  %#ok<VERLESSMATLAB>
    warning('gracefoReading:setup:oldRelease', ...
        ['gracefoReading uses arguments blocks and requires MATLAB ', ...
         'R2020b or later; this release may not work.']);
end

% 1. dependencies: checked, never fetched or set up from here
localCheckDependencies(localDependencies());

% 2. path
addpath(here);
pool = localPool(options.DataPool);   % judged before anything is saved
if options.Save
    localSavePath();
end

% 3. documentation (best effort; not available in all setups)
if options.Save
    try
        builddocsearchdb(fullfile(here, 'html'));
    catch
        % non-fatal: doc pages remain accessible directly from html/
    end
end

if options.Save
    how = 'saved';
else
    how = 'this session only';
end
say('gracefoReading v%s on path (%s).\n', gracefoReading.version(), how);

% 4. data instructions
localReport(pool, options);

% 5. what to do next
say('Try:\n');
say('  [t, acc, aux] = gracefoReading.readL1b("<absolute path of an ACT1B file>");\n');
say(['  f = gracefoReading.poolFiles("GRACEFO-L1B", "2020-01-01", ', ...
    '''DataPool'', "<data folder>", ''Pattern'', "ACT1B_*_C_04.txt");\n']);
say('  results = runTest_gracefoReading("fast");\n');
end

% =========================================================================
function d = localDependencies()
% The toolboxes gracefoReading needs: none. The table is the pattern of
% every astrobayer setup: one row per toolbox, with the function whose
% presence on the path proves it (probe, which returns the version as
% "X.Y.Z"), the lowest version that works, the repository and its setup.
d = struct('name', {}, 'probe', {}, 'minVersion', {}, 'repository', {}, 'setup', {});
end

function localCheckDependencies(d)
% Stops with one error that lists every dependency that is missing or
% too old, and what to do about each. Nothing is cloned, added to the
% path or set up from here.
lines = strings(0, 1);
for k = 1:numel(d)
    if isempty(which(d(k).probe))
        lines(end+1) = sprintf('%s is not on the path', d(k).name); %#ok<AGROW>
    else
        have = string(feval(d(k).probe));
        if ~localVersionLess(have, d(k).minVersion)
            continue
        end
        lines(end+1) = sprintf('%s is v%s, v%s or later is needed', ...
            d(k).name, have, d(k).minVersion); %#ok<AGROW>
    end
    lines(end+1) = sprintf('    clone %s and run %s there', ...
        d(k).repository, d(k).setup); %#ok<AGROW>
end
if ~isempty(lines)
    error('gracefoReading:setup:missingDependency', ...
        ['gracefoReading was not set up, because a toolbox it needs is ', ...
         'missing or too old:\n%s\nThen run setup_gracefoReading again.'], ...
        strjoin("  " + lines, newline));
end
end

function tf = localVersionLess(have, need)
% true when version text HAVE ("X.Y.Z") is lower than NEED.
h = sscanf(char(have), '%d.%d.%d')';
n = sscanf(char(need), '%d.%d.%d')';
h(end+1:3) = 0;
n(end+1:3) = 0;
k = find(h ~= n, 1);
tf = ~isempty(k) && h(k) < n(k);
end

function pool = localPool(given)
% The data folder to report on, or "" when none was given. It is judged
% (absolute, an existing folder) but never created or stored.
pool = "";
if strlength(given) == 0
    return
end
gracefoReading.internal.mustBeAbsolutePath(given);
if ~isfolder(given)
    error('gracefoReading:setup:poolNotFolder', ...
        ['DataPool "%s" is not an existing folder. The setup creates no ', ...
         'folder: create it yourself, or leave DataPool out to print the ', ...
         'instructions only.'], given);
end
pool = given;
end

function localReport(pool, options)
% Where each product comes from and where it is expected: the catalogue
% (docs/DATA_POOL.md section 6), with [ok] or [missing] per product when
% a data folder was given.
say = @(varargin) gracefoReading.internal.logbook(sprintf(varargin{:}), ...
    options.FileID, options.ShowOnScreen);                 % R8
say('\nData. gracefoReading downloads nothing by itself and reads the\n');
say('files you name by absolute path. Collect them as follows and keep\n');
say('every file exactly as downloaded (not unpacked, not renamed).\n');
if strlength(pool) > 0
    say('Report for the data folder %s\n', pool);
    root = pool;
else
    say('<data folder> is any folder of your choice; pass its absolute path\n');
    say('as ''DataPool'' to this setup for a report on what it holds.\n');
    root = "<data folder>";
end
for c = gracefoReading.internal.poolCatalogue()'
    folder = fullfile(root, replace(c.folder, "/", filesep));
    if strlength(pool) == 0
        mark = "[product]";
    else
        heldIn = localHolds(pool, c);
        if strlength(heldIn) > 0
            say('  %-9s %s   %s\n', '[ok]', c.name, heldIn);
            continue
        end
        mark = "[missing]";
    end
    say('  %-9s %s\n', mark, c.name);
    say('            from    %s\n', c.from);
    for f = c.files
        say('            file    %s\n', f);
    end
    say('            format  %s\n', localFormat(c));
    if strlength(c.unpack) > 0
        say('            then    %s\n', c.unpack);
    end
    say('            to      %s\n', folder);
    if c.owner ~= "gracefoReading"
        say('            (documented by %s, section 6 of its docs/DATA_POOL.md)\n', c.owner);
    end
end
say('Download functions, which run only when you call them:\n');
say('  gracefoReading.downloadL1b(''DataPool'', "<data folder>", ''DateRange'', ...)\n');
say('  gracefoReading.downloadL1a(''DataPool'', "<data folder>", ''DateRange'', ...)\n');
say('  gracefoReading.downloadItsg(''DataPool'', "<data folder>", ''DateRange'', ...)\n');
say('Details: docs/DATA_POOL.md section 6.\n\n');
end

function txt = localFormat(c)
% The format of the product's files, in words, from their names.
if isempty(c.files)
    txt = "as its owner documents it";
    return
end
f = strjoin(c.files, " ");
if contains(f, [".tgz", ".tar.gz"])
    txt = "gzip-compressed tar archive of ASCII files, kept as one file";
elseif contains(f, ".zip")
    txt = "zip archive, kept as one file";
elseif contains(f, ".gz")
    txt = "gzip-compressed ASCII file, kept compressed";
else
    txt = "ASCII file";
end
end

function heldIn = localHolds(pool, c)
% The first folder of the product that holds a file named like one of
% its files (placeholders as "*"), or "". A product without file names
% (another toolbox's) is there when its folder holds any entry. An
% unpacked day folder of an older layout does not count: the readers
% read the archives as downloaded (docs/DATA_POOL.md section 2).
heldIn = "";
folder = regexprep(strip(c.folder, "/"), "<[^>]*>", "*");
if isempty(c.files)
    % followed down to its first date placeholder, as before 2.2.0
    folder = strip(extractBefore(c.folder + "<yyyy", "<yyyy"), "/");
    folder = regexprep(folder, "<[^>]*>", "*");
    d = dir(fullfile(pool, replace(folder, "/", filesep), '*'));
    d = d(~ismember({d.name}, {'.', '..'}));
else
    d = [];
    for f = c.files
        hit = dir(fullfile(pool, replace(folder, "/", filesep), ...
            regexprep(f, "<[^>]*>", "*")));
        d = [d; hit(~[hit.isdir])]; %#ok<AGROW>
    end
end
if ~isempty(d)
    heldIn = string(d(1).folder) + filesep;
end
end

function localSavePath()
% savepath returns 1 when pathdef.m cannot be written; an error (a
% shadowed or broken savepath) is reported the same way, because in both
% cases the toolbox is on the path for this session and only the saving
% failed.
try
    status = savepath();
    reason = sprintf('savepath returned status %d', status);
catch err
    status = 1;
    reason = sprintf('savepath raised %s: %s', err.identifier, err.message);
end
if status ~= 0
    warning('gracefoReading:setup:savepath', ...
        ['gracefoReading is on the path for this session, but the path ', ...
         'could not be saved (%s). Make pathdef.m writable, run savepath ', ...
         'by hand, or put setup_gracefoReading(''Save'', false) in startup.m.'], reason);
end
end
