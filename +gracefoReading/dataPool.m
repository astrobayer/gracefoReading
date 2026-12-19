function [pool, source] = dataPool(varargin)
%DATAPOOL  Optional helper: the absolute root of your data folder (pool).
%
%   SYNTAX
%     pool = gracefoReading.dataPool()
%     pool = gracefoReading.dataPool('DataPool', folder)
%     [pool, source] = gracefoReading.dataPool(...)
%
%   DESCRIPTION
%     No function of gracefoReading looks a data folder up by itself:
%     the readers take the absolute path of a file, and
%     gracefoReading.poolFiles, findL1bFiles, verifyDataPool and the
%     download functions take the absolute path of a folder
%     (docs/DATA_POOL.md section 1, revised 2026-12-11). This function
%     is the optional convenience for users who keep all their data
%     below one folder, the pool, in the layout setup_gracefoReading
%     prints: it returns that folder's absolute path, to be passed on.
%     The first of these that is set decides:
%
%       1. the 'DataPool' argument (it is checked and returned);
%       2. the environment variable DATAPOOL.
%
%     When none is set the function refuses with an error that says
%     how to set one, rather than guessing a folder. A candidate that
%     is set but is relative or names no folder is refused too, and is
%     not passed over for a later one.
%
%   INPUT
%     'DataPool' - string | char, 1x1
%                Absolute path of the pool root; it is checked, not
%                stored.
%                Default: "" (look up DATAPOOL).
%
%   OUTPUT
%     pool - string, 1x1
%                Absolute path of the pool root, an existing folder,
%                with "." and ".." segments folded away.
%     source - string, 1x1
%                Where it came from: "argument" or "DATAPOOL".
%
%   ACCURACY AND LIMITATIONS
%     - The folder must exist; nothing in the toolbox creates it.
%     - Changed in 4.0.0: the preference astrobayer/dataPool is no
%       longer read (no setup stores a data location), a relative
%       folder is refused instead of being resolved against the current
%       folder, and no other function calls this one implicitly.
%     - No old name is read: not READING_DATA_POOL (since 2.1.0), and
%       not the hard-coded E:\DATAPOOL, ORBITINTEGRATION_DATAPOOL or a
%       per-toolbox preference, which gracefoReading never read.
%     - The environment is read when the function runs: a variable set
%       with setx after MATLAB started is not seen until MATLAB is
%       restarted.
%     - Junctions and links are not resolved: the pool keeps the name
%       it was given.
%
%   ERRORS
%     gracefoReading:options:<kind>
%       an option is unknown (unknownName, with the nearest name), of the
%       wrong class, size or range (badType, badSize, badRange), not admitted
%       (notAllowed), or given with its deprecated alias (duplicateName);
%       every problem of a call in one error (since 6.0.0)
%     gracefoReading:dataPool:notSet      no argument and no DATAPOOL
%     gracefoReading:path:notAbsolute     the candidate that decided is
%                                         a relative path
%     gracefoReading:dataPool:notFolder   the candidate that decided
%                                         names no existing folder
%
%   EXAMPLE
%     % 1. check a folder before passing it on (here a new, empty one)
%     folder = tempname;
%     mkdir(folder);
%     [pool, src] = gracefoReading.dataPool('DataPool', folder)
%
%     % 2. the pool of this machine, passed on explicitly (needs the
%     %    environment variable DATAPOOL)
%     %   pool = gracefoReading.dataPool();
%     %   f = gracefoReading.poolFiles("GRACEFO-L1B", "2020-01-01", 'DataPool', pool);
%
%   See also setup_gracefoReading, gracefoReading.poolFiles,
%            gracefoReading.verifyDataPool
%
%   Toolbox:  gracefoReading v6.0.2
%   Created:  2026-11-28
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Fable 5.2, 2026-12-11)

arguments (Repeating)
    varargin
end
options = gracefoReading.internal.optionsEntry("dataPool", string.empty, varargin);
[pool, source] = gracefoReading.internal.resolvePool(options.DataPool);

if source == ""
    error('gracefoReading:dataPool:notSet', ...
        ['No data pool is set. Pass the absolute path of your data folder ', ...
         'as ''DataPool'', or set the environment variable DATAPOOL ', ...
         '(Windows: setx DATAPOOL E:\\DATAPOOL, then restart MATLAB). ', ...
         'setup_gracefoReading prints which data go where.']);
end

gracefoReading.internal.mustBeAbsolutePath(pool);
if ~isfolder(pool)
    error('gracefoReading:dataPool:notFolder', ...
        'The data pool from %s is "%s", which is not an existing folder.', ...
        source, pool);
end

pool = string(localAbsolute(pool));
end

function p = localAbsolute(p)
% "." and ".." are folded away. Junctions and links are NOT resolved: the
% pool keeps the name the user gave it. p is absolute (checked above).
p = char(java.io.File(char(p)).toPath().normalize().toString());
end
