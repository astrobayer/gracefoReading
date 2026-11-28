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
%     downloads by default. Level-1 products are open-ended series, so
%     the default extent is a reference DAY, not the mission: the day
%     the real-data tests read (2020-01-01 for GRACE-FO, all archives of
%     both levels) and, for classic GRACE, the day of the bundled
%     binary fixtures (2008-01-01).
%
%     The sizes are the Content-Length the ISDC server returned for
%     exactly these archives on 2026-11-28; setupGraceFOReading prints
%     them before it downloads. docs/DATA_POOL.md section 6 shows the
%     same table, and testDataPoolConvention compares the two.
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
%                  fetch     struct with fields mission, level, release,
%                            days (datetime [1 x D]) and archives
%                            (string [1 x K]) - the arguments of
%                            gracefoReading.fetchL1b for the default
%                            extent; empty ([]) when no fetch exists yet
%                  MB        double [1 x K], download size per archive
%                            of one default day, in 1e6 bytes
%
%   ACCURACY AND LIMITATIONS
%     - Sizes are of the named days only; other days differ by a few
%       percent (and L1A days by more).
%     - The AEI LRI1B v52 entry has no fetch: it is served as quarterly
%       zip files (312 MB for 2020 Q1) under resource identifiers that
%       are not derivable from the date (HANDOVER O-16).
%
%   EXAMPLE
%     % internal use only; called by setupGraceFOReading:
%     c = gracefoReading.internal.poolCatalogue();
%     {c.folder}'
%
%   See also setupGraceFOReading, gracefoReading.fetchL1b
%
%   Toolbox:  gracefoReading v1.6.0
%   Created:  2026-11-28
%   Updated:  2026-11-28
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
c(end+1) = localEntry("AEI-LRI1B", "GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/", ...
    "AEI alternative LRI1B v52, one folder per month", ...
    "Leibniz University Hannover, https://data.uni-hannover.de/dataset/aei-lri1b-v52", ...
    "CC BY 3.0 (attribution: Misfeldt et al. 2023, Remote Sensing 15:570)", ...
    [], zeros(1, 0));
c = c(:);
end

function e = localEntry(id, folder, content, host, licence, fetch, mb)
e = struct('id', id, 'folder', folder, 'content', content, 'host', host, ...
    'licence', licence, 'fetch', fetch, 'MB', mb);
end

function f = localFetch(mission, level, release, days, archives)
f = struct('mission', mission, 'level', level, 'release', release, ...
    'days', days, 'archives', archives);
end
