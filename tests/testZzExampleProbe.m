classdef testZzExampleProbe < matlab.unittest.TestCase
%TESTZZEXAMPLEPROBE  Temporary probe: do the help examples run (2.6.0)?
%
%   DESCRIPTION
%     Not a test: runs every help EXAMPLE block (public and internal) in
%     its own workspace, cwd = a copy of tests/realdata, and the README
%     quick start, and prints RAN or FAILED per block into the CI log.
%     Removed before any merge.
%
%   COVERAGE
%     none (probe)
%
%   Toolbox:  gracefoReading v3.0.0
%   Created:  2026-12-03
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

    methods (Test)
        function probeHelpExamples(tc)
            root = string(fileparts(fileparts(mfilename('fullpath'))));
            d = [dir(fullfile(root, '+gracefoReading', '*.m')); ...
                 dir(fullfile(root, '+gracefoReading', '+internal', '*.m'))];
            files = string(fullfile({d.folder}, {d.name}))';
            skip = ["downloadL1a", "downloadL1b", "poolFiles", "verifyDataPool", ...
                    "isdcDownload", "isdcTransport", "Contents"];
            work = string(tempname);
            mkdir(work);
            copyfile(fullfile(root, 'tests', 'realdata', '*'), work);
            old = cd(work);
            restore = onCleanup(@() cd(old)); %#ok<NASGU>
            for f = files'
                [~, name] = fileparts(f);
                if any(name == skip)
                    fprintf('EXAMPLE %s SKIPPED (network or pool)\n', name);
                    continue
                end
                ex = localExample(f);
                if strlength(ex) == 0
                    fprintf('EXAMPLE %s NONE\n', name);
                    continue
                end
                msg = localRun(ex);
                if msg == ""
                    fprintf('EXAMPLE %s RAN\n', name);
                else
                    fprintf('EXAMPLE %s FAILED %s\n', name, msg);
                end
            end
            tc.verifyTrue(true);
        end

        function probeReadmeQuickStart(tc)
            work = string(tempname);
            mkdir(work);
            old = cd(work);
            p = path;
            restore = onCleanup(@() localRestore(old, p)); %#ok<NASGU>
            code = ['evalc(''setupGraceFOReading(''''Save'''', false)''); ', ...
                'f = fullfile(fileparts(which(''setupGraceFOReading'')), ''tests'', ', ...
                '''realdata'', ''ACT1B_2020-01-01_C_04.txt''); ', ...
                '[time, obs, aux] = gracefoReading.readL1b(f);'];
            msg = localRun(string(code));
            fprintf('README quickstart %s\n', ifelse(msg == "", "RAN", "FAILED " + msg));
            tc.verifyTrue(true);
        end
    end
end

function out = ifelse(c, a, b)
if c, out = a; else, out = b; end
end

function msg = localRun(ex)
msg = "";
try
    evalc(char(ex));
catch err
    msg = "[" + string(err.identifier) + "] " + regexprep(string(err.message), '\s+', ' ');
end
end

function ex = localExample(f)
fileLines = splitlines(string(fileread(f)));
i0 = find(~cellfun(@isempty, regexp(fileLines, '^%\s{1,4}EXAMPLES?\s*$')), 1);
ex = "";
if isempty(i0)
    return
end
body = strings(0, 1);
for k = i0 + 1:numel(fileLines)
    l = fileLines(k);
    if ~startsWith(l, "%") || ~isempty(regexp(l, '^%\s{1,4}[A-Z][A-Z ()]+$', 'once')) ...
            || startsWith(strtrim(erase(l, "%")), "See also") ...
            || startsWith(strtrim(erase(l, "%")), "Toolbox:")
        break
    end
    body(end + 1) = extractAfter(l, 1); %#ok<AGROW>
end
ex = strjoin(body, newline);
end

function localRestore(old, p)
cd(old);
path(p);
end
