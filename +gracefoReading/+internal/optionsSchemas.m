function registry = optionsSchemas()
%OPTIONSSCHEMAS  The option schemas of gracefoReading, one per target.
%
%   SYNTAX
%     registry = gracefoReading.internal.optionsSchemas()
%
%   DESCRIPTION
%     The one place where an option of a gracefoReading function has its
%     name, default, class, size, admitted values and description
%     (5.0.0). gracefoReading.options reads this registry and hands it to
%     the common engine (+gracefoReading/private/optionsEngine.m), which
%     completes and checks an options struct against a schema.
%
%     A target is a set of options, not necessarily one function: the
%     functions that take the same options share a target, so the options
%     are declared once and a completed struct passes from one to the
%     other unchanged.
%
%       target             functions
%       "readL1b"          gracefoReading.readL1b, readL1bMulti
%       "readItsgProduct"  gracefoReading.readItsgProduct,
%                          readItsgProductMulti
%       "readL1bDay"       gracefoReading.readL1bDay
%
%     'TimeFormat' is one row (localTimeFormat) used by all three targets;
%     its default is "mjd" for the readers of one file and "gpsns" for
%     the day file (decision of 2026-12-15, HANDOVER section F).
%
%   INPUT
%     (none)
%
%   OUTPUT
%     registry - struct, 1x1
%                One field per target, each a function handle that
%                returns the target's schema: a struct with name,
%                version, fields (an [n x 6] cell: Name, Default,
%                Class, Size, Description, Extras) and rules. The
%                schema's elements are described in the help of the
%                engine.
%
%   ACCURACY AND LIMITATIONS
%     - The functions not listed above keep their arguments blocks; they
%       follow in a later release.
%     - Sizes are checked as given: a text or a number list may have any
%       shape where the function reshapes it itself ('ColumnNames',
%       'QualityBitMask', 'Products').
%     - The identifiers gracefoReading:readL1b:badTimeRange and
%       gracefoReading:readL1b:conflictingQualityOptions are kept from
%       before 5.0.0; they are named here and raised by the engine.
%
%   EXAMPLE
%     registry = gracefoReading.internal.optionsSchemas();
%     schema = registry.readL1b();
%     string(schema.fields(:, 1))'
%
%   See also gracefoReading.options, gracefoReading.readL1b,
%            gracefoReading.readItsgProduct, gracefoReading.readL1bDay
%
%   Toolbox:  gracefoReading v5.0.0
%   Created:  2026-12-17
%   Updated:  2026-12-17
%   Author:   Matthias Weigelt with support of Anthropic Claude
%             (Claude Fable 5.2, 2026-12-17)

registry = struct( ...
    'readL1b', @localReadL1b, ...
    'readItsgProduct', @localReadItsgProduct, ...
    'readL1bDay', @localReadL1bDay);
end

% ========================================================================
function S = localReadL1b()
% The options of readL1b and readL1bMulti.
S.name = "readL1b";
S.version = 1;
S.fields = [
    {"TimeVariable", "", "string", [1 1], ...
        "Time variable for the epochs; """" = the product's own", {}
     "TimeRange", [], ["double" "datetime"], [NaN NaN], ...
        "Two epochs (decimal MJD or datetime) to keep; [] = all", ...
        {"AllowEmpty", true, "AllowNaN", true, "Validate", @localTimeRange, ...
         "ValidateId", "readL1b:badTimeRange"}}
    localTimeFormat("mjd")
    {"ApplyQualityFlags", false, "logical", [1 1], ...
        "Remove every record with any qualflg bit set", {}
     "QualityBitMask", zeros(1, 0), "double", [NaN NaN], ...
        "Remove records with any of these qualflg bits (0-based) set", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0}
     "CacheDir", "", "string", [1 1], ...
        "Absolute folder of the parse caches; """" = no cache", ...
        {"Kind", "outputDir", "AllowEmpty", true}
     "ColumnNames", strings(1, 0), "string", [NaN NaN], ...
        "Classic ASCII files: column names in file order", {"AllowEmpty", true}
     "DropZeroTime", false, "logical", [1 1], ...
        "Remove records whose time tag is exactly zero", {}}
    ];
S.rules = {
    "readL1b:conflictingQualityOptions", ...
        "Specify either 'ApplyQualityFlags' (all bits) or 'QualityBitMask' " + ...
        "(selected bits), not both.", ...
        @localNoQualityConflict
    };
end

% ========================================================================
function ok = localNoQualityConflict(o)
% True unless both ways of filtering by quality flags are asked for.
ok = ~(o.ApplyQualityFlags && ~isempty(o.QualityBitMask));
end

% ========================================================================
function S = localReadItsgProduct()
% The options of readItsgProduct and readItsgProductMulti.
S.name = "readItsgProduct";
S.version = 1;
S.fields = [
    {"Product", "", "string", [1 1], ...
        "ITSG product name; """" = from the file name", {}
     "Frame", "", "string", [1 1], ...
        "Frame of the orbit; """" = from the file name", {}}
    localTimeFormat("mjd")
    ];
end

% ========================================================================
function S = localReadL1bDay()
% The options of readL1bDay.
S.name = "readL1bDay";
S.version = 1;
S.fields = [
    {"DataPool", "", "string", [1 1], ...
        "Absolute folder that holds the day's archives (required)", ...
        {"Kind", "inputDir", "AllowEmpty", true}
     "OutDir", "", "string", [1 1], ...
        "Absolute folder of the day files; """" = nothing is written", ...
        {"Kind", "outputDir", "AllowEmpty", true}
     "Products", "all", "string", [NaN NaN], ...
        "Products to read, or ""all""", {}}
    localTimeFormat("gpsns")
    {"Reuse", true, "logical", [1 1], ...
        "Load a current day file instead of reading again", {}}
    ];
end

% ========================================================================
function row = localTimeFormat(default)
% The 'TimeFormat' row every reader shares; only its default differs.
row = {"TimeFormat", default, "string", [1 1], ...
    "Epochs as ""mjd"", ""datetime"" or ""gpsns""", ...
    {"Allowed", ["mjd" "datetime" "gpsns"]}};
end

% ========================================================================
function why = localTimeRange(tr)
% "" for two finite epochs as decimal MJD or as unzoned datetimes; else
% what is wrong, in the words readL1b used before 5.0.0.
why = "";
if numel(tr) ~= 2 || (isdatetime(tr) && any(isnat(tr(:)))) || ...
        (~isdatetime(tr) && ~all(isfinite(double(tr(:)))))
    why = "must be two finite epochs: two decimal-MJD numbers or two datetimes.";
elseif isdatetime(tr) && ~isempty(tr.TimeZone)
    why = "datetimes must have no TimeZone (given: """ + string(tr.TimeZone) + ...
        """); they are read on the GPS time scale.";
end
end
