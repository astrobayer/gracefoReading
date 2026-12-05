function setupGraceFOReading(options)
%SETUPGRACEFOREADING  Install gracefoReading: path, documentation, and where its data go.
%
%   SYNTAX
%     setupGraceFOReading
%     setupGraceFOReading(Name, Value)
%     setupGraceFOReading(DataPool = folder, Save = tf, MovePool = tf)
%     run(fullfile(toolboxRoot, 'setupGraceFOReading.m'))
%
%   DESCRIPTION
%     Does the whole installation of the toolbox, as every astrobayer
%     setup does (docs/DATA_POOL.md section 5). With no arguments it:
%
%       1. adds the toolbox root (which holds the +gracefoReading
%          namespace) to the path and saves it with savepath, so the
%          toolbox is there in the next session ('Save');
%       2. registers the HTML documentation with the doc browser (the
%          toolbox compiles nothing);
%       3. checks the data pool. For every product the toolbox reads it
%          prints [ok] when the product's folder holds a file named like
%          the product's downloads, and for each missing one where to
%          download it, which files and the folder below the pool where
%          they go, as they are (nothing is unpacked or renamed,
%          docs/DATA_POOL.md section 2).
%          Without a pool it prints how to set DATAPOOL, and the folders
%          below <pool>.
%       4. prints a "Try:" hint: the two lines that take a day's file
%          from the pool's archives (gracefoReading.poolFiles) and read
%          it (gracefoReading.readL1b), and how to run the test suites.
%
%     The setup downloads nothing. Since 2.3.0 gracefoReading.downloadL1b
%     and gracefoReading.downloadL1a download the GRACE-FO Level-1
%     archives on request, and since 3.1.0 gracefoReading.downloadItsg
%     the TU Graz kinematic orbits; every other product is downloaded
%     by the user and placed in the pool. Missing data never make the
%     setup fail. Given 'DataPool', the setup creates the folder when it
%     does not exist and stores it in the shared preference
%     astrobayer/dataPool, which every astrobayer toolbox reads after
%     the DATAPOOL environment variable.
%
%     Nothing is copied outside the toolbox folder and the pool, so
%     removing the folder (and the path entry) removes the toolbox.
%     The tests/ folder is intentionally NOT added to the path, so that
%     test fixture names can never shadow toolbox or user functions;
%     run the suites by folder instead:
%       results = runtests(fullfile(toolboxRoot, 'tests'));
%
%   INPUT
%     'Save' - logical, 1x1
%                Save the path with savepath after adding the toolbox
%                root. false leaves pathdef.m untouched and the path
%                change lasts for this session only (CI, a throw-away
%                session).
%                Options: true | false. Default: true.
%
%     'DataPool' - string | char, 1x1
%                Pool root. Created when it does not exist, then stored
%                in the preference astrobayer/dataPool.
%                Default: "" (DATAPOOL, then the preference, as
%                gracefoReading.dataPool resolves).
%
%     'MovePool' - logical, 1x1
%                Move the files the realdata tests read from the old
%                shared folder <pool>/RawData/tests/realdata into their
%                product folders: since 2.2.0 only the ITSG kinematic
%                orbit, because the Level-1 products are read from their
%                archives as downloaded and a loose file is not read. A
%                file is moved only when its product folder does not
%                already hold that name; nothing is deleted or
%                overwritten, and nothing is downloaded. Without a pool
%                (none set, or the one set is no folder) MovePool is
%                ignored silently.
%                Options: true | false. Default: false.
%
%     'TestData', 'Fetch', 'Downloader' - removed in 2.0.0 (the
%                toolboxes stop downloading data); passing one raises
%                gracefoReading:setup:optionRemoved.
%
%   OUTPUT
%     (none) - the MATLAB path is modified (and saved, see 'Save'), and
%              the data report is printed
%
%   ACCURACY AND LIMITATIONS
%     - savepath writes the pathdef.m MATLAB reads at startup; on an
%       installation where that file is not writable it fails, and the
%       failure is reported by a warning, not raised: the toolbox IS on
%       the path for this session. Use Save = false there, or add the
%       addpath call to startup.m.
%     - [ok] means the product's folder holds at least one file named
%       like its downloads; it says nothing about which days are there.
%       An unpacked day folder of the layout before 2.2.0 is reported
%       [missing]: it is not read (no fallback).
%       gracefoReading.verifyDataPool checks files against their
%       published checksums on request.
%     - Documentation registration calls builddocsearchdb, which is
%       unavailable in some deployments; its failure is caught and
%       non-fatal, the HTML pages remaining usable from html/.
%     - MATLAB R2020b or later is required (arguments blocks); older
%       releases are warned. The Name = Value call form needs R2021a.
%
%   ERRORS
%     gracefoReading:setup:optionRemoved  'TestData', 'Fetch' or
%                                         'Downloader' was passed; they
%                                         were removed in 2.0.0
%     MATLAB:validation:IncompatibleSize  an option of the wrong size
%     MATLAB:validation:UnableToConvert   'Save' or 'MovePool' not
%                                         convertible to logical
%     MATLAB:TooManyInputs                an unknown option name
%
%   WARNINGS
%     gracefoReading:setup:savepath     savepath failed; the path is set
%                                       for this session only
%     gracefoReading:setup:oldRelease   MATLAB older than R2020b
%
%   EXAMPLE
%     % 1. from the toolbox root: path, documentation, data report
%     setupGraceFOReading
%
%     % 2. first installation on this machine: name the pool once
%     %    (your own pool folder in place of E:\DATAPOOL; it is stored
%     %    in the preference astrobayer/dataPool)
%     setupGraceFOReading('DataPool', "E:\DATAPOOL")
%
%     % 3. this session only (CI, a throw-away session)
%     setupGraceFOReading('Save', false)
%
%   See also gracefoReading.dataPool, gracefoReading.verifyDataPool,
%            gracefoReading.poolFiles, gracefoReading.downloadL1b,
%            gracefoReading.downloadL1a, gracefoReading.downloadItsg,
%            runCI, savepath
%
%   Toolbox:  gracefoReading v3.1.0
%   Created:  2026-08-01
%   Updated:  2026-12-05
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    options.Save (1,1) logical = true
    options.DataPool (1,1) string = ""
    options.MovePool (1,1) logical = false
    % removed in 2.0.0; no default, so that passing one is detectable
    options.TestData
    options.Fetch
    options.Downloader
