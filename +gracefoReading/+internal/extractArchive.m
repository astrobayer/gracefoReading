function [folder, members] = extractArchive(archive, pool, caller)
%EXTRACTARCHIVE  Extract a pool archive into the cache once, and list its members.
%
%   SYNTAX
%     [folder, members] = gracefoReading.internal.extractArchive(archive, pool, caller)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for opening an archive of the pool
%     (docs/DATA_POOL.md section 2, revised 2026-12-01: every file
%     stays as it was downloaded and the readers open archives
%     themselves). The archive is extracted into
%
%       <pool>/cache/gracefoReading/<path of the archive below the pool>/
%
%     and reused while the archive is unchanged: a marker file in that
%     folder records the archive's size in bytes and its modification
%     datenum, and the archive is extracted again when either differs.
%     Where that folder cannot be written, the same relative path below
%     fullfile(tempdir, "astrobayer-cache", "gracefoReading") is used.
%     An archive that does not lie below the pool is cached below
%     tempdir as well, under "external/" and its absolute path. Nothing
%     is ever written into a product folder.
%
%     .tgz, .tar.gz and .tar are opened with untar, .zip with unzip
%     (base MATLAB only). Archives found among the extracted files are
%     extracted in turn, each into the folder it lies in, so a .zip that
%     holds monthly .tgz files ends as one tree of members. The
%     archive's internal folder structure is not assumed: callers find
%     members by name, recursively.
%
%     An archive that cannot be opened, or that holds no file, is
%     refused with an error naming it, and the half-written cache folder
%     is removed; nothing degrades silently. Internal function - the
%     public interfaces are gracefoReading.poolFiles,
%     gracefoReading.findL1bFiles and gracefoReading.verifyDataPool.
%
%   INPUT
%     archive - string, 1x1
%                Path of the archive file. Required, positional.
%     pool - string, 1x1
%                Pool root; "" resolves it as gracefoReading.dataPool
%                does, and no pool at all sends the cache below tempdir.
%                Required, positional.
%     caller - string, 1x1
%                Name of the public function, used in the error
%                identifier gracefoReading:<caller>:unreadableArchive.
%                Required, positional.
%
%   OUTPUT
%     folder - string, 1x1
%                The cache folder of the archive.
%     members - string, [M x 1]
%                Absolute paths of every extracted file (nested archives
%                included, the marker excluded), sorted.
%
%   ACCURACY AND LIMITATIONS
%     - The reuse test is size and modification time, not a digest: an
%       archive replaced by one of the same size within the same
%       timestamp resolution is not seen as changed. Deleting the cache
%       folder always forces a fresh extraction.
%     - Two MATLAB sessions extracting the same archive at the same
%       moment are not coordinated.
%     - Nested archives are followed four levels deep.
%
%   ERRORS
%     gracefoReading:<caller>:unreadableArchive  the archive does not
%                                     exist, cannot be opened or holds
%                                     no file
%     gracefoReading:<caller>:cacheNotWritable   neither the pool's
%                                     cache nor the tempdir cache can be
%                                     written
%
%   EXAMPLE
%     % internal use only; called by gracefoReading.poolFiles:
%     [d, m] = gracefoReading.internal.extractArchive(a, pool, "poolFiles");
%
%   See also gracefoReading.poolFiles, gracefoReading.findL1bFiles,
%            gracefoReading.verifyDataPool, untar, unzip
%
%   Toolbox:  gracefoReading v2.3.0
%   Created:  2026-12-01
%   Updated:  2026-12-01
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    archive (1,1) string
    pool (1,1) string
    caller (1,1) string
end

idBad = "gracefoReading:" + caller + ":unreadableArchive";
info = dir(archive);
if isempty(info) || numel(info) ~= 1 || info(1).isdir
    error(idBad, 'The archive "%s" does not exist.', archive);
end
archive = string(fullfile(info(1).folder, info(1).name));
stamp = sprintf('bytes=%d\ndatenum=%.10f\n', info(1).bytes, info(1).datenum);

[primary, fallback] = localCacheFolders(archive, pool);
folder = "";
for cand = unique([primary, fallback], 'stable')
    if localMarkerMatches(cand, stamp)
        folder = cand;
        break
    end
