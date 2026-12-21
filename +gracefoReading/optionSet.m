function varargout = optionSet(target, varargin)
%OPTIONSET  The options of a gracefoReading function: complete, checked, stamped.
%
%   SYNTAX
%     targets = gracefoReading.optionSet()
%     opts = gracefoReading.optionSet(target)
%     opts = gracefoReading.optionSet(target, partial)
%     opts = gracefoReading.optionSet(target, partial, Name, Value, ...)
%     opts = gracefoReading.optionSet(target, Name, Value, ...)
%     opts = gracefoReading.optionSet(..., "-check", "resources")
%     opts = gracefoReading.optionSet(..., "-save", file)
%     opts = gracefoReading.optionSet(target, "-load", file)
%     T = gracefoReading.optionSet(target, "-doc")
%
%   DESCRIPTION
%     The single point of access to the options of every function of the
%     toolbox that takes name-value options (the options standard of the
%     astrobayer toolboxes, ci-admin docs/OPTIONS_STANDARD.md; since 6.0.0
%     all of them, since 5.0.0 the five readers). It returns
%     the options of TARGET as one struct that is COMPLETE (every option
%     is a field), CHECKED (names, class, size, admitted values, absolute
%     paths, rules between options) and STAMPED (opts.meta).
%
%     Each of those functions completes its options this way on entry
%     (gracefoReading.internal.optionsEntry), so each accepts
%     name-value pairs as before, a struct of options (partial or
%     complete), or a struct followed by name-value pairs that override
%     it. The order of precedence, highest first: name-value pairs, the
%     struct, the default.
%
%     Use it directly to prepare the options once and pass them to many
%     calls, to check them before a long run starts (every problem is
%     reported in ONE error), to list them ("-doc"), or to keep them
%     with a result ("-save", "-load").
%
%     A struct with a valid stamp is returned unchanged; a struct edited
%     after its completion is completed and checked again.
%
%   INPUT
%     target - string | char | struct, 1x1
%                The option set: the name of the function, with two
%                shared sets: "readL1b" (also readL1bMulti) and
%                "readItsgProduct" (also readItsgProductMulti).
%                Omitted or "": the targets are returned.
%                A schema struct is taken as it is (tests, pipelines).
%     partial - struct, 1x1
%                Options given so far; may be empty, partial or a
%                struct this function returned.
%     varargin - cell, 1xN
%                Name-value pairs: an option of the target and its
%                value, or one of the flags:
%                "-check", "static" | "resources"   "resources" also
%                    requires that an input folder exists and that an
%                    output folder or its parent exists;
%                "-promised", paths   paths taken as existing by the
%                    "resources" check (a stage of a pipeline will
%                    write them);
%                "-save", file   write the complete options as JSON;
%                "-load", file   read them from such a file;
%                "-doc"   (no value) the table of the options.
%
%   OUTPUT
%     opts - struct, 1x1
%                The complete options in the schema's order, and meta
%                with target, schemaVersion, engine, level ("static" |
%                "resources"), assumed (the options taken from their
%                defaults) and hash (SHA-256 of the options' canonical
%                text).
%     targets - string, 1xN
%                The targets, when no target is given.
%     T - table, [N x 6]
%                With "-doc": Name, Class, Size, Default, Kind,
%                Description; printed when no output is asked for.
%
%   ACCURACY AND LIMITATIONS
%     - Renamed in 6.0.0 from gracefoReading.options, which stays for one
%       MAJOR release as an alias that warns (gracefoReading:options:
%       deprecatedFront): Windows file names ignore case, so a function file
%       "options" cannot sit beside a class file "Options" in the other
%       toolboxes, and the front has one name in all of them.
%     - Data are no options: the HTTP 'Transport' of the downloads (a
%       struct of function handles) is passed as before and is not in opts.
%     - Option names are exact and case-sensitive; an unknown name is
%       refused with the nearest name as a hint.
%     - A stamped struct is not checked against the disk again: a folder
%       removed after a "resources" check is not noticed.
%     - "meta" is a reserved field name.
%     - The stamp needs the JVM (java.security.MessageDigest).
%     - Changed in 5.0.0: a wrong value of an option of these functions
%       raises gracefoReading:options:* instead of MATLAB's validator
%       identifiers (MATLAB:validators:mustBeMember, ...).
%
%   ERRORS
%     gracefoReading:options:unknownTarget    no such target
%     gracefoReading:options:badCall          a name without a value, an
%                                             unknown flag
%     gracefoReading:options:unknownName      no such option
%     gracefoReading:options:badType          wrong class
%     gracefoReading:options:badSize          wrong size
%     gracefoReading:options:badRange         outside its bounds, not an
%                                             integer, NaN
%     gracefoReading:options:notAllowed       not one of the admitted
%                                             values
%     gracefoReading:path:notAbsolute         a relative folder
%     gracefoReading:options:missingResource  "resources": a folder is
%                                             absent
%     gracefoReading:options:duplicateName    an option given together with
%                                             its deprecated alias
%     gracefoReading:options:wrongTarget      a struct or file of
%                                             another target
%     gracefoReading:options:cannotRead, :cannotWrite   "-load", "-save"
%     gracefoReading:readL1b:badTimeRange     'TimeRange' is not two
%                                             finite, unzoned epochs
%     gracefoReading:readL1b:conflictingQualityOptions
%                                             'ApplyQualityFlags' with
%                                             'QualityBitMask'
%
%   EXAMPLE
%     % 1. the options of readL1b, with one changed
%     opts = gracefoReading.optionSet("readL1b", 'TimeFormat', "gpsns")
%
%     % 2. the table of the options of the day file
%     gracefoReading.optionSet("readL1bDay", "-doc")
%
%     % 3. prepared once, used for many files (needs data files)
%     %   opts = gracefoReading.optionSet("readL1b", 'DropZeroTime', true);
%     %   [t, obs] = gracefoReading.readL1b(file1, opts);
%     %   [t, obs] = gracefoReading.readL1b(file2, opts, 'TimeFormat', "datetime");
%
%   See also gracefoReading.internal.optionsEntry, gracefoReading.readL1b, gracefoReading.readL1bMulti,
%            gracefoReading.readItsgProduct, gracefoReading.readL1bDay
%
%   Toolbox:  gracefoReading v6.1.0
%   Created:  2026-12-17
%   Updated:  2026-12-18
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Fable 5.2, 2026-12-17; renamed and extended by
%             Claude Opus 5.5, 2026-12-18)

if nargin < 1
    target = "";
end
out = optionsEngine(optionsSchemas(), "gracefoReading", target, varargin{:});
if nargout == 0 && istable(out)
    gracefoReading.internal.logbook(formattedDisplayText(out));   % R8
else
    varargout{1} = out;
end
end