end

removed = intersect(["TestData", "Fetch", "Downloader"], string(fieldnames(options)));
if ~isempty(removed)
    error('gracefoReading:setup:optionRemoved', ...
        ['%s was removed in gracefoReading 2.0.0: the toolboxes no longer ', ...
         'download data (PLAN_USER_DATA_LEAN_CI, 2026-11-29). The setup ', ...
         'prints where to download each product and where to put it.'], ...
        strjoin("'" + removed + "'", ", "));
end

here = fileparts(mfilename('fullpath'));
addpath(here);

if verLessThan('matlab', '9.9')  %#ok<VERLESSMATLAB>
    warning('gracefoReading:setup:oldRelease', ...
        ['gracefoReading uses arguments blocks and requires MATLAB ', ...
         'R2020b or later; this release may not work.']);
end

if options.Save
    localSavePath();
end

% register documentation (best effort; not available in all setups)
try
    builddocsearchdb(fullfile(here, 'html'));
catch
    % non-fatal: doc pages remain accessible directly from html/
end

fprintf('gracefoReading v%s on path.\n', gracefoReading.version());

pool = localPool(options.DataPool);
if options.MovePool && strlength(pool) > 0
    localMovePool(pool);
end
localReport(pool);

fprintf('Try:\n');
fprintf(['  f = gracefoReading.poolFiles("GRACEFO-L1B", "2020-01-01", ', ...
    '''Pattern'', "ACT1B_*_C_04.txt");\n']);
fprintf('  [t, acc, aux] = gracefoReading.readL1b(f);\n');
fprintf('  results = runtests(fullfile(''%s'', ''tests''));\n', here);
end

% =========================================================================
function pool = localPool(given)
% The resolved pool, or "" when none is set or the one set is no folder.
if strlength(given) > 0 && ~isfolder(given)
    mkdir(given);
end
try
    pool = gracefoReading.dataPool('DataPool', given);
catch err
    if ~startsWith(err.identifier, 'gracefoReading:dataPool:')
        rethrow(err);
    end
    fprintf('Data pool: %s\n', err.message);
    pool = "";
    return
end
if strlength(given) > 0
    setpref('astrobayer', 'dataPool', char(pool));
    fprintf('Data pool %s stored in the preference astrobayer/dataPool.\n', pool);
end
end

function localReport(pool)
% The catalogue, with [ok] or [missing] per product (docs/DATA_POOL.md 5).
if strlength(pool) > 0
    fprintf('Data (pool %s)\n', pool);
    root = pool;
else
    fprintf('Data (no pool set: setx DATAPOOL <folder>, or DataPool=<folder>)\n');
    root = "<pool>";
end
for c = gracefoReading.internal.poolCatalogue()'
    folder = fullfile(root, replace(c.folder, "/", filesep));
    if strlength(pool) == 0
        mark = "[no pool]";
    else
        heldIn = localHolds(pool, c);
        if strlength(heldIn) > 0
            fprintf('  %-9s %s   %s\n', '[ok]', c.name, heldIn);
            continue
        end
        mark = "[missing]";
    end
    fprintf('  %-9s %s\n', mark, c.name);
    fprintf('            from  %s\n', c.from);
    for f = c.files
        fprintf('            file  %s\n', f);
    end
    if strlength(c.unpack) > 0
        fprintf('            then  %s\n', c.unpack);
    end
    fprintf('            to    %s\n', folder);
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

function localMovePool(pool)
old = fullfile(pool, 'RawData', 'tests', 'realdata');
nMoved = 0;
nKept = 0;
for c = gracefoReading.internal.poolCatalogue()'
    if c.archived
        continue        % only the archives as downloaded are read
    end
    for f = c.testFiles
        for name = [f, f + ".gz"]
            from = fullfile(old, name);
            if ~isfile(from)
                continue
            end
            to = fullfile(pool, c.testFolder, name);
            if isfile(to)
                nKept = nKept + 1;
                fprintf('  not moved    %s (%s already holds it)\n', name, c.testFolder);
                continue
            end
            if ~isfolder(fileparts(to))
                mkdir(fileparts(to));
            end
            movefile(from, to);
            nMoved = nMoved + 1;
            fprintf('  moved        %s -> %s\n', name, c.testFolder);
        end
    end
end
fprintf('MovePool: %d file(s) moved from RawData/tests/realdata, %d left there.\n', ...
    nMoved, nKept);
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
         'by hand, or call setupGraceFOReading(''Save'', false).'], reason);
end
end
