% GRACEFOREADING  GRACE-FO Level-1B ASCII data reading toolbox (+gracefoReading).
% Version 6.0.1  2026-12-19
%
% Reading
%   gracefoReading.readL1b               - Read one Level-1B product file (ASCII, binary, .gz).
%   gracefoReading.readL1bMulti          - Read and concatenate several Level-1B files.
%   gracefoReading.readL1bDay            - All Level-1B products of a day and satellite,
%                                          kept as ONE daily .mat file.
%   gracefoReading.readItsgProduct       - Read a TU Graz (ITSG) satellite orbit
%                                          product: orbit, covariance, attitude, forces.
%   gracefoReading.readItsgProductMulti  - Read and concatenate several ITSG files.
%
% Batch tools
%   gracefoReading.findL1bFiles          - Locate product files in an archive by
%                                          product/date/satellite, with coverage report.
%   gracefoReading.findItsgFiles         - Locate ITSG product files by product/date,
%                                          with coverage report.
%   gracefoReading.findGaps              - Detect sampling gaps and contiguous segments.
%   gracefoReading.verifyDataPool        - Verify a data pool against the
%                                          checksums its sources published.
%   gracefoReading.readEventList         - Read the official TN-01 / TN-01a
%                                          event lists into an event table.
%
% Data folder (pool) - every function takes it by absolute path
%   gracefoReading.dataPool              - Optional helper: the absolute pool root
%                                          ('DataPool' argument, else DATAPOOL).
%   gracefoReading.poolFiles             - The files of a day of a product, taken
%                                          from its archives in the pool as downloaded.
%   gracefoReading.downloadL1b           - Download GRACE-FO Level-1B archives from
%                                          ISDC (HTTPS) into the pool; all or update.
%   gracefoReading.downloadL1a           - Download GRACE-FO Level-1A archives from
%                                          ISDC (HTTPS) into the pool; all or update.
%   gracefoReading.downloadItsg          - Download TU Graz (ITSG) daily orbit
%                                          products (HTTPS) into the pool; all or update.
%   (The download functions run only when called, with the folder to fill.)
%
% Setup and tests (in the repository root, one entry point each)
%   setup_gracefoReading                 - Path (saved), documentation, and where
%                                          each product comes from; downloads nothing.
%   runTest_gracefoReading               - Run the tests: "fast" (default) or "deep".
%
% Utilities
%   gracefoReading.decodeQualFlags       - Decode bit-string quality/product flags
%                                          using the file's own header metadata.
%   gracefoReading.checkQuaternionNorm   - Unit-norm sanity check for SCA1B quaternions.
%   gracefoReading.writeGroopsInstrument - Export to GROOPS ASCII instrument format.
%   gracefoReading.readGroopsInstrument  - Read GROOPS ASCII instrument files.
%   gracefoReading.optionSet             - The options of a gracefoReading function: complete, checked, stamped.
%   gracefoReading.options               - Renamed gracefoReading.optionSet (6.0.0); this alias warns and calls it.
%   gracefoReading.version               - Toolbox version for programmatic checks.
%
% Use "doc gracefoReading.readL1b" for full reference pages, or
% "help gracefoReading.<functionName>" for plain text.
%
% Validated against real GRACE-FO RL04 files (ACT1B, GNV1B, SCA1B,
% THR1B, KBR1B, LRI1B, MAS1B, AHK1B, LHK1B); see tests/testRealData.m.
% Classic GRACE RL02 binary products (ACC1B, SCA1B, GNV1B, KBR1B,
% THR1B, MAS1B, MAG1B, AHK1B) are validated against real 2008 files in
% BOTH the binary and the ASCII variant; see tests/testClassicProducts.m.
%
%   Toolbox:  gracefoReading v6.0.1
%   Created:  2026-08-01
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude
