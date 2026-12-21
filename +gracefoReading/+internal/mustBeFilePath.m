function mustBeFilePath(p, mode)
%MUSTBEFILEPATH  Validate that every element names a data FILE: absolute, or a bare name on the path.
%
%   SYNTAX
%     gracefoReading.internal.mustBeFilePath(p)
%     gracefoReading.internal.mustBeFilePath(p, "exist")
%
%   DESCRIPTION
%     The rule for FILES (docs/DATA_POOL.md section 1, amended
%     2026-12-11 by the owner: "A filename on the Matlab path shall be
%     fine"). A file is named by
%       - its absolute path (gracefoReading.internal.mustBeAbsolutePath),
%         or
%       - a BARE file name, without any folder part, that which() finds:
%         on the MATLAB path, the current folder included (MATLAB
%         searches it first).
%     Anything else is refused with gracefoReading:path:notAbsolute: a
%     name with a folder part ("sub/a.txt", "./a.txt", "..\a.txt"), a
%     drive-relative name ("C:a.txt"), "~/...", "" and a bare name which()
%     does not find. FOLDERS stay absolute only (mustBeAbsolutePath). A
%     reader that accepts a bare name works on the full path
%     gracefoReading.internal.resolveFilePath returns, so the result
%     never depends on the current folder after the call starts.
%     Written as an argument validator.
%
%   INPUT
%     p         - string | char | cellstr, [N x M]
%                 The name(s) to judge. Required, positional.
%     mode      - string, [1 x 1], "" (default) | "exist"
%                 "exist": an absolute element must also be an existing
%                 file (mustBeFile); a bare name is found by which()
%                 anyway. A text, not a logical: an arguments block
%                 admits only literals as extra validator inputs.
%
%   OUTPUT
%     (none) - returns silently when every element is acceptable
%
%   ACCURACY AND LIMITATIONS
%     - An empty array (0 elements) passes, as in mustBeAbsolutePath.
%     - which() returns the first match in the MATLAB search order; two
%       files of one name on the path resolve to the first.
%     - A bare name is resolved when the reader runs, not when the path
%       changes later.
%
%   ERRORS
%     gracefoReading:path:notAbsolute   an element is neither absolute
%                                       nor a bare name on the path
%     MATLAB:validators:mustBeFile      "exist" and an absolute element
%                                       is not a file
%
%   EXAMPLE
%     gracefoReading.internal.mustBeFilePath("ACT1B_2020-01-01_C_04.txt")  % if on the path
%
%   See also gracefoReading.internal.resolveFilePath,
%            gracefoReading.internal.mustBeAbsolutePath, which
%
%   Toolbox:  gracefoReading v6.1.0
%   Created:  2026-12-11
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Opus 5.5, 2026-12-11)

if nargin < 2
    mode = "";
end
mustExist = string(mode) == "exist";
p = string(p);
for k = 1:numel(p)
    if isBareOnPath(p(k))
        continue
    end
    gracefoReading.internal.mustBeAbsolutePath(p(k));
    if mustExist
        mustBeFile(p(k));
    end
end
end

function tf = isBareOnPath(s)
% a name without any folder part that which() finds as a file
tf = false;
if ismissing(s) || strlength(s) == 0 || any(s == [".", ".."]) || ...
        contains(s, ["/", "\", ":", "~", "*", "?"])
    return
end
w = which(char(s));
tf = ~isempty(w) && isfile(w);
end
