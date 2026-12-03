classdef testZzReadabilityProbe < matlab.unittest.TestCase
%TESTZZREADABILITYPROBE  Temporary probe for the readability review.
%
%   DESCRIPTION
%     Not a test: prints facts for the readability review into the CI
%     log (checkcode with complexity, required products, names that
%     shadow MATLAB functions, the help EXAMPLE blocks run unchanged,
%     the README quick start). Removed before any merge.
%
%   COVERAGE
%     none (probe)
%
%   Toolbox:  gracefoReading v2.5.2
%   Created:  2026-12-03
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

    properties
        root
        files
    end

    methods (TestClassSetup)
        function setup(tc)
            tc.root = string(fileparts(fileparts(mfilename('fullpath'))));
            d = [dir(fullfile(tc.root, '+gracefoReading', '*.m')); ...
                 dir(fullfile(tc.root, '+gracefoReading', '+internal', '*.m')); ...
                 dir(fullfile(tc.root, 'setupGraceFOReading.m'))];
            tc.files = string(fullfile({d.folder}, {d.name}))';
        end
    end

    methods (Test)
        function probeCheckcode(tc)
            return  % done in run 47188928364
            for f = tc.files'
                rel = erase(f, tc.root + filesep);
                info = checkcode(char(f), '-cyc', '-id', '-struct');
                for k = 1:numel(info)
                    m = info(k).message;
                    if startsWith(m, "The McCabe")
                        tok = regexp(m, 'is (\d+)', 'tokens', 'once');
                        c = str2double(tok{1});
                        if c > 10
                            fprintf('CYC %s:%d %s\n', rel, info(k).line, m);
                        end
                    else
                        fprintf('CHECKCODE %s:%d [%s] %s\n', rel, info(k).line, ...
                            info(k).id, m);
                    end
                end
            end
            tc.verifyTrue(true);
        end

        function probeProducts(tc)
            return  % done in run 47188928364
            [~, p] = matlab.codetools.requiredFilesAndProducts(cellstr(tc.files));
            for k = 1:numel(p)
                fprintf('PRODUCT %s %s certain=%d\n', p(k).Name, p(k).Version, p(k).Certain);
            end
            for f = tc.files'
                [~, pk] = matlab.codetools.requiredFilesAndProducts(char(f));
                names = string({pk.Name});
                names(names == "MATLAB") = [];
                if ~isempty(names)
                    fprintf('PRODUCT-BY-FILE %s: %s\n', erase(f, tc.root + filesep), ...
                        strjoin(names, ', '));
                end
            end
            tc.verifyTrue(true);
        end

        function probeShadowing(tc)
            % Assigned variable names and local function names that are
            % also MATLAB functions on a path without this repository.
            seen = strings(0, 1);
            for f = tc.files'
                txt = string(fileread(f));
                lines = splitlines(txt);
                code = lines(~startsWith(strtrim(lines), "%"));
                v = regexp(code, '^\s*\[?\s*([A-Za-z]\w*)\s*(?:,|\]|=(?!=))', 'tokens');
                lf = regexp(code, '^\s*function\s+(?:[^=]*=\s*)?([A-Za-z]\w*)', 'tokens');
                names = strings(0, 1);
                for c = [v; lf]'
                    for t = c{1}
                        names(end + 1) = string(t{1}(1)); %#ok<AGROW>
                    end
                end
                names = unique(names);
                for k = 1:numel(names)
                    n = names(k);
                    if ismissing(n) || strlength(n) == 0
                        continue
                    end
                    w = string(which(char(n)));
                    if strlength(w) > 0 && ~contains(w, tc.root) && ...
                            (contains(w, matlabroot) || startsWith(w, "built-in"))
                        seen(end + 1) = erase(f, tc.root + filesep) + ": " + n + ...
                            " -> " + string(w); %#ok<AGROW>
                    end
                end
            end
            fprintf('SHADOW %s\n', seen);
            fprintf('SHADOW-COUNT %d\n', numel(seen));
            tc.verifyTrue(true);
        end

        function probeHelpExamples(tc)
            return  % done in run 47188928364
            skip = ["downloadL1a", "downloadL1b", "setupGraceFOReading", ...
                    "poolFiles", "verifyDataPool"];
            work = string(tempname);
            mkdir(work);
            copyfile(fullfile(tc.root, 'tests', 'realdata', '*'), work);
            old = cd(work);
            restore = onCleanup(@() cd(old));
            for f = tc.files'
                if contains(f, "+internal")
                    continue
                end
                [~, name] = fileparts(f);
                if any(name == skip) || name == "Contents"
                    fprintf('EXAMPLE %s SKIPPED (network, pool or path side effects)\n', name);
                    continue
                end
                ex = localExample(f);
                if strlength(ex) == 0
                    fprintf('EXAMPLE %s NONE\n', name);
                    continue
                end
                try
                    evalc(char(ex)); %#ok<EVLC>
                    fprintf('EXAMPLE %s RAN\n', name);
                catch err
                    fprintf('EXAMPLE %s FAILED [%s] %s\n', name, err.identifier, ...
                        regexprep(err.message, '\s+', ' '));
                end
            end
            tc.verifyTrue(true);
        end

        function probeReadmeQuickStart(tc)
            return  % done in run 47188928364
            % README lines 10-11, literally, in an empty folder.
            work = string(tempname);
            mkdir(work);
            old = cd(work);
            p = path;
            restore = onCleanup(@() localRestore(old, p));
            try
                evalc('setupGraceFOReading(''Save'', false)');
                fprintf('README setup RAN\n');
            catch err
                fprintf('README setup FAILED [%s] %s\n', err.identifier, err.message);
            end
            try
                [time, obs, aux] = gracefoReading.readL1b('ACT1B_2020-01-01_C_04.txt'); %#ok<ASGLU>
                fprintf('README readL1b RAN\n');
            catch err
                fprintf('README readL1b FAILED [%s] %s\n', err.identifier, ...
                    regexprep(err.message, '\s+', ' '));
            end
            tc.verifyTrue(true);
        end
    end
end

function ex = localExample(f)
lines = splitlines(string(fileread(f)));
i0 = find(~cellfun(@isempty, regexp(lines, '^%\s{1,4}EXAMPLES?\s*$')), 1);
ex = "";
if isempty(i0)
    return
end
body = strings(0, 1);
for k = i0 + 1:numel(lines)
    l = lines(k);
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
