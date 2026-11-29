function f = itsgKinematicFile(day, satellite)
%ITSGKINEMATICFILE  URL, pool folder and name of one ITSG kinematic-orbit day file.
%
%   SYNTAX
%     f = gracefoReading.internal.itsgKinematicFile(day, satellite)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for the ITSG (TU Graz) operational
%     kinematic-orbit file names, the server path they are served under
%     and the pool folder they are kept in (docs/DATA_POOL.md sections 3
%     and 6; gracefoReading owns ITSG/operational/<sat>/kinematicOrbit/
%     since the owner's decision of 2026-11-29). The server and the pool
%     use the same <sat>/kinematicOrbit/<yyyy>/ tail, and the file is
%     kept as served, gzip-compressed:
%
%       https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/
%           GRACEFO-1/kinematicOrbit/2020/GRACEFO-1_kinematicOrbit_2020-01-01.txt.gz
%       <pool>/ITSG/operational/GRACEFO-1/kinematicOrbit/2020/
%
%     tests/testDataSources compares the URL composed here with the one
%     tests/data/SOURCES.json records. Internal function - the public
%     interface is gracefoReading.fetchKinematicOrbit.
%
%   INPUT
%     day - datetime, 1x1
%                The calendar day. Required, positional.
%     satellite - string, 1x1
%                Options: "GRACE-1" | "GRACE-2" | "GRACEFO-1" | "GRACEFO-2"
%                (the server's names). Required, positional.
%
%   OUTPUT
%     f - struct, 1x1
%                  url     string, the https URL
%                  folder  string, the folder below the pool, "/" separated
%                  name    string, the file name
%
%   ACCURACY AND LIMITATIONS
%     - Not applicable: a pure name composer. Whether the server has the
%       day (GRACE 2002-2017, GRACE-FO from 2018) is the server's to say.
%
%   ERRORS
%     MATLAB:validators:mustBeMember  satellite not one of the four
%
%   EXAMPLE
%     % internal use only; called by gracefoReading.fetchKinematicOrbit:
%     f = gracefoReading.internal.itsgKinematicFile(datetime(2020,1,1), "GRACEFO-1");
%
%   See also gracefoReading.fetchKinematicOrbit, gracefoReading.readItsgProduct
%
%   Toolbox:  gracefoReading v1.7.0
%   Created:  2026-11-29
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    day (1,1) datetime
    satellite (1,1) string {mustBeMember(satellite, ...
        ["GRACE-1", "GRACE-2", "GRACEFO-1", "GRACEFO-2"])}
end

yyyy = string(year(day));
name = satellite + "_kinematicOrbit_" + string(datetime(day, 'Format', 'yyyy-MM-dd')) ...
    + ".txt.gz";
tail = satellite + "/kinematicOrbit/" + yyyy;
f = struct( ...
    'url', "https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/" ...
        + tail + "/" + name, ...
    'folder', "ITSG/operational/" + tail, ...
    'name', name);
end
