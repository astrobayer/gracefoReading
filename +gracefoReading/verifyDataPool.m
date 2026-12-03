function [report, summary] = verifyDataPool(poolFolder, options)
%VERIFYDATAPOOL  Verify a data pool against its published checksums.
%
%   SYNTAX
%     report = gracefoReading.verifyDataPool(poolFolder)
%     report = gracefoReading.verifyDataPool(poolFolder, Name, Value)
%     [report, summary] = gracefoReading.verifyDataPool(___)
%
%   DESCRIPTION
%     Checks every file of a local data pool against the checksum its
%     source published, so that a silently truncated download, a
%     half-written copy or a file edited by accident is found before it
%     reaches a processing run rather than after it.
%
%     The pool is searched for checksum manifests (see 'Manifests' for
%     the patterns). Each manifest lists file names relative to its own
%     folder, so the MD5 list that ships inside a daily L1B archive and
%     a SHA-256 manifest written beside a month of data are both read
%     where they lie. Every listed file is hashed with the algorithm
%     the manifest's own digest length implies and compared; every file
%     in the pool that no manifest lists is reported as well, because
%     "not checked" and "checked and correct" are different answers and
%     a report that showed only the second would be read as the first.
%
%     The pool keeps every archive as it was downloaded
%     (docs/DATA_POOL.md section 2), and a GRACE-FO or GRACE Level-1
%     archive carries the checksum list of its own members. Each archive
%     (.tgz, .tar.gz, .tar, .zip) is therefore extracted into the cache
%     (<pool>/cache/gracefoReading/..., reused while the archive is
%     unchanged; below tempdir where the archive is outside the pool or
%     the pool is not writable), and every checksum list found among its
%     members, whatever it is called, is verified against the extracted
%     members, relative to the list's own folder inside the archive. A
%     member is reported as <archive>/<path inside the archive>. An
%     archive that holds no checksum list is itself reported UNLISTED;
%     one that cannot be opened is reported UNREADABLE and warned about.
%     The pool's cache folders are never read as data.
%
%     Each row of the report names the manifest that made the claim, so
%     a mismatch can be taken back to its source. Nothing is repaired,
%     deleted or re-downloaded: the function only reports.
%
%   INPUT
%     poolFolder - string | char, 1x1
%                Root of the pool to verify, for example the DATAPOOL
%                root named by the environment variable DATAPOOL, or
%                one product folder below it.
%                Validation: must be an existing folder.
%                Required, positional.
%
%     'Manifests' - string, [1 x M] | [M x 1]
%                Explicit manifest files, overriding the search. Use
%                this to verify one month against one list instead of
%                walking the whole pool.
%                Options: any readable checksum manifests. When empty,
%                the pool is searched for SHA256SUMS*.txt,
%                MD5SUMS*.txt, MANIFEST.sha256, *.sha256 and *.md5, and
%                its archives for any member whose name holds md5,
%                sha1/256/384/512, checksum, sum(s). or manifest (the
%                lists inside the Level-1 day archives, whatever their
%                producer called them). Given explicitly, archives are not opened.
%                Default: string.empty (search the pool).
%
%     'Recursive' - logical, 1x1
%                Search sub-folders for manifests and for unlisted
%                files.
%                Options: true | false. Default: true.
%
%     'ReportUnlisted' - logical, 1x1
%                Add one row per pool file that no manifest lists.
%                Manifests themselves are never reported as unlisted.
%                Options: true | false. Default: true.
%
%     'Archives' - logical, 1x1
%                Open the archives of the pool and verify them against
%                the checksum lists they hold. false skips them; each
%                archive is then an UNLISTED file of the pool.
%                Options: true | false. Default: true.
%
%     'Progress' - logical, 1x1
%                Print one line per manifest as it is processed. A
%                full DATAPOOL is hashed at disk speed and takes
%                minutes; without this the function looks stuck.
%                Options: true | false. Default: false.
%
%   OUTPUT
%     report - table, [R x 8]
%                One row per checked or unlisted file, in manifest
%                order, then archive order, then pool order; R = number
%                of rows.
%                Variables:
%                  file       string, full path; for a member of an
%                             archive <archive>/<path inside it>
%                  manifest   string, the manifest that listed it,
%                             "" for an unlisted file
%                  algorithm  string, "MD5" | "SHA-1" | "SHA-256" |
%                             "SHA-384" | "SHA-512", "" if unlisted
%                  status     string, "OK" | "MISMATCH" | "MISSING" |
%                             "UNREADABLE" | "UNLISTED"
%                  expected   string, digest from the manifest
%                  actual     string, digest computed here
%                  bytes      double, file size, NaN if absent
%                  archive    string, the archive the file was taken
%                             from, "" for a file of the pool itself
%     summary - struct, 1x1
%                Fields pool, manifests (string [M x 1]: the lists of
%                the pool, then those found inside archives, as
%                extracted paths in the cache), numManifests,
%                numChecked, numOk, numMismatch, numMissing,
%                numUnreadable, numUnlisted and ok (true only when
%                nothing failed and nothing is missing or unreadable).
%
%   ACCURACY AND LIMITATIONS
%     - A pool is only as verified as its manifests. Sources that
%       publish no checksums at all (measured for the ITSG and ZARM
%       products) produce UNLISTED rows, which is the honest answer:
%       those files are unverified, not verified-good.
%     - Files are hashed byte for byte, so the cost is one full pass
%       over every listed file. Verifying a multi-gigabyte pool is
%       minutes of disk, not seconds; narrow it with 'Manifests' or by
%       pointing poolFolder at one sub-folder.
%     - A manifest entry naming a file outside the pool, or a path that
%       does not exist, is reported MISSING rather than silently
%       dropped.
%     - The same file listed by two manifests gives two rows. That is
%       deliberate: two sources claiming different digests for one file
%       is exactly the state a verification should expose.
%     - Hashing needs the JVM. Under -nojvm every row is UNREADABLE and
%       hashingUnavailable is raised once; no row is reported OK.
%     - Opening the archives costs one extraction each on the first
%       run (about 190 MB per GRACE-FO Level-1B day); later runs reuse
%       the cache. Archives of other products (tide models, coastlines)
%       are opened too when the pool root is verified; point poolFolder
%       at a product folder, or pass 'Archives', false, to avoid it.
%     - The function reports; it never repairs. Deleting or refetching
%       a bad file is a decision for the caller.
%
%   ERRORS
%     gracefoReading:verifyDataPool:poolNotFound
%       poolFolder is not an existing folder
%     gracefoReading:verifyDataPool:manifestNotFound
%       a file named in 'Manifests' does not exist
%     gracefoReading:verifyDataPool:noManifest
%       no manifest was found in the pool or its archives and none was
%       given
%     gracefoReading:verifyDataPool:cacheNotWritable
%       no cache folder can be written for an archive
%
%   WARNINGS
%     gracefoReading:verifyDataPool:verificationFailed  at least one row
%                                                       is not OK
%     gracefoReading:verifyDataPool:manifestLineUnparsable  line matched
%                                                       neither format
%     gracefoReading:verifyDataPool:unknownAlgorithm    digest length
%                                                       names no algorithm
%     gracefoReading:verifyDataPool:hashingUnavailable  no JVM or no
%                                                       such digest
%     gracefoReading:verifyDataPool:unreadableArchive   an archive cannot
%                                                       be opened; it is
%                                                       reported UNREADABLE
%
%   EXAMPLES
%     % 1. verify the whole pool
%     pool = gracefoReading.dataPool();
%     [rep, sum1] = gracefoReading.verifyDataPool(pool, 'Progress', true);
%     disp(rep(rep.status ~= "OK", :));
%     fprintf('%d of %d file(s) verified\n', sum1.numOk, sum1.numChecked);
%
%     % 2. one year of GRACE-FO Level-1B archives, each against its own list
%     rep = gracefoReading.verifyDataPool(fullfile(pool, 'GRACEFO', 'L1B', ...
%         'RL04', '2020'));
%
%     % 3. one month, against the manifest written beside it
%     m = fullfile(pool, 'GRACEFO', 'L1B', 'RL04', '2020', ...
%         'SHA256SUMS_2020-01.txt');
%     rep = gracefoReading.verifyDataPool(fileparts(m), 'Manifests', m, ...
%         'ReportUnlisted', false);
%
%     % 4. fail a batch job on the first bad file
%     [~, s] = gracefoReading.verifyDataPool(pool);
%     assert(s.ok, 'Pool %s failed verification: %d mismatch(es).', ...
%         pool, s.numMismatch);
%
%   See also gracefoReading.findL1bFiles, gracefoReading.findItsgFiles,
%            gracefoReading.readL1b, gracefoReading.poolFiles
%
%   Toolbox:  gracefoReading v2.5.0
%   Created:  2026-09-22
%   Updated:  2026-12-01
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    poolFolder (1,1) string
    options.Manifests (1,:) string = string.empty
    options.Recursive (1,1) logical = true
    options.ReportUnlisted (1,1) logical = true
    options.Progress (1,1) logical = false
    options.Archives (1,1) logical = true
