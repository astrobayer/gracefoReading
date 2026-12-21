function [report, summary] = downloadItsg(varargin)
%DOWNLOADITSG  Download TU Graz (ITSG) daily orbit products into the data pool.
%
%   SYNTAX
%     report = gracefoReading.downloadItsg('DataPool', folder)
%     report = gracefoReading.downloadItsg('DataPool', folder, Name, Value)
%     [report, summary] = gracefoReading.downloadItsg(___)
%
%   DESCRIPTION
%     Downloads (since 3.1.0) the daily operational orbit products of
%     the Institute of Geodesy, TU Graz (ITSG) over HTTPS from
%
%       https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/
%           <sat>/<product>/<yyyy>/
%
%     into the data pool, exactly as a download by hand would put them
%     (docs/DATA_POOL.md section 2 and table 6.1):
%
%       <pool>/ITSG/operational/<sat>/<product>/<yyyy>/<sat>_<name>_<yyyy-mm-dd>.txt.gz
%
%     where gracefoReading.findItsgFiles and readItsgProductMulti then
%     read them. Nothing is unpacked or renamed. It is the ITSG
%     counterpart of gracefoReading.downloadL1b and shares its engine,
%     so modes, checks and report behave the same. Which files exist is
%     read from the server's directory index.
%
%     Products, as the server's folders name them (README of the server,
%     revised 2025-10-16), all daily, one .txt.gz per satellite and day:
%       "kinematicOrbit"        kinematic orbit, epochs as measured
%                               (not equidistant) - the default
%       "covariance"            its epoch-wise covariance; the files
%                               are named <sat>_kinematicOrbitCovariance_
%                               <date>.txt.gz
%       "reducedDynamicOrbit"   reduced-dynamic orbit, 10 s
%       "attitude"              attitude, 10 s
%       "nonConservativeForces" non-conservative accelerations, 10 s
%     kinematicOrbit and covariance are gracefoReading's products
%     (docs/DATA_POOL.md section 6). reducedDynamicOrbit, attitude and
%     nonConservativeForces are documented by NonGravForces (its
%     section 6, NonGravForces.downloadData); they go to the same
%     folder that toolbox reads, so the two downloaders agree on the
%     files. The monthly neutralDensity product has another layout and
%     is not offered.
%
%     Two modes:
%       "update"  (default) downloads only files that are NEW (not in
%                 the pool) or CHANGED (the pool's copy has another size
%                 than the server lists, or is older than the server's
%                 modification time). Run it again at any time to bring
%                 the pool up to date; current files are not touched.
%                 TU Graz reprocesses whole periods (the kinematic
%                 orbits of 2020 the server lists were all written on
%                 2026-01-23), and "update" then fetches them again.
%       "all"     downloads every file of the range again and replaces
%                 the pool's copies.
%     With no DateRange, the range is every day the server holds: for
%     one GRACE-FO satellite's kinematic orbits about 1.1 GB (some
%     3000 files of about 370 KB, 2018 to today). Use 'DryRun' first to
%     see the list and the volume.
%
%     Each file is written to the pool's cache first, checked against
%     the server's Content-Length and the gzip signature, and only then
%     moved into the product folder, so an interrupted or failed
%     download never leaves a broken file in the pool. A failure is
%     reported and the remaining files continue.
%
%   INPUT
%     'Satellites' - string | char, [1 x S]
%                Satellite folders of the server, as it names them.
%                GRACE-FO 1 = C (L1B) = GRACEFO-1, GRACE-FO 2 = D =
%                GRACEFO-2.
%                Options: "GRACEFO-1", "GRACEFO-2", "GRACE-1",
%                "GRACE-2", "CHAMP", "Swarm-1", ... (any satellite
%                folder the server lists; an absent one raises
%                notOnServer).
%                Default: ["GRACEFO-1", "GRACEFO-2"].
%
%     'Products' - string | char, [1 x P]
%                Product folders, as above.
%                Options: "kinematicOrbit", "covariance",
%                "reducedDynamicOrbit", "attitude",
%                "nonConservativeForces".
%                Default: "kinematicOrbit".
%
%     'Mode' - string | char, 1x1
%                "update" or "all", as above.
%                Default: "update".
%
%     'DateRange' - datetime | string | char, [1 x 1] | [1 x 2]
%                One day or the first and last day (inclusive), as
%                datetime (time of day ignored) or "yyyy-mm-dd" text.
%                Default: datetime.empty (every day on the server;
%                [] before 6.0.0, still accepted).
%
%     'DataPool' - string | char, 1x1
%                Absolute path of the folder to fill, an existing
%                folder: the files go into the product's folders below
%                it, as downloaded. Required (since 4.0.0 it is not
%                looked up: no environment variable and no preference
%                is read).
%                Default: "" (refused, dataPoolRequired).
%
%     'DryRun' - logical, 1x1
%                true lists in report (status "planned") what would be
%                downloaded, without downloading anything; nothing is
%                printed per file.
%                Default: false.
%
%     'Timeout' - double, 1x1
%                Seconds to wait for the server per request.
%                Default: 600.
%
%     'Verbose' - logical, 1x1
%                Print one plan line (files listed, to download,
%                volume), then one line per file downloaded and a
%                closing summary line (no summary with DryRun).
%                Default: true.
%     'FileID' - double, 1x1
%                File identifier from fopen the printed lines also go
%                to (ci-admin R8, logbook). Default: -1, none.
%     'ShowOnScreen' - logical, 1x1
%                Print the lines on screen. Default: true.
%
%     'Transport' - struct, 1x1
%                The HTTP operations, fields listing, head, get
%                (function handles, see
%                gracefoReading.internal.isdcTransport). Replaced by
%                the tests so that they never connect.
%                Default: [] (gracefoReading.internal.isdcTransport).
%
%   OUTPUT
%     report - table, [F x 10]
%                One row per listed file of the range, sorted by day,
%                satellite and product: file (string, path in the
%                pool), url (string), day (datetime), satellite
%                (string), product (string, the server folder),
%                remoteModified (datetime, UTC), bytes (double, the
%                Content-Length for a downloaded row, otherwise the
%                index's rounded size, e.g. "368K" = 376832), reason
%                ("new" | "changed" | "current" | "forced"), status
%                ("downloaded" | "skipped" | "planned" | "failed"),
%                message (string, why a row failed).
%     summary - struct, 1x1
%                Counts listed, new, changed, current, forced,
%                downloaded, failed; bytesDownloaded (double); pool
%                (string); seconds (double); ok (logical, true when no
%                row failed).
%
%   ACCURACY AND LIMITATIONS
%     - The update test uses the index's minute-resolution time and
%       rounded size (the page prints Europe/Vienna local time, read
%       as UTC; checked against the HTTP headers of seven files in
%       summer and winter time). A file replaced by one of the same
%       rounded size within the same minute is not seen as changed;
%       Mode "all" then forces it.
%     - TU Graz publishes no checksums: a file is checked for its
%       length and gzip signature only, and
%       gracefoReading.verifyDataPool reports these files UNLISTED.
%     - Files are fetched one after the other; an interrupted transfer
%       starts again.
%     - Files in the pool that the server no longer lists are left
%       alone and not reported.
%     - Each satellite and product costs one index page per year;
%       DateRange limits the years read.
%
%   ERRORS
%     gracefoReading:options:<kind>
%       an option is unknown (unknownName, with the nearest name), of the
%       wrong class, size or range (badType, badSize, badRange), not admitted
%       (notAllowed), or given with its deprecated alias (duplicateName);
%       every problem of a call in one error (since 6.0.0)
%     gracefoReading:downloadItsg:listingFailed  an index page could not
%                                                be read
%     gracefoReading:downloadItsg:unparsableListing  an index page links
%                                                entries it cannot read
%     gracefoReading:downloadItsg:noListing      an index page holds no
%                                                entries
%     gracefoReading:downloadItsg:notOnServer    a satellite or product
%                                                folder is not listed
%     gracefoReading:downloadItsg:badDateRange   DateRange is not one or
%                                                two days, or ends
%                                                before it starts
%     gracefoReading:downloadItsg:badSatellites  Satellites is empty or
%                                                names one twice
%     gracefoReading:downloadItsg:badProducts    Products is empty or
%                                                names one twice
%     gracefoReading:downloadItsg:noWritableFolder  no staging folder
%                                                can be written
%     gracefoReading:downloadItsg:dataPoolRequired  'DataPool' was
%                                                not given
%     gracefoReading:path:notAbsolute            'DataPool' is a
%                                                relative path
%     gracefoReading:dataPool:notFolder          the pool is not a
%                                                folder
%
%   WARNINGS
%     gracefoReading:downloadItsg:downloadFailed  at least one file
%                                                failed (listed in
%                                                report)
%
%   EXAMPLE
%     % These examples need a connection to ftp.tugraz.at and the
%     % absolute path of the folder to fill (your own folder in place
%     % of E:\DATAPOOL).
%     pool = "E:\DATAPOOL";
%     % 1. what is missing or changed for January 2020, without download
%     r = gracefoReading.downloadItsg('DataPool', pool, ...
%         'DateRange', ["2020-01-01" "2020-01-31"], ...
%         'DryRun', true);
%     groupcounts(r, 'reason')
%
%     % 2. kinematic orbits of both GRACE-FO satellites for 2020, then
%     %    read one month of GRACE-FO 1
%     gracefoReading.downloadItsg('DataPool', pool, ...
%         'DateRange', ["2020-01-01" "2020-12-31"]);
%     folder = fullfile(pool, "ITSG", "operational", ...
%         "GRACEFO-1", "kinematicOrbit");
%     files = gracefoReading.findItsgFiles(folder, "kinematicOrbit", ...
%         'DateRange', ["2020-01-01" "2020-01-31"]);
%     [t, xyz] = gracefoReading.readItsgProductMulti(files);
%
%     % 3. orbit with covariance and the reduced-dynamic orbit of one day
%     gracefoReading.downloadItsg('DataPool', pool, ...
%         'DateRange', "2020-01-01", ...
%         'Satellites', "GRACEFO-2", ...
%         'Products', ["kinematicOrbit", "covariance", "reducedDynamicOrbit"]);
%
%     % 4. download a month again, replacing the copies
%     gracefoReading.downloadItsg('DataPool', pool, ...
%         'DateRange', ["2024-06-01" "2024-06-30"], ...
%         'Mode', "all");
%
%     % 5. mirror every kinematic orbit of GRACE-FO, later only what is new
%     gracefoReading.downloadItsg('DataPool', pool);
%
%   See also gracefoReading.downloadL1b, gracefoReading.findItsgFiles,
%            gracefoReading.readItsgProductMulti,
%            gracefoReading.readItsgProduct, gracefoReading.dataPool
%
%   Toolbox:  gracefoReading v6.1.0
%   Created:  2026-12-05
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Opus 5.5, 2026-12-05)

arguments (Repeating)
    varargin
end
[options, dataPairs] = gracefoReading.internal.optionsEntry( ...
    "downloadItsg", "Transport", varargin);
data = dataArguments(dataPairs{:});
for dataName = string(fieldnames(data))'
    options.(dataName) = data.(dataName);
end
[report, summary] = gracefoReading.internal.isdcDownload("ITSG", ...
    "downloadItsg", options);

% "<sat>/<product>" of the engine as two columns
report.satellite = extractBefore(report.set, "/");
report.product = extractAfter(report.set, "/");
report = report(:, ["file", "url", "day", "satellite", "product", ...
    "remoteModified", "bytes", "reason", "status", "message"]);
end

function data = dataArguments(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Transport = []
end
end
