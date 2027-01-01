function [folder, members] = extractArchive(archive, pool, caller, products)
%EXTRACTARCHIVE  Extract a pool archive into the cache once, and list its members.
%
%   SYNTAX
%     [folder, members] = gracefoReading.internal.extractArchive(archive, pool, caller)
%     [folder, members] = gracefoReading.internal.extractArchive(archive, pool, caller, products)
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
%     ONLY WHAT IS ASKED FOR STAYS (6.2.0). With products the cache keeps
%     the members of these products, and with them the small ones of an
%     orbit and its ranging (localCompanions), so that reading a day opens
%     its archive once. All other members are deleted before the folder is
%     installed: a day of GRACE-FO Level-1B holds 0.9 GB, of which the
%     orbit and the ranging are a tenth. The marker names the products kept. A product asked for later
%     is added from the archive; members already there are never removed
%     or replaced, so other callers can go on reading them. Without
%     products everything is kept, as is a folder extracted before 6.2.0.
%
%     CONCURRENT CALLERS ARE SAFE (2.3.1, lgdToolbox F423). The archive
%     is never extracted into the cache folder itself: each caller
%     extracts into a private sibling folder <folder>.part-<unique>,
%     writes the marker there, and installs it with one rename. A caller
%     that finds the folder installed with a matching marker discards its
%     own copy; a stale or half-written folder is first renamed aside and
%     then removed. So parallel workers that open the same archive of a
%     fresh pool at once each get the complete members, and none writes
%     into a folder another one is reading.
%
%     An archive that cannot be opened, or that holds no file, is
%     refused with an error naming it, and the half-written private
%     folder is removed; nothing degrades silently. Internal function - the
%     public interfaces are gracefoReading.poolFiles,
%     gracefoReading.findL1bFiles and gracefoReading.verifyDataPool.
%
%   INPUT
%     archive - string, 1x1
%                Path of the archive file. Required, positional.
%     pool - string, 1x1
%                Absolute path of the data folder (pool root) whose
%                cache takes the extraction; "" sends the cache below
%                tempdir. It is never looked up from the environment
%                (4.0.0).
%                Required, positional.
%     caller - string, 1x1
%                Name of the public function, used in the error
%                identifier gracefoReading:<caller>:unreadableArchive.
%                Required, positional.
%     products - string, 1xP
%                Products whose members stay in the cache, e.g. "KBR1B": the
%                text before the first "_" of a member's name. "" keeps
%                every member. Default: "". Optional, positional.
%
%   OUTPUT
%     folder - string, 1x1
%                The cache folder of the archive.
%     members - string, [M x 1]
%                Absolute paths of every file in the cache folder, sorted:
%                every extracted file (nested archives included, the
%                marker excluded); with products, of those kept.
%
%   ACCURACY AND LIMITATIONS
%     - The reuse test is size and modification time, not a digest: an
%       archive replaced by one of the same size within the same
%       timestamp resolution is not seen as changed. Deleting the cache
%       folder always forces a fresh extraction.
%     - Callers that open the same archive at the same moment each
%       extract it once (the first to finish installs its copy): the
%       work is repeated, the result is not mixed. A caller killed during
%       its extraction leaves its <folder>.part-<unique> beside the cache
%       folder; it is not read and may be deleted.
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
%     a = [tempname, '.tgz'];                    % a one-member archive in tempdir
%     tar(a, 'TN-01_SOE.txt');
%     [d, m] = gracefoReading.internal.extractArchive(a, "", "poolFiles")
%     % d lies below tempdir; m(1) ends in TN-01_SOE.txt
%
%   See also gracefoReading.poolFiles, gracefoReading.findL1bFiles,
%            gracefoReading.verifyDataPool, untar, unzip
%
%   Toolbox:  gracefoReading v6.2.1
%   Created:  2026-12-01
%   Updated:  2027-01-01
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    archive (1,1) string
    pool (1,1) string
    caller (1,1) string
    products (1,:) string = ""