end

if ~isfolder(poolFolder)
    error('gracefoReading:verifyDataPool:poolNotFound', ...
        'Pool folder "%s" does not exist or is not a folder.', poolFolder);
end
poolFolder = string(localFullPath(poolFolder));
caches = localCaches(poolFolder);

manifests = localResolveManifests(poolFolder, options, caches);

R = localNoRows();
noJvm = false;
for m = 1:numel(manifests)
    [R, noJvm] = localVerifyManifest(R, manifests(m), manifests(m), "", ...
        @(t) t, noJvm, options.Progress);
end

% The archives as downloaded (docs/DATA_POOL.md section 2): each is
% extracted into the cache and verified against the checksum list it
% holds itself.
covered = strings(0, 1);              % archives whose own list was read
innerAll = strings(0, 1);
if options.Archives && isempty(options.Manifests)
    for a = localArchives(poolFolder, options.Recursive, caches)'
        try
            [folder, members] = gracefoReading.internal.extractArchive( ...
                a, "", "verifyDataPool");
        catch err
            if ~endsWith(err.identifier, ':unreadableArchive')
                rethrow(err);
            end
            warning('gracefoReading:verifyDataPool:unreadableArchive', ...
                '%s It is reported UNREADABLE.', err.message);
            R = localAddRow(R, a, "", "", "UNREADABLE", "", "", localBytes(a), a, a);
            covered(end+1, 1) = lower(a); %#ok<AGROW>
            continue
        end
        show = @(t) a + "/" + strrep(extractAfter(t, strlength(folder) + 1), filesep, "/");
        inner = members(localIsManifestName(regexprep(members, '^.*[\\/]', '')));
        if isempty(inner)
            continue                  % the archive itself is UNLISTED below
        end
        covered(end+1, 1) = lower(a); %#ok<AGROW>
        innerAll = [innerAll; inner(:)]; %#ok<AGROW>
        for mf = inner(:)'
            [R, noJvm] = localVerifyManifest(R, mf, show(mf), a, show, noJvm, ...
                options.Progress);
        end
        if options.ReportUnlisted
            rest = members(~ismember(lower(members), [lower(R.real); lower(inner)]));
            for t = rest(:)'
                R = localAddRow(R, show(t), "", "", "UNLISTED", "", "", ...
                    localBytes(t), a, t);
            end
        end
    end
