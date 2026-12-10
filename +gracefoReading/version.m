function [versionString, info] = version()
%VERSION  Version and release metadata of the gracefoReading toolbox.
%
%   SYNTAX
%     v = gracefoReading.version()
%     [v, info] = gracefoReading.version()
%
%   DESCRIPTION
%     Returns the toolbox version as a semantic version string,
%     allowing downstream scripts and processing chains to assert a
%     minimum version programmatically instead of trusting folder
%     names. The second output adds release metadata. The version
%     string is also part of the cache key used by readL1b, so caches
%     written by an older toolbox are never reused after an upgrade.
%
%   INPUT
%     (none)
%
%   OUTPUT
%     versionString - char, [1 x C]
%                Semantic version, e.g. '1.1.0'.
%     info - struct, 1x1
%                  version       char, same as versionString
%                  date          char, release date 'yyyy-MM-dd'
%                  developedWith char, authorship and model note
%                  license       char, 'MIT'
%
%   ACCURACY AND LIMITATIONS
%     - Contents.m is the one version authority (ci-actions
%       matlab-release, mode file): its second line, "% Version X.Y.Z
%       yyyy-MM-dd", is read at the first call and kept for the session
%       (since 2.7.0; before, this file held a copy of the literal).
%       The help footers and the generated pages are checked against
%       the same line. Tests must never pin a version literal
%       themselves, since that breaks on the next bump.
%     - String comparison of semantic versions is lexicographic and
%       only reliable while all components stay single-digit; for
%       robust checks compare the numeric parts, e.g.
%       sscanf(gracefoReading.version(), '%d.%d.%d').
%
%   ERRORS
%     gracefoReading:version:noVersionLine   Contents.m has no line
%                                            "% Version X.Y.Z  yyyy-MM-dd"
%                                            (a damaged installation).
%
%   EXAMPLE
%     % 1. simple assertion in a processing script
%     assert(string(gracefoReading.version()) >= "1.0.0")
%
%     % 2. numeric comparison, robust beyond version 9
%     v = sscanf(gracefoReading.version(), '%d.%d.%d')';
%     assert(v(1) > 1 || (v(1) == 1 && v(2) >= 0))
%
%   See also gracefoReading.readL1b
%
%   Toolbox:  gracefoReading v3.1.1
%   Created:  2026-08-01
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

persistent cached
if isempty(cached)
    cached = localReadContents( ...
        fullfile(fileparts(mfilename('fullpath')), 'Contents.m'));
end
versionString = cached.version;
info = struct( ...
    'version', cached.version, ...
    'date', cached.date, ...
    'developedWith', 'Matthias Weigelt with support of Anthropic Claude', ...
    'license', 'MIT');
end

% ========================================================================
function meta = localReadContents(contentsFile)
% Version and date from the line "% Version X.Y.Z  yyyy-MM-dd".
tok = regexp(fileread(contentsFile), ...
    '%\s*Version\s+(\d+\.\d+\.\d+)\s+(\d{4}-\d{2}-\d{2})', 'tokens', 'once');
if isempty(tok)
    error('gracefoReading:version:noVersionLine', ...
        'No line "%% Version X.Y.Z  yyyy-MM-dd" in %s.', contentsFile);
end
meta = struct('version', tok{1}, 'date', tok{2});
end
