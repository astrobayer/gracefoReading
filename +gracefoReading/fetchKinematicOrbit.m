function report = fetchKinematicOrbit(days, options)
%FETCHKINEMATICORBIT  Download ITSG kinematic-orbit day files into the data pool.
%
%   SYNTAX
%     report = gracefoReading.fetchKinematicOrbit(days)
%     report = gracefoReading.fetchKinematicOrbit(days, Name, Value)
%
%   DESCRIPTION
%     gracefoReading owns the ITSG (TU Graz) operational kinematic
%     orbits in the data pool (docs/DATA_POOL.md sections 3 and 6), and
%     this is their fetch function: every toolbox that needs a
%     kinematic-orbit day calls it instead of downloading the file
%     itself. The other ITSG products (reduced-dynamic orbits, attitude,
%     non-conservative forces) belong to NonGravForces.
%
%     For each day and satellite it downloads one gzip-compressed text
%     file (0.38 MB for GRACEFO-1 on 2020-01-01) and keeps it as served,
%     under its upstream name, because gracefoReading.readItsgProduct
%     reads .gz directly:
%
%       <pool>/ITSG/operational/<sat>/kinematicOrbit/<yyyy>/
%           <sat>_kinematicOrbit_<yyyy-mm-dd>.txt.gz
%
%     ITSG publishes no checksums. The file is kept only after its gzip
%     stream decodes, and its SHA-256 is checked when 'Digests' records
%     one. A file already in the folder is not downloaded again, and no
%     existing file is ever overwritten.
%
%   INPUT
%     days - datetime | string | char, [N x 1] or [1 x N]
%                Calendar days; text as "yyyy-MM-dd". The time of day is
%                ignored and repeated days are fetched once.
%                Required, positional.
%
%     'Satellites' - string, [1 x S]
%                Options: "GRACEFO-1", "GRACEFO-2", "GRACE-1", "GRACE-2"
%                (the ITSG server's names).
%                Default: ["GRACEFO-1", "GRACEFO-2"].
%
%     'Digests' - string, [D x 2]
%                Pairs [file name, lowercase hex SHA-256] for files
%                whose digest is recorded, as tests/data/SOURCES.json
%                records them. A file in the pool with a recorded digest
%                counts as present only when it has that digest.
%                Default: strings(0,2).
%
%     'DataPool' - string | char, 1x1
%                Pool root; resolved as gracefoReading.dataPool does.
%                Default: "" (DATAPOOL, then the astrobayer/dataPool
%                preference, then READING_DATA_POOL).
%
%     'Downloader' - function_handle | [], 1x1
%                Called as downloader(url, file); must leave the served
%                bytes in file. For a proxy, a mirror or a test.
%                Default: [] (websave with a 300 s timeout).
%
%   OUTPUT
%     report - table, [N*S x 7]
%                One row per day and satellite, in request order:
%                  day        datetime
%                  satellite  string
%                  url        string
%                  folder     string, the absolute year folder
%                  status     string, "downloaded" | "present"
%                  file       string, the file name
%                  verified   string, which checks ran
%
%   ACCURACY AND LIMITATIONS
%     - The function prints nothing; setupGraceFOReading states sizes
%       before it calls it. 0.383 MB (GRACEFO-1) and 0.383 MB
%       (GRACEFO-2) for 2020-01-01 are the Content-Length the server
%       returned on 2026-11-29; other days differ by their gaps.
%     - Without 'Digests' "present" means the name is there; the bytes
%       are not re-hashed.
%     - A day the server does not have fails the download with
%       downloadFailed; the days fetched before it stay in the pool.
%     - Needs network access to ftp.tugraz.at.
%
%   ERRORS
%     gracefoReading:fetchKinematicOrbit:badDay   a text day that is not
%                                         yyyy-MM-dd
%     gracefoReading:fetchKinematicOrbit:unknownSatellite  a satellite the
%                                         server does not name
%     gracefoReading:dataPool:notSet              no pool is set
%     gracefoReading:dataPool:notFolder           the pool is no folder
%     gracefoReading:fetchArchive:downloadFailed  the download failed
%     gracefoReading:fetchArchive:digestMismatch  the file differs from its
%                                         'Digests' entry
%     gracefoReading:fetchArchive:corruptGzip     the file does not decode
%
%   WARNINGS
%     gracefoReading:fetchArchive:conflict   the folder held a file of the
%                                         same name with different bytes;
%                                         the existing file is kept
%     gracefoReading:dataPool:legacyVariable the pool came from
%                                         READING_DATA_POOL
%
%   EXAMPLES
%     % 1. the reference day, both GRACE-FO satellites
%     r = gracefoReading.fetchKinematicOrbit(datetime(2020,1,1));
%     disp(r(:, ["satellite", "status", "verified"]))
%
%     % 2. one week of GRACEFO-1, then read the first day
%     days = datetime(2020,1,1) + caldays(0:6);
%     r = gracefoReading.fetchKinematicOrbit(days, 'Satellites', "GRACEFO-1");
%     orbit = gracefoReading.readItsgProduct(fullfile(r.folder(1), r.file(1)));
%
%   See also gracefoReading.readItsgProduct, gracefoReading.findItsgFiles,
%            gracefoReading.dataPool, gracefoReading.fetchL1b, setupGraceFOReading
%
%   Toolbox:  gracefoReading v1.7.0
%   Created:  2026-11-29
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    days
    options.Satellites (1,:) string = ["GRACEFO-1", "GRACEFO-2"]
    options.Digests (:,2) string = strings(0, 2)
    options.DataPool (1,1) string = ""
    options.Downloader = []
end

[d, ok] = gracefoReading.internal.parseDays(days, "day");
if ~ok
    txt = string(days);
    error('gracefoReading:fetchKinematicOrbit:badDay', ...
        'Days given as text must be yyyy-MM-dd; got "%s".', strjoin(txt(:)', '", "'));
end
served = ["GRACE-1", "GRACE-2", "GRACEFO-1", "GRACEFO-2"];
bad = setdiff(options.Satellites, served, 'stable');
if ~isempty(bad)
    error('gracefoReading:fetchKinematicOrbit:unknownSatellite', ...
        'ITSG serves kinematic orbits of %s; "%s" is not one of them.', ...
        strjoin(served, ", "), strjoin(bad, '", "'));
end
sats = unique(options.Satellites, 'stable');
pool = gracefoReading.dataPool('DataPool', options.DataPool);

rows = cell(0, 7);
for i = 1:numel(d)
    for s = sats
        f = gracefoReading.internal.itsgKinematicFile(d(i), s);
        sha = "";
        hit = options.Digests(:, 1) == f.name;
        if any(hit)
            sha = options.Digests(find(hit, 1), 2);
        end
        folder = string(fullfile(pool, f.folder));
        rec = gracefoReading.internal.fetchArchive(f.url, folder, ...
            'Sha256', sha, 'Expect', f.name, 'Downloader', options.Downloader);
        rows(end+1, :) = {d(i), s, f.url, folder, rec.status, f.name, ...
            rec.verified}; %#ok<AGROW>
    end
end
report = cell2table(rows, 'VariableNames', ...
    {'day', 'satellite', 'url', 'folder', 'status', 'file', 'verified'});
if isempty(rows)
    report.day = datetime.empty(0, 1);
end
end