end

if isempty(manifests) && isempty(innerAll)
    if options.Recursive
        how = "the pool and its sub-folders";
    else
        how = "the pool folder itself";
    end
    error('gracefoReading:verifyDataPool:noManifest', ...
        ['No checksum manifest found in %s (searched %s, and the archives ', ...
         'there, for %s). Supply one with the ''Manifests'' option, or record ', ...
         'one beside the data.'], poolFolder, how, strjoin(localPatterns(), ', '));
end

if options.ReportUnlisted
    pool = localPoolFiles(poolFolder, options.Recursive, caches);
    pool = setdiff(pool, manifests, 'stable');          % a manifest is not data
    isNew = ~ismember(lower(pool), [lower(R.real); covered]);
    for k = find(isNew(:))'
        R = localAddRow(R, pool(k), "", "", "UNLISTED", "", "", ...
            localBytes(pool(k)), "", pool(k));
    end
end

status = R.status;
report = table(R.file, R.manifest, R.algorithm, R.status, R.expected, R.actual, ...
    R.bytes, R.archive, 'VariableNames', {'file', 'manifest', 'algorithm', ...
    'status', 'expected', 'actual', 'bytes', 'archive'});

summary = struct();
summary.pool          = poolFolder;
summary.manifests     = [manifests(:); innerAll(:)];
summary.numManifests  = numel(summary.manifests);
summary.numChecked    = sum(status ~= "UNLISTED");
summary.numOk         = sum(status == "OK");
summary.numMismatch   = sum(status == "MISMATCH");
summary.numMissing    = sum(status == "MISSING");
summary.numUnreadable = sum(status == "UNREADABLE");
summary.numUnlisted   = sum(status == "UNLISTED");
summary.ok = summary.numMismatch == 0 && summary.numMissing == 0 && ...
             summary.numUnreadable == 0;

