function varargout = options(target, varargin)
%OPTIONS  Renamed gracefoReading.optionSet (6.0.0); this alias warns and calls it.
%
%   SYNTAX
%     opts = gracefoReading.options(target, ...)
%
%   DESCRIPTION
%     The front of the options was called options until 5.0.1. Since 6.0.0
%     it is gracefoReading.optionSet, as in every astrobayer toolbox (the
%     options standard, ci-admin docs/OPTIONS_STANDARD.md, R3: Windows file
%     names ignore case, so a function file options cannot sit beside a class
%     file Options).
%     This alias stays for one MAJOR release: it warns once per call and
%     returns what optionSet returns.
%
%   INPUT
%     target - string | char | struct, 1x1
%                As gracefoReading.optionSet. Optional.
%     varargin - cell, 1xN
%                As gracefoReading.optionSet.
%
%   OUTPUT
%     varargout - struct, 1x1 | string, 1xN | table, [N x 6]
%                As gracefoReading.optionSet.
%
%   ACCURACY AND LIMITATIONS
%     - Removed in 7.0.0.
%
%   ERRORS
%     As gracefoReading.optionSet.
%
%   WARNINGS
%     gracefoReading:options:deprecatedFront   on every call
%
%   EXAMPLE
%     opts = gracefoReading.optionSet("readL1b");   % instead of options
%
%   See also gracefoReading.optionSet
%
%   Toolbox:  gracefoReading v6.1.0
%   Created:  2026-12-18
%   Updated:  2026-12-18
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Opus 5.5, 2026-12-18)

warning("gracefoReading:options:deprecatedFront", ...
    "gracefoReading.options is gracefoReading.optionSet since 6.0.0; the alias goes in 7.0.0.");
if nargin < 1
    target = "";
end
if nargout == 0
    gracefoReading.optionSet(target, varargin{:});   % "-doc" prints, as before
else
    [varargout{1:nargout}] = gracefoReading.optionSet(target, varargin{:});
end
end
