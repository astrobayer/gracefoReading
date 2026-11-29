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
%          prints [ok] when the product's folder holds something, and
%          for each missing one where to download it, which files, what
%          to do with them and the folder below the pool where they go.
%          Without a pool it prints how to set DATAPOOL, and the folders
%          below <pool>.
%
%     gracefoReading downloads nothing (2.0.0): the user downloads the
%     data and places them in the pool. Missing data never make the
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
%                Default: "" (DATAPOOL, then the preference, then
%                READING_DATA_POOL, as gracefoReading.dataPool resolves).
%
%     'MovePool' - logical, 1x1
%                Move the files the realdata tests read from the old
%                shared folder <pool>/RawData/tests/realdata into their
%                product folders. A file is moved only when its product
%                folder does not already hold that name; nothing is
%                deleted or overwritten, and nothing is downloaded.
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
%     - [ok] means the product's folder holds at least one entry; it
%       says nothing about which days are there.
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
%     gracefoReading:dataPool:legacyVariable the pool came from
%                                       READING_DATA_POOL
%
%   EXAMPLES
%     % 1. from the toolbox root: path, documentation, data report
%     setupGraceFOReading
%
%     % 2. first installation on this machine: name the pool once
%     setupGraceFOReading('DataPool', "E:\DATAPOOL")
%
%     % 3. this session only (CI, a throw-away session)
%     setupGraceFOReading('Save', false)
%
%   See also gracefoReading.dataPool, gracefoReading.verifyDataPool,
%            runCI, savepath
%
%   Toolbox:  gracefoReading v1.7.0
%   Created:  2026-08-01
%   Updated:  2026-11-29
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
fprintf('  [t, obs, aux] = gracefoReading.readL1b(''ACT1B_2020-01-01_C_04.txt'');\n');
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
        here = localHolds(pool, c.folder);
        if strlength(here) > 0
            fprintf('  %-9s %s   %s\n', '[ok]', c.name, here);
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

function here = localHolds(pool, pattern)
% The first product folder of the pattern that holds an entry, or "".
% The pattern is followed down to its first date placeholder; <sat> and
% <product> stand for any subfolder.
here = "";
dirs = string(pool);
for seg = split(strip(pattern, "/"), "/")'
    if startsWith(seg, "<yyyy")
        break
    end
    next = strings(0, 1);
    for d = dirs(:)'
        if startsWith(seg, "<")
            sub = dir(d);
            sub = sub([sub.isdir] & ~ismember({sub.name}, {'.', '..'}));
            next = [next; string(fullfile(d, {sub.name}'))]; %#ok<AGROW>
        elseif isfolder(fullfile(d, seg))
            next(end+1, 1) = string(fullfile(d, seg)); %#ok<AGROW>
        end
    end
    dirs = next;
end
for d = dirs(:)'
    e = dir(d);
    if any(~ismember({e.name}, {'.', '..'}))
        here = d + filesep;
        return
    end
end
end

function localMovePool(pool)
old = fullfile(pool, 'RawData', 'tests', 'realdata');
nMoved = 0;
nKept = 0;
for c = gracefoReading.internal.poolCatalogue()'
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