end
if any(products == "")
    products = "";                                        % every member
else
    products = unique([upper(products), localCompanions()]);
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
    if localMarkerState(cand, stamp, products) == "match"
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
    % F423: extract privately, then install by one rename
    [~, token] = fileparts(tempname);
    part = folder + ".part-" + token;
    localExtract(archive, part, idBad, products);
    localWriteMarker(part, stamp, products, token);
    localInstall(part, folder, stamp, token, idBad, archive, products);
end
members = localMembers(folder);
end

% ========================================================================
function localInstall(part, folder, stamp, token, idBad, archive, products)
% Rename the private extraction PART onto FOLDER, unless another caller
% installed a matching one first. Every install is one rename of a complete
% folder that already holds its marker, so an existing FOLDER without a
% matching marker is an older archive's (or a 2.3.0 half-written one) and is
% renamed aside and removed - after the marker is read once more, since
% another caller may have installed it a moment ago. The rename refuses an
% existing target (localRename), so no caller's copy ever appears inside
% another's folder. A FOLDER of the same archive that lacks some of PRODUCTS is
% added to instead. PART goes whatever happens.
cleanPart = onCleanup(@() localRemove(part));   % removes PART on every exit
[~, leaf, ext] = fileparts(part);
leaf = leaf + ext;
for attempt = 1:8
    % the five states of localMarkerState, each handled
    switch localMarkerState(folder, stamp, products)
        case "match"
            return
        case "unknown"
            pause(0.1);
        case "lacking"
            localAdd(part, folder, stamp, products, token);
        case "stale"
            localDiscardStale(folder, stamp, token, attempt);
        case "absent"
            if ~localRename(part, folder)
                % the fallback moved PART into a folder another caller had
                % just installed: remove it from there (if it is there)
                localRemove(fullfile(folder, leaf));
            end
    end
end
if localMarkerState(folder, stamp, products) ~= "match"
    error(idBad, 'The extraction of "%s" could not be installed in %s.', archive, folder);
end
end

function localAdd(part, folder, stamp, products, token)
% Move the members of PART that FOLDER lacks into it, then name the products of
% both in its marker. What is there stays untouched: another caller may be
% reading it, and it is of the same archive. Two callers adding at once may
% write the marker one over the other; the product it then misses is found
% missing by the next call that asks for it, and added again.
[~, kept] = localMarkerState(folder, stamp, products);
for m = localMembers(part)'
    target = folder + extractAfter(m, strlength(part));
    if isfile(target)
        continue
    end
    if ~isfolder(fileparts(target))
        [~, ~] = mkdir(fileparts(target));
    end
    [~, ~] = movefile(m, target);        % refused when another caller was faster
    if ~isfile(target)
        return                            % not writable: localInstall reports it
    end
end
if any(products == "")
    kept = "";
else
    kept = union(kept, products);
end
localWriteMarker(folder, stamp, kept, token);
end

function localWriteMarker(folder, stamp, products, token)
% The marker in one step, so that no caller reads half of it. Everything kept:
% the stamp alone, as before 6.2.0.
if ~any(products == "")
    stamp = stamp + "kept=" + strjoin(products, ",") + newline;
end
new = fullfile(folder, localMarker() + "." + token);
fid = fopen(new, 'w');
if fid < 0
    return                                % localInstall finds the marker unchanged
end
fwrite(fid, char(stamp), 'char');
fclose(fid);
[~, ~] = movefile(new, fullfile(folder, localMarker()), 'f');
localDelete(new);
end

function localDelete(file)
if isfile(file)
    delete(file);
end
end

function p = localCompanions()
% What an orbit, its accelerations and its ranging are read from: together a
% tenth of a day's archives.
p = ["ACC1B", "ACH1B", "ACT1B", "GNV1B", "KBR1B", "LRI1B", "MAS1B", "SCA1B", "THR1B"];
end

