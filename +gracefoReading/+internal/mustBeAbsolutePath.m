function mustBeAbsolutePath(p)
%MUSTBEABSOLUTEPATH  Validate that every element names an absolute path.
%
%   SYNTAX
%     gracefoReading.internal.mustBeAbsolutePath(p)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for the rule "a function takes absolute
%     paths" (docs/DATA_POOL.md section 1, revised 2026-12-11): no
%     function of the toolbox resolves a file or folder against the
%     current folder, an environment variable or a preference, so the
%     result of a call never depends on where MATLAB happens to stand.
%     The function is written as an argument validator and is used in
%     the arguments blocks of every function that takes a file or a
%     folder, ahead of mustBeFile / mustBeFolder, so that a relative
%     name is refused as relative, not as "not found".
%
%     Absolute means:
%       Windows  a drive root ("C:\..." or "C:/...") or a UNC path
%                ("\\server\share\..." or "//server/share/...");
%       others   a path that starts with "/".
%     The text is judged as written: nothing is looked up on disk, and
%     "." or ".." segments after the root are allowed.
%
%   INPUT
%     p - string | char | cellstr, [N x M]
%                The path(s) to judge. Every element must be absolute.
%                Required, positional.
%
%   OUTPUT
%     (none) - returns silently when every element is absolute
%
%   ACCURACY AND LIMITATIONS
%     - An empty text ("") is not absolute and is refused; an EMPTY
%       ARRAY (0 elements) passes, so that an optional list may stay
%       empty.
%     - "\folder" and "C:folder" on Windows are relative to the current
%       drive or to the drive's current folder and are refused.
%     - "~" is not expanded by MATLAB's file functions and is refused.
%     - Existence is not checked here; combine with mustBeFile or
%       mustBeFolder.
%
%   ERRORS
%     gracefoReading:path:notAbsolute   an element is empty or relative;
%                                       the message names it and shows
%                                       how to make it absolute
%
%   EXAMPLE
%     % 1. passes (a path below the temporary folder is absolute)
%     gracefoReading.internal.mustBeAbsolutePath(fullfile(tempdir, "a.txt"))
%
%     % 2. refused: relative to the current folder
%     try
%         gracefoReading.internal.mustBeAbsolutePath("ACT1B_2020-01-01_C_04.txt")
%     catch err
%         disp(err.identifier)
%     end
%
%   See also mustBeFile, mustBeFolder, gracefoReading.dataPool,
%            setup_gracefoReading
%
%   Toolbox:  gracefoReading v6.1.0
%   Created:  2026-12-11
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Fable 5.2, 2026-12-11)

p = string(p);
if ispc
    absolute = ~cellfun(@isempty, regexp(cellstr(p(:)), ...
        '^([A-Za-z]:[\\/]|\\\\[^\\/]|//[^\\/])', 'once'));
else
    absolute = startsWith(p(:), "/");
end
if ~all(absolute)
    bad = p(:);
    bad = bad(~absolute);
    error('gracefoReading:path:notAbsolute', ...
        ['"%s" is not an absolute path. The functions of gracefoReading ', ...
         'take absolute paths only (docs/DATA_POOL.md section 1); build ', ...
         'one with fullfile(folder, name), where folder is absolute, ', ...
         'e.g. fullfile(pwd, "%s").'], bad(1), bad(1));
end
end
