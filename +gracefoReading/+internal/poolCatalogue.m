function c = poolCatalogue()
%POOLCATALOGUE  The pool products gracefoReading documents, and where to get them.
%
%   SYNTAX
%     c = gracefoReading.internal.poolCatalogue()
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for this toolbox's data (docs/DATA_POOL.md
%     sections 4 to 6): every product it reads (those another toolbox
%     documents carry that toolbox as owner, and point to it), the folder pattern
%     below the pool where the user puts it, where to download it, which
%     files, and the licence. Every file stays exactly as it was
%     downloaded (docs/DATA_POOL.md section 2, revised 2026-12-01): the
%     archive products are read through gracefoReading.poolFiles, which
%     composes the archive names from folder and files below, and
%     gracefoReading.downloadL1a/downloadL1b download into folder from
%     "from" (2.3.0; no setup downloads), and gracefoReading.downloadItsg
%     (3.1.0) takes the server root from "ITSG-kinematic" and the pool
%     folder from "ITSG-other". setup_gracefoReading prints this
%     catalogue with [ok] or [missing] per product, docs/DATA_POOL.md
%     section 6 shows the same table, and testDataPoolConvention
%     compares the two.
%
%     Each product also names the files of it that the realdata test
%     tier reads (tests/testRealDataFull.m, tag "realdata"), with the
%     folder below the pool where they sit. The fast tests never read
%     the pool; they read the excerpts committed in tests/data/realdata.
%     Internal function - the public interface is setup_gracefoReading.
%
%   INPUT
%     (none)
%
%   OUTPUT
%     c - struct, [P x 1]
%                One element per product:
%                  id         string, short name
%                  name       string, what the folder holds (one line)
%                  folder     string, folder pattern below the pool,
%                             "/"-separated, ending in "/"; the
%                             placeholders are <yyyy>, <sat>, <product>
%                  from       string, landing page or URL pattern
%                  files      string [1 x F], file-name patterns to
%                             download, the upstream names; the
%                             placeholders are <yyyy-mm-dd>, <yyyy>,
%                             <mm> (month), <n> (quarter), <sat>
%                  unpack     string, "" for every product since 2.2.0
%                             (nothing is unpacked; kept for the setup
%                             report and the doc-sync test)
%                  licence    string
%                  owner      string, the toolbox that documents it
%                             (docs/DATA_POOL.md section 4)
%                  testFiles  string [1 x T], file names the realdata
%                             tier reads, in testFolder
%                  testFolder string, their folder below the pool
%                             (for an archived product, the folder of
%                             the archives that hold them)
%                  archived   logical, true when the files are archives
%                             the readers extract into the cache
%                             (gracefoReading.poolFiles)
%
%   ACCURACY AND LIMITATIONS
%     - The sets of the GRACE-FO archives were read from the server's
%       index on 2026-12-02: Level-1B noLRI, LRI, ACX (to 2024-05-31)
%       and ACX2 (from 2024-01-01); Level-1A noLRI, LRI and ACX2 (from
%       2026-06-12). A day lists every set; poolFiles opens those present.
%     - "[ok]" in the setup means a folder of the product holds at least
%       one file named like the product's files; it says nothing about
%       which days are there.
%       gracefoReading.verifyDataPool checks the files against their
%       published checksums.
%     - "ITSG-covariance" (3.1.0, owner 2026-12-05): the server's
%       folder is named covariance, its files kinematicOrbitCovariance;
%       both are kept as served (gracefoReading.downloadItsg).
%     - The licences were read on 2026-11-29: GRACE-FO and GRACE
%       Level-1 files name the NASA data policy in their header (no
%       restriction, CC0 by NASA's data-use guidance); the ITSG server's README grants use for any
%       application and asks for an acknowledgment, but names no
%       licence. AEI LRI1B is release v54 since 2.2.0 (the owner's
%       decision of 2026-12-01; v52 is no longer read). Its layout was
%       given by the owner (GRACEFO/LRI1B/AEI_v54/2018/
%       2018-month06_RL54_Level1B.tgz). The owner named AEI's share
%       (wolke7) on 2026-12-03; read then: v54 has four sub-releases
%       under the same file names (2023-04-04 to 2025-08-01), the share
%       marks 2024-09-01_05Hz as recommended, and neither the files'
%       header (license: N/A) nor the release notes state a licence.
%       The owner decided the same day: the recommended sub-release is
%       the one read, and the licence is MIT.
%       A month's archive holds its days flat as LRI1B_<date>_Y_54.txt;
%       the header names the sub-release in product_version.
%
%   EXAMPLE
%     % internal use only; called by setup_gracefoReading:
%     c = gracefoReading.internal.poolCatalogue();
%     {c.folder}'
%
%   See also setup_gracefoReading, gracefoReading.dataPool,
%            gracefoReading.verifyDataPool
%
%   Toolbox:  gracefoReading v5.0.1
%   Created:  2026-11-28
%   Updated:  2026-12-05
%   Author:   Matthias Weigelt with support of Anthropic Claude

isdc = "https://isdc-data.gfz.de/";
nasa = "NASA data policy (no restriction; cite the DOI in each file's header)";
testFolderL1b2020 = "GRACEFO/L1B/RL04/2020";   % the realdata tier's year

c = struct('id', {}, 'name', {}, 'folder', {}, 'from', {}, 'files', {}, ...
    'unpack', {}, 'licence', {}, 'owner', {}, 'testFiles', {}, 'testFolder', {}, ...
    'archived', {});

c(end+1) = localEntry("GRACEFO-L1B", ...
    "GRACE-FO Level-1B RL04, one archive per day and set, as downloaded", ...
    "GRACEFO/L1B/RL04/<yyyy>/", ...
    isdc + "grace-fo/Level-1B/JPL/INSTRUMENT/RL04/<yyyy>/", ...
    "gracefo_1B_<yyyy-mm-dd>_RL04.ascii." + ["noLRI", "LRI", "ACX", "ACX2"] + ".tgz", ...
    nasa, ...
    ["ACT1B_2020-01-01_C_04.txt", "AHK1B_2020-01-01_C_04.txt", ...
     "GNV1B_2020-01-01_C_04.txt", "KBR1B_2020-01-01_Y_04.txt", ...
     "SCA1B_2020-01-01_C_04.txt", "LHK1B_2020-01-01_C_04.txt", ...
     "LRI1B_2020-01-01_Y_04.txt", "ACH1B_2020-01-01_D_04.txt"], testFolderL1b2020, true);
c(end+1) = localEntry("GRACEFO-L1A", ...
    "GRACE-FO Level-1A RL04, one archive per day and set, as downloaded", ...
    "GRACEFO/L1A/RL04/<yyyy>/", ...
    isdc + "grace-fo/Level-1A/JPL/INSTRUMENT/RL04/<yyyy>/", ...
    "gracefo_1A_<yyyy-mm-dd>_RL04.ascii." + ["noLRI", "LRI", "ACX2"] + ".tgz", ...
    nasa, strings(1, 0), "", true);
c(end+1) = localEntry("GRACE-L1B", ...
    "GRACE Level-1B RL02 (classic), one archive per day, as downloaded", ...
    "GRACE/L1B/JPL/RL02/<yyyy>/", ...
    isdc + "grace/Level-1B/JPL/INSTRUMENT/RL02/<yyyy>/", ...
    "grace_1B_<yyyy-mm-dd>_02.tar.gz", nasa, strings(1, 0), "", true);
c(end+1) = localEntry("ITSG-kinematic", ...
    "ITSG (TU Graz) operational kinematic orbits, one .gz file per day", ...
    "ITSG/operational/<sat>/kinematicOrbit/<yyyy>/", ...
    "https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/" + ...
    "<sat>/kinematicOrbit/<yyyy>/", ...
    "<sat>_kinematicOrbit_<yyyy-mm-dd>.txt.gz", ...
    "none stated; the server's README grants use and asks for an acknowledgment", ...
    "GRACEFO-1_kinematicOrbit_2020-01-01.txt", ...
    "ITSG/operational/GRACEFO-1/kinematicOrbit/2020", false);
c(end+1) = localEntry("ITSG-covariance", ...
    "ITSG (TU Graz) operational kinematic-orbit covariances, one .gz file per day", ...
    "ITSG/operational/<sat>/covariance/<yyyy>/", ...
    "https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/" + ...
    "<sat>/covariance/<yyyy>/", ...
    "<sat>_kinematicOrbitCovariance_<yyyy-mm-dd>.txt.gz", ...
    "none stated; the server's README grants use and asks for an acknowledgment", ...
    strings(1, 0), "", false);
c(end+1) = localEntry("AEI-LRI1B", ...
    "AEI alternative LRI1B v54, one tgz per month, as downloaded", ...
    "GRACEFO/LRI1B/AEI_v54/<yyyy>/", ...
    "https://wolke7.aei.mpg.de/s/fDbWiMDKzEH56JK, folder " + ...
    "v54 RECOMMENDED VERSION/2024-09-01_05Hz RECOMMENDED VERSION/<yyyy>/", ...
    "<yyyy>-month<mm>_RL54_Level1B.tgz", ...
    "MIT (the owner, 2026-12-03; the files' header says license N/A)", ...
    strings(1, 0), "", true);
% Read, not documented here: the owner's section 6 says where to get it.
c(end+1) = localEntry("ITSG-other", ...
    "ITSG (TU Graz) operational orbits, attitude, forces (every product but kinematicOrbit)", ...
    "ITSG/operational/<sat>/<product>/<yyyy>/", ...
    "see NonGravForces, docs/DATA_POOL.md section 6", strings(1, 0), "", ...
    strings(1, 0), "", false, "NonGravForces");
c = c(:);
end

function e = localEntry(id, name, folder, from, files, licence, ...
        testFiles, testFolder, archived, owner)
% One catalogue element from ten positionals, in this order: id, name,
% folder, from, files, licence, testFiles, testFolder, archived and
% (optional, default "gracefoReading") owner; see OUTPUT for each field.
% unpack is "" for every product since 2.2.0: files stay as downloaded.
if nargin < 10
    owner = "gracefoReading";
end
e = struct('id', id, 'name', name, 'folder', folder, 'from', from, ...
    'files', files, 'unpack', "", 'licence', licence, ...
    'owner', owner, 'testFiles', testFiles, 'testFolder', testFolder, ...
    'archived', archived);
end