function localDiscardStale(folder, stamp, token, attempt)
% Rename a stale FOLDER aside and remove it, after reading its marker once
% more: another caller may have installed it a moment ago.
pause(0.05);
if localMarkerState(folder, stamp, "") == "stale"
    aside = folder + ".old-" + token + "-" + attempt;
    if localRename(folder, aside)
        localRemove(aside);
    end
end
end

% ========================================================================
function [primary, fallback] = localCacheFolders(archive, pool)
tmpRoot = string(fullfile(tempdir, "astrobayer-cache", "gracefoReading"));
% the pool is the caller's, by absolute path; it is not looked up (4.0.0)
root = "";
if strlength(pool) > 0 && isfolder(pool)
    root = gracefoReading.dataPool('DataPool', pool);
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
    extPath = regexprep(archive, '^[\\/]+', '');
    extPath = strrep(extPath, ":", "");
    primary = string(fullfile(tmpRoot, "external", extPath));
    fallback = primary;
end
end

function ok = localRename(from, to)
% Rename FROM to TO, refusing an existing TO: java.io.File.renameTo (MoveFileEx
% without replacing on Windows, rename(2) on a non-empty target elsewhere).
% Without a JVM, movefile behind an existence check; it never throws.
ok = false;
if usejava('jvm')
    try
        ok = java.io.File(char(from)).renameTo(java.io.File(char(to)));
    catch
        ok = false;
    end
elseif ~isfolder(to) && ~isfile(to)
    [ok, ~, ~] = movefile(from, to);
end
end

function [state, kept] = localMarkerState(folder, stamp, products)
% "absent" (no folder), "match", "lacking" (this archive's, but not all of
% PRODUCTS were kept), "stale" (no marker, or another archive's), or "unknown"
% (the marker could not be read just now: another caller is renaming the
% folder). KEPT: the products the folder holds, "" for all.
kept = "";
if ~isfolder(folder)
    state = "absent";
    return
end
m = fullfile(folder, localMarker());
if ~isfile(m)
    state = "stale";
    return
end
state = "unknown";
for k = 1:3
    try
        text = string(fileread(m));
        if ~startsWith(text, stamp)
            state = "stale";
            return
        end
        rest = extractAfter(text, strlength(stamp));
        if rest == ""
            state = "match";
        elseif startsWith(rest, "kept=")
            kept = split(strtrim(extractAfter(rest, "kept=")), ",")';
            state = "lacking";
            if all(ismember(products, kept))
                state = "match";
            end
        else
            state = "stale";
        end
        return
    catch
        pause(0.05);
    end
end
end

function tf = localWritable(folder)
% Probes the PARENT of the cache folder: the folder itself is created only
% by the install (localInstall), so no caller ever sees it half made.
tf = false;
parent = fileparts(folder);
if ~isfolder(parent)
    [ok, ~] = mkdir(parent);
    if ~ok
        return
    end
end
[~, token] = fileparts(tempname);
probe = fullfile(parent, ".write-probe-" + token);    % unique: callers may probe at once
fid = fopen(probe, 'w');
if fid < 0
    return
end
fclose(fid);
delete(probe);
tf = true;
end

function localExtract(archive, folder, idBad, products)
% FOLDER is this caller's private, new folder; no member of an older
% version of the archive can be in it.
mkdir(folder);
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
if any(products == "")
    return
end
for m = localMembers(folder)'
    [~, name, ext] = fileparts(m);
    if ~any(startsWith(name + ext, products + "_", 'IgnoreCase', true))
        delete(m);
    end
end
end

function localUnpack(a, out)
low = lower(a);
if endsWith(low, ".zip")
    unzip(a, out);
elseif endsWith(low, [".tgz", ".tar.gz", ".tar"])
    untar(a, out);
else
    % internal id, never seen by a user: localExtract catches it and
    % raises gracefoReading:<caller>:unreadableArchive in its place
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
d = d(~startsWith({d.name}, localMarker()));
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
% The marker that records which archive's bytes the folder holds, and of which products.
n = '.gracefoReading-extracted.txt';
end
