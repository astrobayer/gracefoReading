function [pool, source] = resolvePool(given)
%RESOLVEPOOL  The data-pool root by the astrobayer order, without judging it.
%
%   SYNTAX
%     [pool, source] = gracefoReading.internal.resolvePool(given)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for the ORDER in which the pool root is
%     looked for (docs/DATA_POOL.md section 1). The first candidate
%     that is set decides, whether or not it names a folder:
%
%       1. given, the DataPool argument of the caller;
%       2. the environment variable DATAPOOL;
%       3. the MATLAB preference astrobayer/dataPool;
%       4. the environment variable READING_DATA_POOL, this toolbox's
%          old name, read for one release (1.6.0) only.
%
%     Nothing is raised and nothing is printed: gracefoReading.dataPool
%     turns the answer into an error or a warning, and the tests use
%     this function directly so that an unset pool skips their
%     real-data points instead of failing them. Internal function -
%     the public interface is gracefoReading.dataPool.
%
%   INPUT
%     given - string, 1x1
%                The caller's DataPool argument; "" when it gave none.
%                Required, positional.
%
%   OUTPUT
%     pool - string, 1x1
%                The pool root as it was found, "" when no candidate is
%                set. Not checked for being a folder.
%     source - string, 1x1
%                Which candidate answered: "argument", "DATAPOOL",
%                "preference", "READING_DATA_POOL", or "" when none.
%
%   ACCURACY AND LIMITATIONS
%     - A candidate set to the empty text counts as unset; one set to a
%       path that does not exist still decides, so a wrong DATAPOOL is
%       reported as wrong rather than passed over for a later, older
%       candidate.
%     - The hard-coded E:\DATAPOOL and the other toolboxes' old
%       preferences that docs/DATA_POOL.md lists are NOT read here:
%       gracefoReading never used them, so reading them now would be a
%       new behaviour, not a fallback.
%
%   EXAMPLE
%     % internal use only; called by gracefoReading.dataPool:
%     [p, s] = gracefoReading.internal.resolvePool("");
%
%   See also gracefoReading.dataPool
%
%   Toolbox:  gracefoReading v1.6.0
%   Created:  2026-11-28
%   Updated:  2026-11-28
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    given (1,1) string
end

pool = given;
source = "argument";
if strlength(pool) > 0
    return
end

pool = string(getenv('DATAPOOL'));
source = "DATAPOOL";
if strlength(pool) > 0
    return
end

if ispref('astrobayer', 'dataPool')
    pool = string(getpref('astrobayer', 'dataPool'));
    source = "preference";
    if strlength(pool) > 0
        return
    end
end

pool = string(getenv('READING_DATA_POOL'));
source = "READING_DATA_POOL";
if strlength(pool) > 0
    return
end

pool = "";
source = "";
end