end
if folder == ""
    for cand = unique([primary, fallback], 'stable')
        if localWritable(cand)
            folder = cand;
            break
        end
    end
    if folder == ""
        error("gracefoReading:" + caller + ":cacheNotWritable", ...
            'Neither %s nor %s can be written; "%s" cannot be extracted.', ...
            primary, fallback, archive);
    end
    localExtract(archive, folder, idBad);
    fid = fopen(fullfile(folder, localMarker()), 'w');
    fwrite(fid, stamp, 'char');
    fclose(fid);
end
members = localMembers(folder);
end

% ========================================================================
function [primary, fallback] = localCacheFolders(archive, pool)
tmpRoot = string(fullfile(tempdir, "astrobayer-cache", "gracefoReading"));
root = "";
try
    root = gracefoReading.dataPool('DataPool', pool);
catch
    % no pool set or none that exists: the cache goes below tempdir
end
rel = "";
if strlength(root) > 0
    a = archive;
    r = root + filesep;
    if ispc
        a = lower(a);
        r = lower(r);
    end
    if startsWith(a, r)
        rel = extractAfter(archive, strlength(r));
    end
end
if strlength(rel) > 0
    primary = string(fullfile(root, "cache", "gracefoReading", rel));
    fallback = string(fullfile(tmpRoot, rel));
else
    ext = regexprep(archive, '^[\\/]+', '');
    ext = strrep(ext, ":", "");
    primary = string(fullfile(tmpRoot, "external", ext));
    fallback = primary;
end
end

function tf = localMarkerMatches(folder, stamp)
m = fullfile(folder, localMarker());
tf = isfile(m) && strcmp(fileread(m), stamp);
end

function tf = localWritable(folder)
tf = false;
if ~isfolder(folder)
    [ok, ~] = mkdir(folder);
    if ~ok
        return
    end
end
probe = fullfile(folder, ".write-probe");
fid = fopen(probe, 'w');
if fid < 0
    return
end
fclose(fid);
delete(probe);
tf = true;
end

function localExtract(archive, folder, idBad)
% A stale extraction is removed first, so no member of an older version
% of the archive survives the new one.
old = dir(folder);
old = old(~ismember({old.name}, {'.', '..'}));
for k = 1:numel(old)
    p = fullfile(old(k).folder, old(k).name);
    if old(k).isdir
        rmdir(p, 's');
    else
        delete(p);
    end
end
try
    localUnpack(archive, folder);
    done = strings(0, 1);
    for depth = 1:4
        nested = localNested(folder);
        nested = setdiff(nested, done, 'stable');
        if isempty(nested)
            break
        end
        for n = nested(:)'
            localUnpack(n, string(fileparts(n)));
            done(end+1, 1) = n; %#ok<AGROW>
        end
    end
catch err
    localRemove(folder);
    error(idBad, ['The archive "%s" cannot be opened (%s). Download it again; ', ...
        'nothing was extracted.'], archive, err.message);
end
if isempty(localMembers(folder))
    localRemove(folder);
    error(idBad, 'The archive "%s" holds no file.', archive);
end
end

function localUnpack(a, out)
low = lower(a);
if endsWith(low, ".zip")
    unzip(a, out);
elseif endsWith(low, [".tgz", ".tar.gz", ".tar"])
    untar(a, out);
else
    error('gracefoReading:extractArchive:notAnArchive', ...
        '%s is not a .tgz, .tar.gz, .tar or .zip file.', a);
end
end

function n = localNested(folder)
n = strings(0, 1);
for pat = ["*.tgz", "*.tar.gz", "*.tar", "*.zip"]
    d = dir(fullfile(folder, '**', pat));
    d = d(~[d.isdir]);
    if isempty(d)
        continue
    end
    n = [n; string(fullfile({d.folder}, {d.name}))']; %#ok<AGROW>
end
n = unique(n);
end

function m = localMembers(folder)
d = dir(fullfile(folder, '**', '*'));
d = d(~[d.isdir]);
d = d(~strcmp({d.name}, localMarker()));
if isempty(d)
    m = strings(0, 1);
    return
end
m = sort(string(fullfile({d.folder}, {d.name}))');
m = m(:);
end

function localRemove(folder)
try
    if isfolder(folder)
        rmdir(folder, 's');
    end
catch
    % best effort: a folder that cannot be removed is overwritten next time
end
end

function n = localMarker()
% The marker that records which archive bytes the folder holds.
n = '.gracefoReading-extracted.txt';
end
