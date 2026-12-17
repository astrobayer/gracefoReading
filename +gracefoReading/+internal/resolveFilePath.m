function f = resolveFilePath(p)
%RESOLVEFILEPATH  The full path of each data file: absolute as given, a bare name through which().
%
%   SYNTAX
%     f = gracefoReading.internal.resolveFilePath(p)
%
%   DESCRIPTION
%     Companion of gracefoReading.internal.mustBeFilePath, called first
%     in the body of a reader whose arguments block applied it: an
%     absolute element is returned as given; a bare file name is
%     returned as the full path which() finds for it (the MATLAB path,
%     the current folder included). From then on the reader works on
%     that one file (docs/DATA_POOL.md section 1, amended 2026-12-11).
%
%   INPUT
%     p - string | char | cellstr, [N x M]  names that passed mustBeFilePath
%
%   OUTPUT
%     f - string, [N x M]  absolute paths
%
%   ACCURACY AND LIMITATIONS
%     - An element that is neither absolute nor found is returned as
%       given; mustBeFilePath has refused it before.
%
%   ERRORS
%     none
%
%   EXAMPLE
%     f = gracefoReading.internal.resolveFilePath("TN-01_SOE.txt")   % on the path
%
%   See also gracefoReading.internal.mustBeFilePath, which
%
%   Toolbox:  gracefoReading v5.0.0
%   Created:  2026-12-11
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Opus 5.5, 2026-12-11)

f = string(p);
for k = 1:numel(f)
    s = f(k);
    if ismissing(s) || strlength(s) == 0 || contains(s, ["/", "\", ":", "~", "*", "?"])
        continue
    end
    w = which(char(s));
    if ~isempty(w) && isfile(w)
        f(k) = string(w);
    end
end
end
