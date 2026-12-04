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
%          writes when it is given 'DataPool'.
%
%     READING_DATA_POOL, the name this toolbox used until 1.5.0, was
%     read with a warning through 2.0.0 and is not read since 2.1.0.
%
%     When none is set the function refuses with an error that says
%     how to set one, rather than guessing a folder: a pool chosen by
%     guess would let the user's data and the tests look in different
%     places. A candidate that is set but names no folder is refused
%     too, and is not passed over for a later one.
%
%   INPUT
%     'DataPool' - string | char, 1x1
%                Pool root to use for this call; it is checked, not
%                stored (setupGraceFOReading stores it).
%                Default: "" (look up DATAPOOL, then the preference).
%
%   OUTPUT
%     pool - string, 1x1
%                Absolute path of the pool root, an existing folder.
%     source - string, 1x1
%                Where it came from: "argument", "DATAPOOL",
%                or "preference".
%
%   ACCURACY AND LIMITATIONS
%     - The folder must exist; this function never creates it
%       (setupGraceFOReading does, when it is given 'DataPool').
%     - No old name is read: not READING_DATA_POOL (since 2.1.0), and
%       not the hard-coded E:\DATAPOOL, ORBITINTEGRATION_DATAPOOL or a
%       per-toolbox preference, which gracefoReading never read.
%     - The environment is read when the function runs: a variable set
%       with setx after MATLAB started is not seen until MATLAB is
%       restarted.
%
%   ERRORS
%     gracefoReading:dataPool:notSet      no argument, no DATAPOOL and
%                                         no preference
%     gracefoReading:dataPool:notFolder   the candidate that decided
%                                         names no existing folder
%
%   EXAMPLE
%     % 1. check a folder before passing it on (here a new, empty one)
%     folder = tempname;
%     mkdir(folder);
%     [pool, src] = gracefoReading.dataPool('DataPool', folder)
%
%     % 2. where the setup and the realdata tests look (needs DATAPOOL
%     %    or the preference astrobayer/dataPool to be set)
%     pool = gracefoReading.dataPool()
%
%   See also setupGraceFOReading,
%            gracefoReading.verifyDataPool
%
%   Toolbox:  gracefoReading v3.0.0
%   Created:  2026-11-28
%   Updated:  2026-11-30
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
