function [report, summary] = downloadL1b(varargin)
%DOWNLOADL1B  Download GRACE-FO Level-1B RL04 archives from ISDC into the data pool.
%
%   SYNTAX
%     report = gracefoReading.downloadL1b('DataPool', folder)
%     report = gracefoReading.downloadL1b('DataPool', folder, Name, Value)
%     [report, summary] = gracefoReading.downloadL1b(___)
%
%   DESCRIPTION
%     Downloads (since 2.3.0) the daily GRACE-FO Level-1B RL04 ASCII
%     archives of JPL from the GFZ Information System and Data Center
%     over HTTPS (for clients that cannot use FTP),
%
%       https://isdc-data.gfz.de/grace-fo/Level-1B/JPL/INSTRUMENT/RL04/<yyyy>/
%
%     into the data pool, exactly as a download by hand would put them
%     (docs/DATA_POOL.md section 2 and table 6.1):
%
%       <pool>/GRACEFO/L1B/RL04/<yyyy>/gracefo_1B_<yyyy-mm-dd>_RL04.ascii.<set>.tgz
%
%     where gracefoReading.poolFiles("GRACEFO-L1B", day) then reads them.
%     Nothing is unpacked or renamed. Which archives exist is read from
%     the server's directory index, so every set the server offers is
%     found (noLRI, LRI, ACX until 2024-05-31, ACX2 from 2024-01-01).
%
%     Two modes:
%       "update"  (default) downloads only archives that are NEW (not in
%                 the pool) or CHANGED (the pool's copy has another size
%                 than the server lists, or is older than the server's
%                 modification time). Run it again at any time to bring
%                 the pool up to date; current files are not touched.
%       "all"     downloads every archive of the range again and
%                 replaces the pool's copies.
%     With no DateRange, the range is every day the server holds, so
%     downloadL1b() mirrors the whole release (about 140 GB per year,
%     most of it noLRI) and downloadL1b() run later fetches only what
%     has been added or reprocessed since. Use 'DryRun' first to see
%     the list and the volume.
%
%     Each file is written to the pool's cache first, checked against
%     the server's Content-Length and the gzip signature, and only then
%     moved into the product folder, so an interrupted or failed
%     download never leaves a broken archive in the pool. A failure is
%     reported and the remaining files continue.
%
%   INPUT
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
%     'Sets' - string | char, [1 x S]
%                Only these sets, e.g. ["noLRI", "LRI"] or "ACX2".
%                Default: strings(1, 0) (every set listed).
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
%                Print one plan line (archives listed, to download,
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
%     report - table, [F x 9]
%                One row per listed archive of the range, sorted by day
%                and set: file (string, path in the pool), url (string),
%                day (datetime), set (string), remoteModified (datetime,
%                UTC), bytes (double, the Content-Length for a
%                downloaded row, otherwise the index's rounded size,
%                e.g. "136M" = 142606336), reason ("new" | "changed" |
%                "current" | "forced"), status ("downloaded" |
%                "skipped" | "planned" | "failed"), message (string,
%                why a row failed). The status is lowercase because it
%                names the action taken; the verdicts of
%                gracefoReading.verifyDataPool are UPPERCASE ("OK").
%     summary - struct, 1x1
%                Counts listed, new, changed, current, forced,
%                downloaded, failed; bytesDownloaded (double); pool
%                (string); seconds (double); ok (logical, true when no
%                row failed; since 2.6.0).
%
%   ACCURACY AND LIMITATIONS
%     - "update" compares with the server's directory index (rounded
%       size, time to the minute) and downloads nothing to decide. A
%       reprocessed file of the same rounded size written within the
%       same minute is not detected; "all" forces it. The members of
%       each archive are checked against the archive's own checksum
%       list by gracefoReading.verifyDataPool.
%     - Archives that the server no longer lists stay in the pool.
%     - Files are fetched one after the other; an interrupted transfer
%       starts again from its first byte (the HTTP client used cannot
%       resume). A stale ".part" file below
%       <pool>/cache/gracefoReading/download/ is overwritten on the next
%       run and is safe to delete.
%     - The pool's cached extraction of a replaced archive is renewed
%       by gracefoReading.poolFiles on its next use (size and time
%       differ).
%     - Needs a network connection to isdc-data.gfz.de on port 443 and
%       MATLAB's web preferences for a proxy.
%
%   ERRORS
%     gracefoReading:options:<kind>
%       an option is unknown (unknownName, with the nearest name), of the
%       wrong class, size or range (badType, badSize, badRange), not admitted
%       (notAllowed), or given with its deprecated alias (duplicateName);
%       every problem of a call in one error (since 6.0.0)
%     gracefoReading:downloadL1b:listingFailed   an index page of the
%                                                server could not be read
%     gracefoReading:downloadL1b:noListing       a page holds no index
%     gracefoReading:downloadL1b:unparsableListing  a page links entries
%                                                whose date or size it
%                                                cannot read
%     gracefoReading:downloadL1b:badDateRange    DateRange is not one or
%                                                two days in order
%     gracefoReading:downloadL1b:badSets         Sets repeats a set or
%                                                holds empty text
%     gracefoReading:downloadL1b:noWritableFolder  no staging folder
%                                                can be written, neither
%                                                in the pool's cache nor
%                                                below tempdir (since
%                                                2.6.0)
%     gracefoReading:downloadL1b:dataPoolRequired  'DataPool' was not
%                                                given
%     gracefoReading:path:notAbsolute            'DataPool' is a
%                                                relative path
%     gracefoReading:dataPool:notFolder          the pool is no folder
%
%   WARNINGS
%     gracefoReading:downloadL1b:downloadFailed  at least one file
%                                                failed (see report)
%
%   EXAMPLE
%     % These examples need a connection to isdc-data.gfz.de and the
%     % absolute path of the folder to fill (your own folder in place
%     % of E:\DATAPOOL).
%     pool = "E:\DATAPOOL";
%     % 1. what is missing or changed for January 2020, without download
%     r = gracefoReading.downloadL1b('DataPool', pool, ...
%         'DateRange', ["2020-01-01" "2020-01-31"], ...
%         'DryRun', true);
%     groupcounts(r, 'reason')
%
%     % 2. bring the pool up to date for 2020 (only new or changed files)
%     gracefoReading.downloadL1b('DataPool', pool, ...
%         'DateRange', ["2020-01-01" "2020-12-31"]);
%
%     % 3. only the LRI and ACX2 sets of one day, then read ACH1B
%     %    (each archive also holds a .rpt report per product, so the
%     %    pattern names the .txt)
%     gracefoReading.downloadL1b('DataPool', pool, ...
%         'DateRange', datetime(2025,3,1), ...
%         'Sets', ["LRI", "ACX2"]);
%     f = gracefoReading.poolFiles("GRACEFO-L1B", "2025-03-01", ...
%         'DataPool', pool, 'Pattern', "ACH1B_*_04.txt");
%     [t, ach] = gracefoReading.readL1b(f);
%
%     % 4. download every archive of a month again, replacing the copies
%     gracefoReading.downloadL1b('DataPool', pool, ...
%         'DateRange', ["2024-06-01" "2024-06-30"], ...
%         'Mode', "all");
%
%     % 5. mirror the whole release, later only what is new
%     gracefoReading.downloadL1b('DataPool', pool);
%
%   See also gracefoReading.downloadL1a, gracefoReading.poolFiles,
%            gracefoReading.verifyDataPool, gracefoReading.dataPool
%
%   Toolbox:  gracefoReading v6.1.0
%   Created:  2026-12-02
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments (Repeating)
    varargin
end
[options, dataPairs] = gracefoReading.internal.optionsEntry("downloadL1b", "Transport", varargin);
data = dataArguments(dataPairs{:});
for dataName = string(fieldnames(data))'
    options.(dataName) = data.(dataName);
end
[report, summary] = gracefoReading.internal.isdcDownload("GRACEFO-L1B", ...
    "downloadL1b", options);
end

function data = dataArguments(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Transport = []
end
end
