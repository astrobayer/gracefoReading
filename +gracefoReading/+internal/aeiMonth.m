function a = aeiMonth(t)
%AEIMONTH  Pool folder, monthly member and quarter of one AEI LRI1B v52 month.
%
%   SYNTAX
%     a = gracefoReading.internal.aeiMonth(t)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for how the AEI alternative LRI1B v52
%     product (Misfeldt et al. 2023) is served and where it is kept
%     (docs/DATA_POOL.md section 6). Leibniz University Hannover serves
%     it through the CKAN dataset aei-lri1b-v52 as one zip file per
%     calendar quarter (312 MB for 2020 Q1); each zip holds one
%     AEI-LRI1B_v52_<yyyy-mm>.tgz per month, and each of those holds the
%     month's LRI1B_<yyyy-mm-dd>_Y_52.txt files. The download URL of a
%     quarter carries an opaque resource identifier, so it is read from
%     the dataset's listing (listingUrl), not composed. A month is kept
%     unpacked in
%
%       <pool>/GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/
%
%     with SHA256SUMS_AEI-LRI1B_v52_<yyyy-mm>.txt, the manifest the
%     download engine writes for an archive that carries no checksum.
%     Internal function - the public interface is
%     gracefoReading.fetchAeiLri1b.
%
%   INPUT
%     t - datetime, 1x1
%                Any instant of the month. Required, positional.
%
%   OUTPUT
%     a - struct, 1x1
%                  month       datetime, the first of the month (yyyy-MM)
%                  folder      string, the folder below the pool
%                  member      string, the monthly archive in the zip
%                  year        double, the year
%                  quarter     double, 1..4
%                  listingUrl  string, the CKAN package_show URL
%
%   ACCURACY AND LIMITATIONS
%     - Not applicable: a pure name composer. Which quarters exist
%       (2018 Q4 to 2021 Q4 on 2026-11-29) is the listing's to say.
%
%   EXAMPLE
%     % internal use only; called by gracefoReading.fetchAeiLri1b:
%     a = gracefoReading.internal.aeiMonth(datetime(2020,1,1));
%
%   See also gracefoReading.fetchAeiLri1b
%
%   Toolbox:  gracefoReading v1.7.0
%   Created:  2026-11-29
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    t (1,1) datetime
end

m = dateshift(t, 'start', 'month');
m.Format = 'yyyy-MM';
tag = string(m);
a = struct( ...
    'month', m, ...
    'folder', "GRACEFO/LRI1B/AEI_v52/" + tag, ...
    'member', "AEI-LRI1B_v52_" + tag + ".tgz", ...
    'year', year(m), ...
    'quarter', ceil(month(m) / 3), ...
    'listingUrl', "https://data.uni-hannover.de/api/3/action/package_show?id=aei-lri1b-v52");
end
