function rec = fetchArchive(url, folder, options)
%FETCHARCHIVE  Download one file into a pool folder, verify it, unpack it.
%
%   SYNTAX
%     rec = gracefoReading.internal.fetchArchive(url, folder)
%     rec = gracefoReading.internal.fetchArchive(url, folder, Name, Value)
%
%   DESCRIPTION
%     The one download path of the toolbox: gracefoReading.fetchL1b,
%     gracefoReading.fetchKinematicOrbit, gracefoReading.fetchAeiLri1b
%     and setupGraceFOReading's test-data step all call it, so the
%     rules of docs/DATA_POOL.md section 2 live in one place:
%
%       - an archive (.tgz, .tar.gz, .tar) is unpacked into folder and
%         the archive itself is not kept;
%       - any other file (a .gz product, which the readers read
%         compressed) is kept as it was served, under its upstream name;
%         a .gz file must decode (gunzip into the temporary folder)
%         before it is kept, the one check a product without a
%         published digest gets;
%       - nothing that is already in folder is overwritten: a file with
%         the same SHA-256 is left as it is, a different one is kept
%         and reported as a conflict.
%
%     Digests are checked wherever one is recorded, before anything is
%     moved into folder: the SHA-256 of the download when the caller
%     gives one ('Sha256'), and the MD5 list an ISDC archive carries as
%     its member "checksum". That member is kept beside the data under
%     'ChecksumName'. An archive that carries no checksum gets one
%     written: SHA256SUMS_<archive>.txt with the SHA-256 of every file
%     it yielded, which gracefoReading.verifyDataPool reads later.
%
%     Before downloading, the function decides whether the download is
%     needed at all (see 'Expect'); 'CheckOnly' returns that decision
%     without downloading, which is how setupGraceFOReading states the
%     size of what it is about to fetch. Internal function - the public
%     interface is gracefoReading.fetchL1b.
%
%   INPUT
%     url - string, 1x1
%                https URL of the file. Its last path element is the
%                upstream file name unless 'Name' gives it.
%                Required, positional.
%     folder - string, 1x1
%                Absolute pool folder the file belongs in; created when
%                absent. Required, positional.
%     'Sha256' - string, 1x1
%                Lowercase hex SHA-256 of the download.
%                Default: "" (no digest recorded for the download).
%     'Expect' - string, [E x 1]
%                File names (relative to folder) whose presence means
%                the download is not needed. For a kept file with a
%                'Sha256', presence also requires that digest.
%                Default: strings(0,1) (decided from the archive's
%                checksum file or manifest already in folder).
%     'ChecksumName' - string, 1x1
%                Name under which an archive's member "checksum" is kept.
%                Default: "checksum".
%     'Downloader' - function_handle | [], 1x1
%                Called as downloader(url, file) and must leave the
%                served bytes in file. Tests inject one; nothing else
%                should need to.
%                Default: [] (websave with a 300 s timeout).
%     'Name' - string, 1x1
%                Upstream file name, for a URL whose last element is not
%                it (a CKAN resource, a member of an archive already
%                downloaded). Default: "" (the URL's last path element).
%     'CheckOnly' - logical, 1x1
%                Decide present or missing, download nothing.
%                Options: true | false. Default: false.
%
%   OUTPUT
%     rec - struct, 1x1
%                  url        string, the URL
%                  folder     string, the folder
%                  name       string, the upstream file name
%                  status     string, "present" (nothing downloaded),
%                             "missing" (CheckOnly), or "downloaded"
%                  files      string [F x 1], the files of this download
%                             now in folder (relative names)
%                  verified   string, which digests were checked
%                  conflicts  string [C x 1], files left as they were
%                             because folder held different bytes
%
%   ACCURACY AND LIMITATIONS
%     - "present" is decided from names (and, for a kept file with a
%       recorded digest, its SHA-256); unpacked members are not
%       re-hashed on every call. gracefoReading.verifyDataPool re-checks
%       a pool against the kept checksum files when that is wanted.
%     - An archive member whose path leaves the extraction folder
%       ("..", an absolute name) is refused, and nothing is moved.
%     - The download is held in a temporary folder until it is
%       verified, so a failed or refused download leaves folder as it
%       was. Disk space for the archive and its contents is needed
%       there, twice the archive size at most.
%
%   ERRORS
%     gracefoReading:fetchArchive:downloadFailed        the downloader
%                                         raised, or left no file
%     gracefoReading:fetchArchive:digestMismatch        the download's
%                                         SHA-256 differs from 'Sha256'
%     gracefoReading:fetchArchive:memberDigestMismatch  an unpacked file
%                                         differs from the archive's
%                                         checksum list, or is missing
%     gracefoReading:fetchArchive:checksumUnreadable    the archive's
%                                         checksum list has lines that
%                                         are not "<digest>  <name>"
%     gracefoReading:fetchArchive:unsafeMember          an archive member
%                                         would land outside folder
%     gracefoReading:fetchArchive:corruptGzip           a kept .gz file
%                                         does not decode
%
%   WARNINGS
%     gracefoReading:fetchArchive:conflict   folder already held a file
%                                         of that name with different
%                                         bytes; the existing file is kept
%
%   EXAMPLE
%     % internal use only; called by gracefoReading.fetchL1b:
%     rec = gracefoReading.internal.fetchArchive(url, dayFolder, ...
%         'ChecksumName', "checksum.noLRI.md5");
%
%   See also gracefoReading.fetchL1b, gracefoReading.verifyDataPool
%
%   Toolbox:  gracefoReading v1.7.0
%   Created:  2026-11-28
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    url (1,1) string
    folder (1,1) string
    options.Sha256 (1,1) string = ""
    options.Expect (:,1) string = strings(0, 1)
    options.ChecksumName (1,1) string = "checksum"
    options.Downloader = []
    options.Name (1,1) string = ""
    options.CheckOnly (1,1) logical = false
end

name = options.Name;
if strlength(name) == 0
    name = localUrlName(url);
end
[isArchive, base] = localArchiveBase(name);
manifestName = "SHA256SUMS_" + base + ".txt";

rec = struct('url', url, 'folder', folder, 'name', name, ...
    'status', "missing", 'files', strings(0, 1), ...
    'verified', "", 'conflicts', strings(0, 1));

% ---- is the download needed at all?
[present, files, verified] = localPresent(folder, name, isArchive, ...
    options, manifestName);
if present
    rec.status = "present";
    rec.files = files;
    rec.verified = verified;
    return
end
if options.CheckOnly
    return
end

% ---- download into a private temporary folder
tmp = string(tempname);
mkdir(tmp);
cleanTmp = onCleanup(@() localRemove(tmp));
download = fullfile(tmp, name);
downloader = options.Downloader;
if isempty(downloader)
    downloader = @localWebsave;
end
try
    downloader(url, download);
catch err
    error('gracefoReading:fetchArchive:downloadFailed', ...
        'Download of %s failed: %s', url, err.message);
end
if ~isfile(download)
    error('gracefoReading:fetchArchive:downloadFailed', ...
        'Download of %s left no file.', url);
end

checks = strings(0, 1);
if strlength(options.Sha256) > 0
    got = gracefoReading.internal.fileDigest(download, "SHA-256");
    if got ~= lower(options.Sha256)
        error('gracefoReading:fetchArchive:digestMismatch', ...
            ['The download of %s has SHA-256 %s, but %s is recorded; ', ...
             'nothing was written to %s.'], url, got, options.Sha256, folder);
    end
    checks(end+1) = "SHA-256 of the download";
end

% ---- unpack (or keep) and verify the members, still in tmp
if isArchive
    unpacked = fullfile(tmp, "x");
    mkdir(unpacked);
    untar(download, unpacked);
    rel = localRelativeFiles(unpacked);
    [rel, checks, written] = localVerifyMembers(unpacked, rel, checks, ...
        options.ChecksumName, manifestName, url);
    source = unpacked;
else
    rel = name;
    source = tmp;
    written = strings(0, 1);
    if endsWith(name, ".gz")
        try
            gunzip(char(download), char(fullfile(tmp, "gz")));
        catch err
            error('gracefoReading:fetchArchive:corruptGzip', ...
                '%s does not decode as gzip (%s); nothing was written to %s.', ...
                url, err.message, folder);
        end
        checks(end+1) = "gzip stream decodes";
    end
end

% ---- move into folder, never overwriting
if ~isfolder(folder)
    mkdir(folder);
end
conflicts = strings(0, 1);
for k = 1:numel(rel)
    from = fullfile(source, rel(k));
    to = fullfile(folder, rel(k));
    if isfile(to)
        if gracefoReading.internal.fileDigest(to, "SHA-256") ~= ...
                gracefoReading.internal.fileDigest(from, "SHA-256")
            conflicts(end+1, 1) = rel(k); %#ok<AGROW>
        end
        continue
    end
    toFolder = fileparts(to);
    if ~isfolder(toFolder)
        mkdir(toFolder);
    end
    movefile(from, to);
end
for k = 1:numel(written)
    % a written manifest is ours, not upstream's: it is kept unless one
    % of the same name is already there
    to = fullfile(folder, written(k));
    if ~isfile(to)
        movefile(fullfile(source, written(k)), to);
    end
end
if ~isempty(conflicts)
    warning('gracefoReading:fetchArchive:conflict', ...
        ['%s already holds %d file(s) of %s with different bytes; the ', ...
         'existing file(s) were kept: %s'], folder, numel(conflicts), ...
        name, strjoin(conflicts, ", "));
end

rec.status = "downloaded";
rec.files = [rel; written];
rec.verified = localJoin(checks);
rec.conflicts = conflicts;
end

% -------------------------------------------------------------------------
function [present, files, verified] = localPresent(folder, name, isArchive, ...
        options, manifestName)
present = false;
files = strings(0, 1);
verified = "";
if ~isfolder(folder)
    return
end
if ~isempty(options.Expect)
    files = options.Expect;
    if ~all(arrayfun(@(f) isfile(fullfile(folder, f)), files))
        return
    end
    if ~isArchive && strlength(options.Sha256) > 0
        for k = 1:numel(files)
            if gracefoReading.internal.fileDigest(fullfile(folder, files(k)), ...
                    "SHA-256") ~= lower(options.Sha256)
                return
            end
        end
        verified = "SHA-256 of the file in the pool";
    end
    present = true;
    return
end
if ~isArchive
    files = name;
    present = isfile(fullfile(folder, name));
    return
end
% an archive without Expect: its kept checksum list or written manifest
% says what it yielded
for marker = [options.ChecksumName, manifestName]
    m = fullfile(folder, marker);
    if ~isfile(m)
        continue
    end
    entries = gracefoReading.internal.parseChecksumManifest(m);
    if isempty(entries.name)
        continue
    end
    if all(arrayfun(@(f) isfile(fullfile(folder, f)), entries.name))
        present = true;
        files = [entries.name; marker];
        return
    end
end
end

function [rel, checks, written] = localVerifyMembers(unpacked, rel, checks, ...
        checksumName, manifestName, url)
written = strings(0, 1);
isChecksum = rel == "checksum";
if any(isChecksum)
    list = fullfile(unpacked, "checksum");
    [entries, bad] = gracefoReading.internal.parseChecksumManifest(list);
    if ~isempty(bad) || isempty(entries.name)
        error('gracefoReading:fetchArchive:checksumUnreadable', ...
            'The checksum list of %s is not "<digest>  <name>" (lines %s).', ...
            url, mat2str(bad(:)'));
    end
    for k = 1:numel(entries.name)
        f = fullfile(unpacked, entries.name(k));
        if ~isfile(f)
            error('gracefoReading:fetchArchive:memberDigestMismatch', ...
                '%s lists %s, which the archive does not contain.', ...
                url, entries.name(k));
        end
        got = gracefoReading.internal.fileDigest(f, entries.algorithm(k));
        if got ~= entries.digest(k)
            error('gracefoReading:fetchArchive:memberDigestMismatch', ...
                ['%s: %s has %s %s, the archive''s checksum list says %s; ', ...
                 'nothing was written.'], url, entries.name(k), ...
                entries.algorithm(k), got, entries.digest(k));
        end
    end
    checks(end+1) = sprintf("%s of %d member(s), from the archive's checksum list", ...
        strjoin(unique(entries.algorithm), "/"), numel(entries.name));
    if checksumName ~= "checksum"
        movefile(list, fullfile(unpacked, checksumName));
        rel(isChecksum) = checksumName;
    end
else
    % no list upstream: write one, so the pool can be verified later
    lines = strings(numel(rel), 1);
    for k = 1:numel(rel)
        lines(k) = gracefoReading.internal.fileDigest( ...
            fullfile(unpacked, rel(k)), "SHA-256") + "  " + rel(k);
    end
    fid = fopen(fullfile(unpacked, manifestName), 'w');
    fprintf(fid, '%s\n', lines);
    fclose(fid);
    written = manifestName;
    checks(end+1) = "none recorded upstream; SHA-256 manifest written";
end
end

function rel = localRelativeFiles(root)
d = dir(fullfile(root, '**', '*'));
d = d(~[d.isdir]);
rootFull = string(root);
rel = strings(numel(d), 1);
for k = 1:numel(d)
    full = string(fullfile(d(k).folder, d(k).name));
    if ~startsWith(full, rootFull + filesep)
        error('gracefoReading:fetchArchive:unsafeMember', ...
            'An archive member landed outside the extraction folder: %s', full);
    end
    rel(k) = extractAfter(full, strlength(rootFull) + 1);
    if any(split(rel(k), ["/", "\"]) == "..")
        error('gracefoReading:fetchArchive:unsafeMember', ...
            'An archive member has a ".." path element: %s', rel(k));
    end
end
rel = sort(rel);
end

function name = localUrlName(url)
parts = split(extractBefore(url + "?", "?"), "/");
name = parts(end);
end

function [isArchive, base] = localArchiveBase(name)
isArchive = true;
if endsWith(name, ".tar.gz")
    base = extractBefore(name, strlength(name) - 6);
elseif endsWith(name, ".tgz") || endsWith(name, ".tar")
    base = extractBefore(name, strlength(name) - 3);
else
    isArchive = false;
    base = name;
end
end

function localWebsave(url, file)
websave(file, url, weboptions('Timeout', 300));
end

function s = localJoin(parts)
if isempty(parts)
    s = "none recorded";
else
    s = strjoin(parts, "; ");
end
end

function localRemove(p)
if isfolder(p)
    rmdir(p, 's');
end
end
