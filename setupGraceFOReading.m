function setupGraceFOReading(options)
%SETUPGRACEFOREADING  Add the gracefoReading toolbox to the MATLAB path.
%
%   SYNTAX
%     setupGraceFOReading
%     setupGraceFOReading('Save', tf)
%     setupGraceFOReading(Save = tf)
%     run(fullfile(toolboxRoot, 'setupGraceFOReading.m'))
%
%   DESCRIPTION
%     Adds the toolbox root folder, which contains the +gracefoReading
%     namespace package, to the MATLAB path, saves the path with
%     savepath so that the toolbox is still there in the next session
%     (unless 'Save' is false), and registers the HTML documentation
%     with the doc browser where that is supported. Nothing is copied
%     or installed elsewhere, so removing the folder (and the path
%     entry) removes the toolbox.
%
%     'Save' exists so that an installer can offer the choice: with
%     Save = false the path change lasts for this session only, which
%     is what CI and a throw-away session want, because savepath
%     rewrites the pathdef.m that every later session starts from.
%
%     The tests/ folder is intentionally NOT added to the path, so that
%     test fixture names can never shadow toolbox or user functions;
%     run the suites by folder instead:
%       results = runtests(fullfile(toolboxRoot, 'tests'));
%
%   INPUT
%     'Save' - logical, 1x1
%                Save the path with savepath after adding the toolbox
%                root. false leaves pathdef.m untouched and the path
%                change lasts for this session only.
%                Options: true | false. Default: true.
%
%   OUTPUT
%     (none) - the MATLAB path is modified as a side effect (and saved,
%              see 'Save') and a short confirmation is printed
%
%   ACCURACY AND LIMITATIONS
%     - savepath writes the pathdef.m MATLAB reads at startup; on an
%       installation where that file is not writable (a shared or
%       read-only MATLAB folder) it fails. The failure is reported by
%       the savepath warning, not raised as an error: the toolbox IS on
%       the path for this session, only the saving failed. Use
%       Save = false there, or add the addpath call to startup.m.
%     - Documentation registration calls builddocsearchdb, which is
%       unavailable in some deployments and may warn on read-only
%       installations. The failure is caught and non-fatal: the HTML
%       pages remain usable directly from html/.
%     - MATLAB R2020b or later is required, because the toolbox uses
%       arguments blocks; older releases receive a warning here and
%       will fail later at parse time. The Save = tf call form needs
%       R2021a; 'Save', tf works on every supported release.
%     - Adding the toolbox root exposes the package folder, not the
%       functions themselves; every call therefore keeps the
%       gracefoReading. prefix, which is deliberate.
%
%   ERRORS
%     MATLAB:validation:IncompatibleSize  'Save' is not a scalar
%     MATLAB:validation:UnableToConvert   'Save' cannot be converted to
%                                         logical (text, cell, struct)
%     MATLAB:TooManyInputs                an unknown option name
%
%   WARNINGS
%     gracefoReading:setup:savepath    savepath failed (nonzero status
%                                      or an error); the path is set for
%                                      this session only
%     gracefoReading:setup:oldRelease  MATLAB older than R2020b
%
%   EXAMPLES
%     % 1. from the toolbox root: on the path now and in later sessions
%     setupGraceFOReading
%     [t, obs, aux] = gracefoReading.readL1b('ACT1B_2020-01-01_C_04.txt');
%
%     % 2. this session only (CI, a throw-away session)
%     setupGraceFOReading('Save', false)
%
%   See also gracefoReading.readL1b, gracefoReading.version, runCI, savepath
%
%   Toolbox:  gracefoReading v1.4.0
%   Created:  2026-08-01
%   Updated:  2026-11-28
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    options.Save (1,1) logical = true
end

here = fileparts(mfilename('fullpath'));
addpath(here);

if verLessThan('matlab', '9.9')  %#ok<VERLESSMATLAB>
    warning('gracefoReading:setup:oldRelease', ...
        ['gracefoReading uses arguments blocks and requires MATLAB ', ...
         'R2020b or later; this release may not work.']);
end

if options.Save
    localSavePath();
end

% register documentation (best effort; not available in all setups)
try
    builddocsearchdb(fullfile(here, 'html'));
catch
    % non-fatal: doc pages remain accessible directly from html/
end

fprintf('gracefoReading v%s on path. Try:\n', gracefoReading.version());
fprintf('  [t, obs, aux] = gracefoReading.readL1b(''ACT1B_2020-01-01_C_04.txt'');\n');
fprintf('  results = runtests(fullfile(''%s'', ''tests''));\n', here);
end

function localSavePath()
% savepath returns 1 when pathdef.m cannot be written; an error (a
% shadowed or broken savepath) is reported the same way, because in both
% cases the toolbox is on the path for this session and only the saving
% failed.
try
    status = savepath();
    reason = sprintf('savepath returned status %d', status);
catch err
    status = 1;
    reason = sprintf('savepath raised %s: %s', err.identifier, err.message);
end
if status ~= 0
    warning('gracefoReading:setup:savepath', ...
        ['gracefoReading is on the path for this session, but the path ', ...
         'could not be saved (%s). Make pathdef.m writable, run savepath ', ...
         'by hand, or call setupGraceFOReading(''Save'', false).'], reason);
end
end
