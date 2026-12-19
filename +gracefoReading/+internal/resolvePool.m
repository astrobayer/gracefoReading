function [pool, source] = resolvePool(given)
%RESOLVEPOOL  The data-pool root by the astrobayer order, without judging it.
%
%   SYNTAX
%     [pool, source] = gracefoReading.internal.resolvePool(given)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for the ORDER in which the root of a data
%     pool is looked for by the optional helper gracefoReading.dataPool
%     (docs/DATA_POOL.md section 1, revised 2026-12-11). The first
%     candidate that is set decides, whether or not it names a folder:
%
%       1. given, the DataPool argument of the caller;
%       2. the environment variable DATAPOOL.
%
%     The MATLAB preference astrobayer/dataPool was the third candidate
%     through 3.1.1 and is not read since 4.0.0: no setup stores a data
%     location any more. READING_DATA_POOL, this toolbox's old name, is
%     not read since 2.1.0.
%
%     No function that reads, lists, verifies or downloads data calls
%     this: they take the folder by absolute path. Only
%     gracefoReading.dataPool, the tests and tools/reportPool.m do.
%
%     Nothing is raised and nothing is printed: gracefoReading.dataPool
%     turns the answer into an error, and the tests use this function
%     directly so that an unset pool skips their real-data points
%     instead of failing them. Internal function - the public interface
%     is gracefoReading.dataPool.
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
%                or "" when none.
%
%   ACCURACY AND LIMITATIONS
%     - A candidate set to the empty text counts as unset; one set to a
%       path that does not exist still decides, so a wrong DATAPOOL is
%       reported as wrong rather than passed over for a later, older
%       candidate.
%     - No preference and no hard-coded folder is read.
%
%   EXAMPLE
%     % internal use only; called by gracefoReading.dataPool:
%     [p, s] = gracefoReading.internal.resolvePool("");
%
%   See also gracefoReading.dataPool
%
%   Toolbox:  gracefoReading v6.0.3
%   Created:  2026-11-28
%   Updated:  2026-12-11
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

pool = "";
source = "";
end
