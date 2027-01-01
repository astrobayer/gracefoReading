function checkTestFiles(folder, suite)
%CHECKTESTFILES  Refuse a test suite that lacks a test file of its folder.
%
%   SYNTAX
%     gracefoReading.internal.checkTestFiles(folder, suite)
%
%   DESCRIPTION
%     matlab.unittest.TestSuite.fromFolder leaves out a file that it
%     cannot read, such as one with a syntax error, and only warns. The
%     tests of that file are then neither failed nor incomplete, and a
%     run without them looks green. Every file t*.m of the folder must
%     therefore have given at least one test; the error names each file
%     that has not, and why.
%
%   INPUT
%     folder - string | char, 1x1
%                Absolute path of the folder the suite was made from.
%                Required, positional.
%
%     suite - matlab.unittest.Test, [1 x T]
%                The whole suite, before any test is left out by a tag.
%                Required, positional.
%
%   OUTPUT
%     (none) - returns silently when every file gave a test
%
%   ACCURACY AND LIMITATIONS
%     - Files of the folder itself are looked at, not of subfolders.
%     - A helper in the folder must not be named t*.m: it holds no test
%       and would be refused.
%     - A file that loads but lost some of its tests is not noticed.
%
%   ERRORS
%     gracefoReading:runTest:unreadable  a file t*.m gave no test
%     gracefoReading:path:notAbsolute    folder is a relative path
%
%   EXAMPLE
%     % the check of runTest_gracefoReading, here on an empty folder
%     folder = tempname;  mkdir(folder);
%     suite = matlab.unittest.TestSuite.fromFolder(folder);
%     gracefoReading.internal.checkTestFiles(folder, suite)
%     rmdir(folder);
%
%   See also runTest_gracefoReading, matlab.unittest.TestSuite
%
%   Toolbox:  gracefoReading v6.2.1
%   Created:  2027-01-01
%   Updated:  2027-01-01
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Opus 5.6, 2027-01-01 21:25 UTC)

arguments
    folder (1,1) string {gracefoReading.internal.mustBeAbsolutePath, mustBeFolder}
    suite (1,:) matlab.unittest.Test
end

files = dir(fullfile(folder, 't*.m'));
[~, names] = fileparts(string({files.name}));
lost = names(~ismember(names, string({suite.TestParentName})));
if isempty(lost)
    return
end
why = strings(size(lost));
for k = 1:numel(lost)
    why(k) = lost(k) + ".m: it holds no test";
    try
        matlab.unittest.TestSuite.fromFile(fullfile(folder, lost(k) + ".m"));
    catch err
        why(k) = lost(k) + ".m: " + err.message;
    end
end
error('gracefoReading:runTest:unreadable', '%d test file(s) gave no test:\n%s', ...
    numel(lost), strjoin(why, newline));
end
