function setupGraceFOReading(options)
%SETUPGRACEFOREADING  Install gracefoReading: path, documentation and its data.
%
%   SYNTAX
%     setupGraceFOReading
%     setupGraceFOReading(Name, Value)
%     setupGraceFOReading(DataPool = folder, Save = tf, ...)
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
%          toolbox compiles nothing and builds no model sources);
%       3. downloads its TEST DATA into the pool's product folders, from
%          tests/data/SOURCES.json, SHA-256 checked, skipping what is
%          already there ('TestData'; 175 MB on an empty pool);
%       4. downloads its BULK DATA: the reference day (or month) of
%          every product it owns, which for these open-ended series is
%          2020-01-01 for GRACE-FO Level-1B (3 archives), Level-1A (2
%          archives) and the ITSG kinematic orbits of both satellites,
%          2008-01-01 for GRACE Level-1B, and 2020-01 for AEI LRI1B v52
%          (the 2020 Q1 zip) ('Fetch'; 1064 MB on an empty pool, the
%          test data included);
%       5. prints what it did and what it skipped.
%
%     Before it downloads anything it states how much it is about to
%     download. It asks nothing. When no pool is set it downloads
%     nothing and warns, and the path and documentation steps still
%     run. Given 'DataPool', it stores the folder in the shared
%     preference astrobayer/dataPool, which every astrobayer toolbox
%     reads after the DATAPOOL environment variable.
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
%     'TestData' - logical, 1x1
%                Download the real-data test files.
%                Options: true | false. Default: true.
%
%     'Fetch' - string, 1x1
%                Bulk data.
%                Options: "default" (the catalogue's reference days
%                and month) |
%                "none". Default: "default".
%
%     'MovePool' - logical, 1x1
%                Move this toolbox's test files from the old shared
%                folder <pool>/RawData/tests/realdata into their product
%                folders, before downloading. A file is moved only when
%                its product folder does not already hold that name;
%                nothing is deleted or overwritten.
%                Options: true | false. Default: false.
%
%     'Downloader' - function_handle | [], 1x1
%                Called as downloader(url, file) for every download; for
%                a proxy, a mirror or a test.
%                Default: [] (websave with a 300 s timeout).
%
%   OUTPUT
%     (none) - the MATLAB path is modified (and saved, see 'Save'),
%              files are downloaded into the pool, and a report is
%              printed
%
%   ACCURACY AND LIMITATIONS
%     - savepath writes the pathdef.m MATLAB reads at startup; on an
%       installation where that file is not writable it fails, and the
%       failure is reported by a warning, not raised: the toolbox IS on
%       the path for this session. Use Save = false there, or add the
%       addpath call to startup.m.
%     - A failed download (network, server, digest) is reported by a
%       warning naming the URL and the setup goes on with the next
%       item; nothing half-downloaded is left in the pool. Run the
%       setup again to retry: what is present is skipped.
%     - "Already there" is decided by file names (and, for a file kept
%       as served, by its SHA-256); unpacked day files are not
%       re-hashed on every setup. gracefoReading.verifyDataPool does
%       that on request.
%     - The AEI LRI1B v52 month costs its whole quarter's zip (312 MB
%       for 2020 Q1), of which only the month is unpacked.
%     - Documentation registration calls builddocsearchdb, which is
%       unavailable in some deployments; its failure is caught and
%       non-fatal, the HTML pages remaining usable from html/.
%     - MATLAB R2020b or later is required (arguments blocks); older
%       releases are warned. The Name = Value call form needs R2021a.
%
%   ERRORS
%     MATLAB:validation:IncompatibleSize  an option of the wrong size
%     MATLAB:validation:UnableToConvert   'Save', 'TestData' or
%                                         'MovePool' not convertible to
%                                         logical
%     MATLAB:validators:mustBeMember      'Fetch' neither "default" nor
%                                         "none"
%     MATLAB:TooManyInputs                an unknown option name
%
%   WARNINGS
%     gracefoReading:setup:savepath     savepath failed; the path is set
%                                       for this session only
%     gracefoReading:setup:noPool       no pool is set (or it is no
%                                       folder); nothing was downloaded
%     gracefoReading:setup:fetchFailed  one download failed; the others
%                                       went on
%     gracefoReading:setup:oldRelease   MATLAB older than R2020b
%     gracefoReading:fetchArchive:conflict   a pool file of the same name
%                                       holds different bytes; it is kept
%     gracefoReading:dataPool:legacyVariable the pool came from
%                                       READING_DATA_POOL
%
%   EXAMPLES
%     % 1. from the toolbox root: everything, into the pool already set
%     setupGraceFOReading
%
%     % 2. first installation on this machine: name the pool once
%     setupGraceFOReading('DataPool', "E:\DATAPOOL")
%
%     % 3. this session only, no downloads (CI, a throw-away session)
%     setupGraceFOReading('Save', false, 'TestData', false, 'Fetch', "none")
%
%   See also gracefoReading.dataPool, gracefoReading.fetchL1b,
%            gracefoReading.fetchKinematicOrbit, gracefoReading.fetchAeiLri1b,
%            gracefoReading.verifyDataPool, runCI, savepath
%
%   Toolbox:  gracefoReading v1.7.0
%   Created:  2026-08-01
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    options.Save (1,1) logical = true
    options.DataPool (1,1) string = ""
    options.TestData (1,1) logical = true
    options.Fetch (1,1) string {mustBeMember(options.Fetch, ["default", "none"])} = "default"
    options.MovePool (1,1) logical = false
    options.Downloader = []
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

