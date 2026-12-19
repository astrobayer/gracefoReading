function front = optionsFront()
%OPTIONSFRONT  The options front and engine file of gracefoReading, for tOptionsEngine.
%
%   DESCRIPTION
%     tests/tOptionsEngine.m is carried word for word by every astrobayer
%     toolbox. It learns here, from the one toolbox-specific file of the
%     options tests, which front function it exercises, where the
%     toolbox's copy of the common engine lies, and the first component
%     of the identifiers the engine raises.
%
%       front = optionsFront();
%       opts = front.fn("readL1b");
%
%   COVERAGE
%     No test of its own: tOptionsEngine calls it in its setup, so a
%     wrong path or handle fails every test of that suite.
%
%   Toolbox:  gracefoReading v6.0.2
%   Created:  2026-12-17
%   Updated:  2026-12-18
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Fable 5.2, 2026-12-17; Claude Opus 5.5, 2026-12-18)

root = fileparts(fileparts(mfilename('fullpath')));
front.fn = @gracefoReading.optionSet;
front.engine = string(fullfile(root, '+gracefoReading', 'private', 'optionsEngine.m'));
front.prefix = "gracefoReading";
end
