function c = poolCatalogue()
%POOLCATALOGUE  The pool products gracefoReading owns, and their default extent.
%
%   SYNTAX
%     c = gracefoReading.internal.poolCatalogue()
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for this toolbox's bulk data
%     (docs/DATA_POOL.md section 5, step 5): every product it owns,
%     the folder pattern it lives in, and the extent setupGraceFOReading
%     downloads by default. All are open-ended series, so the default
%     extent is a reference DAY (or MONTH), not the mission: the day the
%     real-data tests read (2020-01-01 for GRACE-FO, all archives of
%     both levels, and the kinematic orbits of both satellites), for
%     classic GRACE the day of the bundled binary fixtures (2008-01-01),
%     and for AEI LRI1B v52 the month of that day (2020-01, which costs
%     the 2020 Q1 zip).
%
%     The sizes are the Content-Length the servers returned for exactly
%     these files (ISDC 2026-11-28, ITSG and Hannover 2026-11-29);
%     setupGraceFOReading prints them before it downloads.
%     docs/DATA_POOL.md section 6 shows the same table, and
%     testDataPoolConvention compares the two. The SHA-256 of the 2020
%     Q1 zip was measured on the copy in the owner's pool (2026-11-29;
%     the same value timeSeriesPreparation's manifest recorded).
%     Internal function - the public interface is setupGraceFOReading.
%
%   INPUT
%     (none)
%
%   OUTPUT
%     c - struct, [P x 1]
%                One element per owned product:
%                  id        string, short name
%                  folder    string, folder pattern below the pool
%                  content   string, what the folder holds
%                  host      string, where it comes from
%                  licence   string
%                  fetch     struct, the default extent; its field
%                            "function" names the fetch:
%                              "fetchL1b": mission, level, release,
%                                days (datetime [1 x D]), archives
%                                (string [1 x K]);
%                              "fetchKinematicOrbit": days, satellites
%                                (string [1 x K]);
%                              "fetchAeiLri1b": months (datetime
%                                [1 x K]), digests (string [Q x 2])
%                  MB        double [1 x K], download size per archive,
%                            satellite or month of one default day, in
%                            1e6 bytes (for AEI the quarter's zip)
%
%   ACCURACY AND LIMITATIONS
%     - Sizes are of the named days only; other days differ by a few
%       percent (and L1A days by more).
%     - The AEI download unit is the quarter: the one default month
%       costs the whole 312 MB zip of 2020 Q1.
%
%   EXAMPLE
%     % internal use only; called by setupGraceFOReading:
%     c = gracefoReading.internal.poolCatalogue();
%     {c.folder}'
%
%   See also setupGraceFOReading, gracefoReading.fetchL1b,
%            gracefoReading.fetchKinematicOrbit, gracefoReading.fetchAeiLri1b,
%            gracefoReading.internal.bulkItems
%
%   Toolbox:  gracefoReading v1.6.0
%   Created:  2026-11-28
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

isdc = "GFZ ISDC, https://isdc-data.gfz.de";
nasa = "NASA/JPL data served by GFZ's ISDC, under the provider's terms; not reviewed";
day0 = datetime(2020, 1, 1, 'Format', 'yyyy-MM-dd');

c = struct('id', {}, 'folder', {}, 'content', {}, 'host', {}, ...
    'licence', {}, 'fetch', {}, 'MB', {});

c(end+1) = localEntry("GRACEFO-L1B", "GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/", ...
    "GRACE-FO Level-1B RL04, one folder per day", isdc, nasa, ...
    localFetch("GRACE-FO", "L1B", "RL04", day0, ["noLRI", "LRI", "ACX"]), ...
    [146.773459, 27.630841, 17.267307]);
c(end+1) = localEntry("GRACEFO-L1A", "GRACEFO/L1A/RL04/<yyyy>/<yyyy-mm-dd>/", ...
    "GRACE-FO Level-1A RL04, one folder per day", isdc, nasa, ...
    localFetch("GRACE-FO", "L1A", "RL04", day0, ["noLRI", "LRI"]), ...
    [423.426760, 105.996007]);
c(end+1) = localEntry("GRACE-L1B", "GRACE/L1B/JPL/RL02/<yyyy>/<yyyy-mm-dd>/", ...
    "GRACE Level-1B RL02 (classic, binary and ASCII), one folder per day", ...
    isdc, nasa, ...
    localFetch("GRACE", "L1B", "RL02", datetime(2008, 1, 1, 'Format', 'yyyy-MM-dd'), ""), ...
    29.693042);
c(end+1) = localEntry("ITSG-kinematic", "ITSG/operational/<sat>/kinematicOrbit/<yyyy>/", ...
    "ITSG (TU Graz) operational kinematic orbits, one gzip file per day", ...
    "TU Graz ITSG, https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational", ...
    "unstated (the server's README states no licence)", ...
    struct('function', "fetchKinematicOrbit", 'days', day0, ...
        'satellites', ["GRACEFO-1", "GRACEFO-2"]), ...
    [0.383188, 0.382581]);
c(end+1) = localEntry("AEI-LRI1B", "GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/", ...
    "AEI alternative LRI1B v52, one folder per month", ...
    "Leibniz University Hannover, https://data.uni-hannover.de/dataset/aei-lri1b-v52", ...
    "CC BY 3.0 (attribution: Misfeldt et al. 2023, Remote Sensing 15:570)", ...
    struct('function', "fetchAeiLri1b", ...
        'months', datetime(2020, 1, 1, 'Format', 'yyyy-MM'), ...
        'digests', ["AEI-LRI1B_v52_2020_q1.zip", ...
                    "42e0993e511aaae297ebd001e058b050605ee9a8d8248652931c906e31fe7696"]), ...
    312.225774);
c = c(:);
end

function e = localEntry(id, folder, content, host, licence, fetch, mb)
e = struct('id', id, 'folder', folder, 'content', content, 'host', host, ...
    'licence', licence, 'fetch', fetch, 'MB', mb);
end

function f = localFetch(mission, level, release, days, archives)
f = struct('function', "fetchL1b", 'mission', mission, 'level', level, ...
    'release', release, 'days', days, 'archives', archives);
end