if options.TestData || options.Fetch ~= "none" || options.MovePool ...
        || strlength(options.DataPool) > 0
    localData(here, options);
end

fprintf('Try:\n');
fprintf('  [t, obs, aux] = gracefoReading.readL1b(''ACT1B_2020-01-01_C_04.txt'');\n');
fprintf('  results = runtests(fullfile(''%s'', ''tests''));\n', here);
end

% =========================================================================
function localData(here, options)
% ---- the pool
if strlength(options.DataPool) > 0 && ~isfolder(options.DataPool)
    mkdir(options.DataPool);
end
try
    [pool, source] = gracefoReading.dataPool('DataPool', options.DataPool);
catch err
    if ~startsWith(err.identifier, 'gracefoReading:dataPool:')
        rethrow(err);
    end
    warning('gracefoReading:setup:noPool', ...
        'Nothing was downloaded or moved: %s', err.message);
    return
end
if strlength(options.DataPool) > 0
    setpref('astrobayer', 'dataPool', char(pool));
    fprintf('Data pool: %s (stored in the preference astrobayer/dataPool)\n', pool);
else
    fprintf('Data pool: %s (from %s)\n', pool, source);
end

sources = gracefoReading.internal.readSources( ...
    fullfile(here, 'tests', 'data', 'SOURCES.json'));

% ---- step 0: move old files, only when asked
if options.MovePool
    localMovePool(pool, sources);
end

% ---- plan: what is there, what is missing, and how big it is
items = localPlan(pool, sources, options);
if isempty(items)
    fprintf('Data: nothing selected.\n');
    return
end
missing = [items.missing];
fprintf(['Data: %d item(s), %d already in the pool; %d to download, ', ...
         '%.1f MB in total.\n'], numel(items), sum(~missing), sum(missing), ...
    sum([items(missing).MB]));
for it = items(missing)
    fprintf('  to download  %-9s %8.1f MB  %s\n', it.step, it.MB, it.name);
end

% ---- fetch, one item at a time; a failure is reported and skipped
nDone = 0;
nFailed = 0;
for it = items(missing)
    try
        if it.kind == "aei"
            r = gracefoReading.fetchAeiLri1b(it.month, 'DataPool', pool, ...
                'Digests', it.digests, 'Downloader', options.Downloader);
            verified = r.verified(1);
        else
            rec = gracefoReading.internal.fetchArchive(it.url, it.folder, ...
                'Name', it.name, 'Sha256', it.sha256, 'Expect', it.expect, ...
                'ChecksumName', it.checksumName, 'Downloader', options.Downloader);
            verified = rec.verified;
        end
        nDone = nDone + 1;
        fprintf('  downloaded   %-9s %s -> %s (%s)\n', it.step, it.name, ...
            it.folder, verified);
    catch err
        nFailed = nFailed + 1;
        warning('gracefoReading:setup:fetchFailed', ...
            '%s data %s was not downloaded: %s', it.step, it.name, err.message);
    end
end
fprintf('Data: %d downloaded, %d already present, %d failed.\n', ...
    nDone, sum(~missing), nFailed);
end

function items = localPlan(pool, sources, options)
items = struct('step', {}, 'kind', {}, 'name', {}, 'url', {}, 'folder', {}, ...
    'sha256', {}, 'expect', {}, 'checksumName', {}, 'MB', {}, 'month', {}, ...
    'digests', {}, 'missing', {});
urls = strings(0, 1);
if options.TestData
    for s = sources(:)'
        parts = split(s.url, "/");
        items(end+1) = localItem("test", "archive", parts(end), s.url, ...
            string(fullfile(pool, s.folder)), s.sha256, s.files, ...
            s.keepChecksumAs, s.MB, NaT, strings(0, 2)); %#ok<AGROW>
        urls(end+1) = s.url; %#ok<AGROW>
    end
end
if options.Fetch == "default"
    for b = gracefoReading.internal.bulkItems(gracefoReading.internal.poolCatalogue())'
        if b.kind == "archive" && any(urls == b.url)
            continue        % the test data already bring it
        end
        items(end+1) = localItem("bulk", b.kind, b.name, b.url, ...
            string(fullfile(pool, b.folder)), "", b.expect, b.checksumName, ...
            b.MB, b.month, b.digests); %#ok<AGROW>
        urls(end+1) = b.url; %#ok<AGROW>
    end
end
end

function it = localItem(step, kind, name, url, folder, sha, expect, checksumName, ...
        mb, month, digests)
rec = gracefoReading.internal.fetchArchive(url, folder, 'Name', name, ...
    'Sha256', sha, 'Expect', expect, 'ChecksumName', checksumName, ...
    'CheckOnly', true);
it = struct('step', step, 'kind', kind, 'name', name, 'url', url, ...
    'folder', folder, 'sha256', sha, 'expect', expect, ...
    'checksumName', checksumName, 'MB', mb, 'month', month, ...
    'digests', digests, 'missing', rec.status == "missing");
end

function localMovePool(pool, sources)
old = fullfile(pool, 'RawData', 'tests', 'realdata');
nMoved = 0;
nKept = 0;
for s = sources(:)'
    for f = s.files(:)'
        from = fullfile(old, f);
        if ~isfile(from)
            continue
        end
        to = fullfile(pool, s.folder, f);
        if isfile(to)
            nKept = nKept + 1;
            fprintf('  not moved    %s (%s already holds it)\n', f, s.folder);
            continue
        end
        if ~isfolder(fileparts(to))
            mkdir(fileparts(to));
        end
        movefile(from, to);
        nMoved = nMoved + 1;
        fprintf('  moved        %s -> %s\n', f, s.folder);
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
