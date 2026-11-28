function a = l1bArchive(day, mission, level, release, kind)
%L1BARCHIVE  URL, pool folder and checksum name of one ISDC day archive.
%
%   SYNTAX
%     a = gracefoReading.internal.l1bArchive(day, mission, level, release, kind)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for the ISDC archive names and for the
%     pool folders of the Level-1 day products this toolbox owns
%     (docs/DATA_POOL.md section 6). gracefoReading.fetchL1b builds
%     every download from it, and testDataSources compares the L1B
%     entries of tests/data/SOURCES.json with it, so a URL or a folder
%     is written in exactly one place.
%
%       GRACE-FO  https://isdc-data.gfz.de/grace-fo/Level-<1B|1A>/JPL/
%                 INSTRUMENT/<RLnn>/<yyyy>/
%                 gracefo_<1B|1A>_<yyyy-mm-dd>_<RLnn>.ascii.<kind>.tgz
%                 -> GRACEFO/<L1B|L1A>/<RLnn>/<yyyy>/<yyyy-mm-dd>/
%       GRACE     https://isdc-data.gfz.de/grace/Level-1B/JPL/
%                 INSTRUMENT/RL02/<yyyy>/grace_1B_<yyyy-mm-dd>_02.tar.gz
%                 -> GRACE/L1B/JPL/RL02/<yyyy>/<yyyy-mm-dd>/
%
%     The ISDC GRACE-FO archives carry an MD5 list called "checksum";
%     it is kept as checksum.<kind>.md5, the name the pool's existing
%     day folders already use, so the three archives of one day do not
%     overwrite each other's list. Internal function - the public
%     interface is gracefoReading.fetchL1b.
%
%   INPUT
%     day - datetime, 1x1
%                Calendar day (time of day ignored). Required, positional.
%     mission - string, 1x1
%                Options: "GRACE-FO" | "GRACE". Required, positional.
%     level - string, 1x1
%                Options: "L1B" | "L1A" (GRACE: "L1B" only).
%                Required, positional.
%     release - string, 1x1
%                "RLnn", e.g. "RL04" (GRACE: "RL02"). Required, positional.
%     kind - string, 1x1
%                GRACE-FO archive kind: "noLRI" | "LRI" | "ACX"; "" for
%                GRACE, which serves one archive per day.
%                Required, positional.
%
%   OUTPUT
%     a - struct, 1x1
%                  url           string, the https URL
%                  folder        string, folder below the pool, "/"-separated
%                  name          string, the archive file name
%                  checksumName  string, name the archive's checksum list
%                                is kept under
%
%   ACCURACY AND LIMITATIONS
%     - Validation of mission, level, release and kind is the caller's
%       (gracefoReading.fetchL1b); this function only composes.
%     - The patterns were read off the ISDC listings on 2026-11-28
%       (HTTP 200 for every name the catalogue uses). A server that
%       renames its archives is detected by the download failing, not
%       here.
%
%   EXAMPLE
%     % internal use only; called by gracefoReading.fetchL1b:
%     a = gracefoReading.internal.l1bArchive(datetime(2020,1,1), ...
%         "GRACE-FO", "L1B", "RL04", "noLRI");
%
%   See also gracefoReading.fetchL1b
%
%   Toolbox:  gracefoReading v1.6.0
%   Created:  2026-11-28
%   Updated:  2026-11-28
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    day (1,1) datetime
    mission (1,1) string
    level (1,1) string
    release (1,1) string
    kind (1,1) string
end

host = "https://isdc-data.gfz.de";
d = string(datetime(day, 'Format', 'yyyy-MM-dd'));
y = string(year(day));
lv = extractAfter(level, 1);                      % "1B" | "1A"

if mission == "GRACE"
    rr = extractAfter(release, 2);                % "02"
    a.name = "grace_" + lv + "_" + d + "_" + rr + ".tar.gz";
    a.url = host + "/grace/Level-" + lv + "/JPL/INSTRUMENT/" + release + ...
        "/" + y + "/" + a.name;
    a.folder = "GRACE/" + level + "/JPL/" + release + "/" + y + "/" + d;
    a.checksumName = "checksum.md5";
else
    a.name = "gracefo_" + lv + "_" + d + "_" + release + ".ascii." + kind + ".tgz";
    a.url = host + "/grace-fo/Level-" + lv + "/JPL/INSTRUMENT/" + release + ...
        "/" + y + "/" + a.name;
    a.folder = "GRACEFO/" + level + "/" + release + "/" + y + "/" + d;
    a.checksumName = "checksum." + kind + ".md5";
end
end
