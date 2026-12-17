classdef testOptions < matlab.unittest.TestCase
%TESTOPTIONS  gracefoReading.options and the option schemas of the readers.
%
%   DESCRIPTION
%     Since 5.0.0 the readers (readL1b, readL1bMulti, readItsgProduct,
%     readItsgProductMulti, readL1bDay) take their options through
%     gracefoReading.options, which completes and checks them against
%     the schemas in +gracefoReading/+internal/optionsSchemas.m. The
%     common engine has its own suite (tOptionsEngine, identical in
%     every toolbox); this suite tests what is gracefoReading's: the
%     schemas, the readers' behaviour with them, and the agreement of
%     the help blocks with the schemas.
%
%     Run with:
%       results = runtests('testOptions'); table(results)
%
%   COVERAGE
%     - every target: completes from its defaults, is idempotent, has a
%       description for every option, survives a save and a load
%     - the defaults are those of 4.2.0, pinned here one by one
%       ('TimeFormat' "mjd" for the readers of one file, "gpsns" for
%       the day file)
%     - the help block of every function names every option of its
%       target with a "Default:" that states the schema's default
%     - readL1b, readL1bMulti, readItsgProduct and readItsgProductMulti
%       return the same values for name-value pairs, for a struct, and
%       for a struct with a name-value pair over it (oracle: the
%       name-value call, which the other suites test against Python)
%     - refusals: an unknown option with the nearest name as a hint; a
%       wrong 'TimeFormat' in all five functions; 'TimeRange' also in
%       readL1bMulti (not checked there before 5.0.0); both quality
%       options; a relative 'CacheDir', 'OutDir' and 'DataPool'; every
%       problem of a call in one error
%     - the "resources" check of the day file's folders
%
%   ACCURACY AND LIMITATIONS
%     - The values the readers return are not tested here beyond
%       equality between the call forms; testReadL1b, testItsgProducts
%       and testReadL1bDay do that.
%     - The agreement of help and schema is checked for the name and
%       for scalar text and logical defaults; a default that is an
%       empty array is checked for its "Default:" line only.
%
%   EXAMPLE
%     results = runtests('testOptions');
%     disp(table(results));
%
%   Toolbox:  gracefoReading v5.0.0
%   Created:  2026-12-17
%   Updated:  2026-12-17
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Fable 5.2, 2026-12-17)

    properties (Constant)
        % function -> target: the functions that take their options
        % through a schema
        Functions = struct('readL1b', "readL1b", 'readL1bMulti', "readL1b", ...
            'readItsgProduct', "readItsgProduct", ...
            'readItsgProductMulti', "readItsgProduct", 'readL1bDay', "readL1bDay")
    end

    properties
        root string
        act string     % a Level-1B excerpt
        orbit string   % an ITSG excerpt
        tmp string
    end

    methods (TestClassSetup)
        function addToPath(testCase)
            here = fileparts(mfilename('fullpath'));
            testCase.root = string(fileparts(here));
            if isempty(which('gracefoReading.options'))
                addpath(testCase.root);
                testCase.addTeardown(@() rmpath(testCase.root));
            end
            data = fullfile(here, 'data', 'realdata');
            testCase.act = string(fullfile(data, 'ACT1B_2020-01-01_C_04.txt'));
            testCase.orbit = string(fullfile(data, 'GRACEFO-1_kinematicOrbit_2020-01-01.txt'));
        end
    end

    methods (TestMethodSetup)
        function makeFolder(testCase)
            fixture = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            testCase.tmp = string(fixture.Folder);
        end
    end

    methods (Test)

        % ---------------------------------------------------- the schemas

        function testTargetsAreTheThreeOptionSets(testCase)
            testCase.verifyEqual(gracefoReading.options(), ...
                ["readL1b" "readItsgProduct" "readL1bDay"]);
            testCase.verifyEqual(unique(string(struct2cell(testCase.Functions)))', ...
                sort(gracefoReading.options()), ...
                'every target is used by a function this suite knows');
        end

        function testEveryTargetCompletesAndIsIdempotent(testCase)
            for target = gracefoReading.options()
                o = gracefoReading.options(target);
                testCase.verifyEqual(o.meta.target, target);
                testCase.verifyEqual(gracefoReading.options(target, o), o, target);
                T = gracefoReading.options(target, "-doc");
                testCase.verifyEqual(T.Name', string(setdiff(fieldnames(o), 'meta', 'stable'))', ...
                    target);
                testCase.verifyTrue(all(strlength(T.Description) > 0), target);
                file = fullfile(testCase.tmp, target + ".json");
                gracefoReading.options(target, "-save", file);
                p = gracefoReading.options(target, "-load", file);
                testCase.verifyEqual(rmfield(p, 'meta'), rmfield(o, 'meta'), target);
                testCase.verifyEqual(p.meta.hash, o.meta.hash, target);
            end
        end

        function testDefaultsAreThoseOf420(testCase)
            o = rmfield(gracefoReading.options("readL1b"), 'meta');
            testCase.verifyEqual(o, struct('TimeVariable', "", 'TimeRange', [], ...
                'TimeFormat', "mjd", 'ApplyQualityFlags', false, ...
                'QualityBitMask', zeros(1, 0), 'CacheDir', "", ...
                'ColumnNames', strings(1, 0), 'DropZeroTime', false));
            o = rmfield(gracefoReading.options("readItsgProduct"), 'meta');
            testCase.verifyEqual(o, struct('Product', "", 'Frame', "", 'TimeFormat', "mjd"));
            o = rmfield(gracefoReading.options("readL1bDay"), 'meta');
            testCase.verifyEqual(o, struct('DataPool', "", 'OutDir', "", 'Products', "all", ...
                'TimeFormat', "gpsns", 'Reuse', true));
        end

        function testHelpNamesEveryOptionWithItsDefault(testCase)
            % The help block is the documentation, the schema the default:
            % neither may say something the other does not.
            quote = char(39);
            for fn = string(fieldnames(testCase.Functions))'
                text = fileread(fullfile(testCase.root, '+gracefoReading', fn + ".m"));
                o = gracefoReading.options(testCase.Functions.(fn));
                for name = string(setdiff(fieldnames(o), 'meta'))'
                    nextEntry = ['\n%\s{4,6}', quote, '?[A-Za-z_][\w.', quote, ']*', ...
                        quote, '?\s+-\s'];
                    pattern = ['%\s+', quote, char(name), quote, '\s+-.*?(?=', nextEntry, ...
                        '|\n%\s{3}[A-Z])'];
                    entry = string(regexp(text, pattern, 'match', 'once'));
                    testCase.verifyGreaterThan(strlength(entry), 0, ...
                        fn + ".m does not document the option " + name);
                    stated = extractAfter(entry, "Default:");
                    testCase.verifyFalse(ismissing(stated), ...
                        fn + ".m: " + name + " states no default");
                    if ismissing(stated)
                        continue
                    end
                    value = o.(name);
                    if isstring(value) && isscalar(value)
                        testCase.verifySubstring(stated, """" + value + """", ...
                            fn + ".m: the default of " + name);
                    elseif islogical(value) && isscalar(value)
                        words = ["false" "true"];
                        testCase.verifySubstring(stated, words(value + 1), ...
                            fn + ".m: the default of " + name);
                    end
                end
            end
        end

        % ------------------------------------------- the readers' call forms

        function testReadL1bTakesPairsStructOrBoth(testCase)
            [t0, obs0, aux0] = gracefoReading.readL1b(testCase.act, 'TimeFormat', "gpsns", ...
                'DropZeroTime', true);
            opts = struct('TimeFormat', "gpsns", 'DropZeroTime', true);
            [t1, obs1, aux1] = gracefoReading.readL1b(testCase.act, opts);
            testCase.verifyTrue(isequaln({t0, obs0, aux0}, {t1, obs1, aux1}), 'a partial struct');
            full = gracefoReading.options("readL1b", opts);
            [t2, obs2, aux2] = gracefoReading.readL1b(testCase.act, full);
            testCase.verifyTrue(isequaln({t0, obs0, aux0}, {t2, obs2, aux2}), 'a complete struct');
            other = gracefoReading.options("readL1b", 'TimeFormat', "datetime");
            [t3, obs3] = gracefoReading.readL1b(testCase.act, other, 'TimeFormat', "gpsns", ...
                'DropZeroTime', true);
            testCase.verifyTrue(isequaln({t0, obs0}, {t3, obs3}), 'a pair over the struct');
            testCase.verifyClass(t0, 'int64');
        end

        function testMultiReadersForwardTheOptions(testCase)
            files = [testCase.act; testCase.act];
            [t0, obs0] = gracefoReading.readL1b(testCase.act, 'TimeFormat', "gpsns");
            w = warning('off', 'all');
            restore = onCleanup(@() warning(w));
            [t1, obs1] = gracefoReading.readL1bMulti(files, struct('TimeFormat', "gpsns"));
            testCase.verifyClass(t1, 'int64');
            testCase.verifyTrue(all(ismember(t0, t1)) && size(obs1, 2) == size(obs0, 2));
            [a0, b0] = gracefoReading.readItsgProduct(testCase.orbit, 'TimeFormat', "datetime");
            [a1, b1] = gracefoReading.readItsgProduct(testCase.orbit, ...
                struct('TimeFormat', "datetime"));
            testCase.verifyTrue(isequaln({a0, b0}, {a1, b1}));
            [a2, b2] = gracefoReading.readItsgProductMulti(testCase.orbit, ...
                gracefoReading.options("readItsgProduct", 'TimeFormat', "datetime"));
            testCase.verifyTrue(isequaln({a0, b0}, {a2, b2}));
        end

        % ------------------------------------------------------- refusals

        function testUnknownOptionIsRefusedWithAHint(testCase)
            try
                gracefoReading.readL1b(testCase.act, 'TimeFromat', "gpsns");
                testCase.verifyFail('an unknown option must be refused');
            catch err
                testCase.verifyEqual(err.identifier, 'gracefoReading:options:unknownName');
                testCase.verifySubstring(err.message, 'did you mean "TimeFormat"?');
            end
        end

        function testWrongTimeFormatIsRefusedByAllFive(testCase)
            bad = {'TimeFormat', "mjd2000"};
            id = 'gracefoReading:options:notAllowed';
            testCase.verifyError(@() gracefoReading.readL1b(testCase.act, bad{:}), id);
            testCase.verifyError(@() gracefoReading.readL1bMulti(testCase.act, bad{:}), id);
            testCase.verifyError(@() gracefoReading.readItsgProduct(testCase.orbit, bad{:}), id);
            testCase.verifyError(@() gracefoReading.readItsgProductMulti(testCase.orbit, ...
                bad{:}), id);
            testCase.verifyError(@() gracefoReading.readL1bDay("2020-01-01", "C", ...
                'DataPool', testCase.tmp, bad{:}), id);
        end

        function testTimeRangeIsCheckedByBothL1bReaders(testCase)
            % readL1bMulti declared 'TimeRange' without its validator up to
            % 4.2.0; both readers now share one declaration.
            id = 'gracefoReading:readL1b:badTimeRange';
            for tr = {[51544 NaN], 51544.5, [NaT NaT], [1 2 3]}
                testCase.verifyError(@() gracefoReading.readL1b(testCase.act, ...
                    'TimeRange', tr{1}), id);
                testCase.verifyError(@() gracefoReading.readL1bMulti(testCase.act, ...
                    'TimeRange', tr{1}), id);
            end
            zoned = datetime(2020, 1, 1, [0 1], 0, 0, 'TimeZone', 'UTC');
            testCase.verifyError(@() gracefoReading.readL1bMulti(testCase.act, ...
                'TimeRange', zoned), id);
        end

        function testBothQualityOptionsAreRefused(testCase)
            testCase.verifyError(@() gracefoReading.readL1b(testCase.act, ...
                'ApplyQualityFlags', true, 'QualityBitMask', [0 1]), ...
                'gracefoReading:readL1b:conflictingQualityOptions');
            testCase.verifyError(@() gracefoReading.readL1bMulti(testCase.act, ...
                'ApplyQualityFlags', true, 'QualityBitMask', [0 1]), ...
                'gracefoReading:readL1b:conflictingQualityOptions');
        end

        function testRelativeFoldersAreRefused(testCase)
            id = 'gracefoReading:path:notAbsolute';
            testCase.verifyError(@() gracefoReading.readL1b(testCase.act, ...
                'CacheDir', "cache"), id);
            testCase.verifyError(@() gracefoReading.options("readL1bDay", ...
                'OutDir', "days"), id);
            testCase.verifyError(@() gracefoReading.options("readL1bDay", ...
                'DataPool', "pool"), id);
        end

        function testEveryProblemOfACallInOneError(testCase)
            try
                gracefoReading.options("readL1b", 'TimeFormat', "mjd2000", ...
                    'CacheDir', "cache", 'DropZeroTime', "yes", 'Nonsense', 1);
                testCase.verifyFail('four problems must be refused');
            catch err
                testCase.verifyNumElements(err.cause, 4);
                testCase.verifySubstring(err.message, '4 problems');
            end
        end

        function testResourceCheckOfTheDayFile(testCase)
            missing = fullfile(testCase.tmp, "noPool");
            o = gracefoReading.options("readL1bDay", 'DataPool', missing);
            testCase.verifyEqual(o.meta.level, "static", ...
                'the static check does not look at the disk');
            testCase.verifyError(@() gracefoReading.options("readL1bDay", ...
                'DataPool', missing, "-check", "resources"), ...
                'gracefoReading:options:missingResource');
            o = gracefoReading.options("readL1bDay", 'DataPool', testCase.tmp, ...
                'OutDir', fullfile(testCase.tmp, "days"), "-check", "resources");
            testCase.verifyEqual(o.meta.level, "resources");
            o = gracefoReading.options("readL1bDay", 'DataPool', missing, ...
                "-check", "resources", "-promised", missing);
            testCase.verifyEqual(o.meta.level, "resources", ...
                'a folder an earlier stage will make counts as there');
        end

    end
end
