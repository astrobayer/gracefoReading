function [pool, source] = dataPool(options)
%DATAPOOL  Root folder of the astrobayer data pool.
%
%   SYNTAX
%     pool = gracefoReading.dataPool()
%     pool = gracefoReading.dataPool('DataPool', folder)
%     [pool, source] = gracefoReading.dataPool(...)
%
%   DESCRIPTION
%     All data of all astrobayer toolboxes live below one folder, the
%     pool (docs/DATA_POOL.md). Every toolbox finds it the same way,
%     and this function is gracefoReading's implementation of that
%     rule. The first of these that is set decides:
%
%       1. the 'DataPool' argument;
%       2. the environment variable DATAPOOL;
%       3. the MATLAB preference astrobayer/dataPool, which
%          setupGraceFOReading (and every other astrobayer setup)
%          writes when it is given 'DataPool';
%       4. READING_DATA_POOL, the name this toolbox used until 1.5.0,
%          read for this release only and with a warning naming the
%          replacement.
%
%     When none is set the function refuses with an error that says
%     how to set one, rather than guessing a folder: a pool chosen by
%     guess would scatter downloads of several hundred megabytes over
%     the disk. A candidate that is set but names no folder is refused
%     too, and is not passed over for a later one.
%
%   INPUT
%     'DataPool' - string | char, 1x1
%                Pool root to use for this call; it is checked, not
%                stored (setupGraceFOReading stores it).
%                Default: "" (look up DATAPOOL, the preference, then
%                READING_DATA_POOL).
%
%   OUTPUT
%     pool - string, 1x1
%                Absolute path of the pool root, an existing folder.
%     source - string, 1x1
%                Where it came from: "argument", "DATAPOOL",
%                "preference" or "READING_DATA_POOL".
%
%   ACCURACY AND LIMITATIONS
%     - The folder must exist; this function never creates it
%       (setupGraceFOReading does, when it is given 'DataPool').
%     - Only this toolbox's old variable is read as a fallback. The
%       other old names docs/DATA_POOL.md lists (E:\DATAPOOL hard-coded,
%       ORBITINTEGRATION_DATAPOOL, the per-toolbox preferences) were
%       never read by gracefoReading and are not read now.
%     - The environment is read when the function runs: a variable set
%       with setx after MATLAB started is not seen until MATLAB is
%       restarted.
%
%   ERRORS
%     gracefoReading:dataPool:notSet      no argument, no DATAPOOL, no
%                                         preference and no
%                                         READING_DATA_POOL
%     gracefoReading:dataPool:notFolder   the candidate that decided
%                                         names no existing folder
%
%   WARNINGS
%     gracefoReading:dataPool:legacyVariable  the pool came from
%                                         READING_DATA_POOL; set DATAPOOL
%                                         instead (read for 1.6.0 and 1.7.0 only)
%
%   EXAMPLES
%     % 1. where downloads and real-data tests look
%     pool = gracefoReading.dataPool()
%
%     % 2. check a folder before passing it on
%     [pool, src] = gracefoReading.dataPool('DataPool', "E:\DATAPOOL");
%
%   See also gracefoReading.fetchL1b, setupGraceFOReading,
%            gracefoReading.verifyDataPool
%
%   Toolbox:  gracefoReading v1.7.0
%   Created:  2026-11-28
%   Updated:  2026-11-28
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    options.DataPool (1,1) string = ""
end

[pool, source] = gracefoReading.internal.resolvePool(options.DataPool);

if source == ""
    error('gracefoReading:dataPool:notSet', ...
        ['No data pool is set. Set it once, either with the environment ', ...
         'variable DATAPOOL (Windows: setx DATAPOOL E:\\DATAPOOL, then ', ...
         'restart MATLAB) or with setupGraceFOReading(''DataPool'', folder), ', ...
         'which stores it in the preference astrobayer/dataPool.']);
end

if ~isfolder(pool)
    error('gracefoReading:dataPool:notFolder', ...
        'The data pool from %s is "%s", which is not an existing folder.', ...
        source, pool);
end

if source == "READING_DATA_POOL"
    warning('gracefoReading:dataPool:legacyVariable', ...
        ['The data pool came from READING_DATA_POOL, which is read for ', ...
         'gracefoReading 1.6.0 and 1.7.0 only. Set DATAPOOL to "%s" instead.'], pool);
end

pool = string(localAbsolute(pool));
end

function p = localAbsolute(p)
% A relative pool would move with the working directory, so it is made
% absolute against MATLAB's current folder (java.io.File alone would
% resolve against the JVM's start folder, which is a different one), and
% "." and ".." are folded away. Junctions and links are NOT resolved: the
% pool keeps the name the user gave it.
f = java.io.File(char(p));
if ~f.isAbsolute()
    f = java.io.File(pwd, char(p));
end
p = char(f.toPath().normalize().toString());
end