% An UNLISTED file is not a failure - the source published nothing to
% check it against - so it does not clear summary.ok. It is still said
% out loud, because a pool with no manifest at all would otherwise
% return a clean verdict over nothing.
if ~summary.ok
    warning('gracefoReading:verifyDataPool:verificationFailed', ...
        ['Pool %s: %d of %d checked file(s) verified; %d mismatch(es), ', ...
         '%d missing, %d unreadable (%d unlisted) against %d manifest(s).'], ...
        poolFolder, summary.numOk, summary.numChecked, summary.numMismatch, ...
        summary.numMissing, summary.numUnreadable, summary.numUnlisted, ...
        summary.numManifests);
end
end

% ========================================================================
function R = localNoRows()
z = strings(0, 1);
R = struct('file', z, 'manifest', z, 'algorithm', z, 'status', z, ...
    'expected', z, 'actual', z, 'bytes', zeros(0, 1), 'archive', z, 'real', z);
end

function R = localAddRow(R, file, manifest, algorithm, status, expected, actual, ...
        bytes, archive, real)
R.file(end+1, 1) = file;
R.manifest(end+1, 1) = manifest;
R.algorithm(end+1, 1) = algorithm;
R.status(end+1, 1) = status;
R.expected(end+1, 1) = expected;
R.actual(end+1, 1) = actual;
R.bytes(end+1, 1) = bytes;
R.archive(end+1, 1) = archive;
R.real(end+1, 1) = real;
end

function b = localBytes(f)
d = dir(f);
if isempty(d)
    b = NaN;
else
    b = d(1).bytes;
end
end

function [R, noJvm] = localVerifyManifest(R, mf, label, archive, show, noJvm, progress)
% One row per entry of one manifest; names resolve against its folder.
base = string(fileparts(mf));
[entries, badLines] = gracefoReading.internal.parseChecksumManifest(mf);
if ~isempty(badLines)
    warning('gracefoReading:verifyDataPool:manifestLineUnparsable', ...
        ['%d line(s) of %s match neither the "<hex>  <name>" nor the ', ...
         '"ALGO (<name>) = <hex>" format and were skipped: line(s) %s.'], ...
        numel(badLines), label, strjoin(string(badLines), ', '));
end
if progress
    fprintf('%s: %d entry/entries\n', label, numel(entries.name));
end
for e = 1:numel(entries.name)
    target = string(fullfile(base, strrep(entries.name(e), "/", filesep)));
    shown = show(target);
    if ~isfile(target)
        R = localAddRow(R, shown, label, entries.algorithm(e), "MISSING", ...
            entries.digest(e), "", NaN, archive, target);
        continue
    end
    bytes = localBytes(target);
    if strlength(entries.algorithm(e)) == 0
        warning('gracefoReading:verifyDataPool:unknownAlgorithm', ...
            ['%s lists %s with a %d-digit digest, which names no known ', ...
             'algorithm; the file was not verified.'], ...
            label, entries.name(e), strlength(entries.digest(e)));
        R = localAddRow(R, shown, label, "", "UNREADABLE", ...
            entries.digest(e), "", bytes, archive, target);
        continue
    end
    [dig, reason] = gracefoReading.internal.fileDigest(target, entries.algorithm(e));
    if strlength(dig) == 0
        if ~noJvm
            warning('gracefoReading:verifyDataPool:hashingUnavailable', ...
                'Could not hash %s: %s. Affected files are reported UNREADABLE.', ...
                target, reason);
            noJvm = true;
        end
        R = localAddRow(R, shown, label, entries.algorithm(e), "UNREADABLE", ...
            entries.digest(e), "", bytes, archive, target);
        continue
    end
    if dig == entries.digest(e)
        st = "OK";
    else
        st = "MISMATCH";
    end
    R = localAddRow(R, shown, label, entries.algorithm(e), st, ...
        entries.digest(e), dig, bytes, archive, target);
end
end

% ========================================================================
function p = localPatterns()
p = ["SHA256SUMS*.txt", "MD5SUMS*.txt", "MANIFEST.sha256", "*.sha256", "*.md5"];
end

function tf = localIsManifestName(names)
% Inside an archive the checksum list keeps whatever name its producer
% gave it, which could not be inspected here: any member whose name
% names a digest or a checksum list is read as one.
tf = ~cellfun(@isempty, regexpi(cellstr(names), ...
    '(md5|sha-?(1|256|384|512)|checksum|sums?\.|manifest)', 'once'));
tf = tf(:);
end

function c = localCaches(poolFolder)
% Extraction caches, never data: <poolFolder>/cache and <pool>/cache.
c = string(fullfile(poolFolder, 'cache'));
pool = gracefoReading.internal.resolvePool("");
if strlength(pool) > 0 && isfolder(pool)
    c(end+1) = string(fullfile(gracefoReading.dataPool('DataPool', pool), 'cache'));
end
c = unique(c + filesep);
end

function tf = localInCache(files, caches)
tf = false(size(files));
for c = caches(:)'
    tf = tf | startsWith(lower(files), lower(c));
end
end

function manifests = localResolveManifests(poolFolder, options, caches)
% Explicit list, or the documented search patterns over the pool.
if ~isempty(options.Manifests)
    manifests = strings(0, 1);
    for k = 1:numel(options.Manifests)
        if ~isfile(options.Manifests(k))
            error('gracefoReading:verifyDataPool:manifestNotFound', ...
                'Manifest "%s" does not exist.', options.Manifests(k));
        end
        manifests(end+1, 1) = string(localFullPath(options.Manifests(k))); %#ok<AGROW>
    end
    return
end
manifests = strings(0, 1);
for p = localPatterns()
    manifests = [manifests; localFind(poolFolder, p, options.Recursive)]; %#ok<AGROW>
end
manifests = unique(manifests, 'stable');
manifests = manifests(~localInCache(manifests, caches));
end

function a = localArchives(poolFolder, recursive, caches)
a = strings(0, 1);
for p = ["*.tgz", "*.tar.gz", "*.tar", "*.zip"]
    a = [a; localFind(poolFolder, p, recursive)]; %#ok<AGROW>
end
a = unique(a);
a = a(~localInCache(a, caches));
end

function f = localFind(folder, pattern, recursive)
if recursive
    hits = dir(fullfile(folder, '**', pattern));
else
    hits = dir(fullfile(folder, pattern));
end
hits = hits(~[hits.isdir]);
if isempty(hits)
    f = strings(0, 1);
    return
end
f = string(fullfile({hits.folder}, {hits.name}))';
end

% ========================================================================
function files = localPoolFiles(poolFolder, recursive, caches)
% Every regular file of the pool, as full paths; the caches excluded.
files = localFind(poolFolder, '*', recursive);
files = files(~localInCache(files, caches));
end

% ========================================================================
function p = localFullPath(p)
% Absolute path, from dir's own folder field rather than by cd-ing into
% the target: a function that changes the working directory to answer a
% question is one interrupt away from leaving the caller somewhere else.
if isfolder(p)
    info = dir(fullfile(p, '.'));
    if ~isempty(info)
        p = string(info(1).folder);
    end
    return
end
info = dir(p);
if ~isempty(info)
    p = string(fullfile(info(1).folder, info(1).name));
end
end
