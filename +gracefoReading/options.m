function varargout = options(target, varargin)
%OPTIONS  The options of a gracefoReading function: complete, checked, stamped.
%
%   SYNTAX
%     targets = gracefoReading.options()
%     opts = gracefoReading.options(target)
%     opts = gracefoReading.options(target, partial)
%     opts = gracefoReading.options(target, partial, Name, Value, ...)
%     opts = gracefoReading.options(target, Name, Value, ...)
%     opts = gracefoReading.options(..., "-check", "resources")
%     opts = gracefoReading.options(..., "-save", file)
%     opts = gracefoReading.options(target, "-load", file)
%     T = gracefoReading.options(target, "-doc")
%
%   DESCRIPTION
%     The single point of access to the options of the functions that
%     take them through a schema (since 5.0.0: readL1b, readL1bMulti,
%     readItsgProduct, readItsgProductMulti, readL1bDay). It returns
%     the options of TARGET as one struct that is COMPLETE (every option
%     is a field), CHECKED (names, class, size, admitted values, absolute
%     paths, rules between options) and STAMPED (opts.meta).
%
%     Each of those functions starts with this call, so each accepts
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
%                The option set: "readL1b" (also readL1bMulti),
%                "readItsgProduct" (also readItsgProductMulti) or
%                "readL1bDay". Omitted or "": the targets are returned.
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
%     - Only the functions named above take their options this way; the
%       others keep their name-value arguments until a later release.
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
%     opts = gracefoReading.options("readL1b", 'TimeFormat', "gpsns")
%
%     % 2. the table of the options of the day file
%     gracefoReading.options("readL1bDay", "-doc")
%
%     % 3. prepared once, used for many files (needs data files)
%     %   opts = gracefoReading.options("readL1b", 'DropZeroTime', true);
%     %   [t, obs] = gracefoReading.readL1b(file1, opts);
%     %   [t, obs] = gracefoReading.readL1b(file2, opts, 'TimeFormat', "datetime");
%
%   See also gracefoReading.readL1b, gracefoReading.readL1bMulti,
%            gracefoReading.readItsgProduct, gracefoReading.readL1bDay
%
%   Toolbox:  gracefoReading v5.0.1
%   Created:  2026-12-17
%   Updated:  2026-12-17
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Fable 5.2, 2026-12-17)

if nargin < 1
    target = "";
end
out = optionsEngine(gracefoReading.internal.optionsSchemas(), "gracefoReading", ...
    target, varargin{:});
if nargout == 0 && istable(out)
    disp(out);
else
    varargout{1} = out;
end
end
