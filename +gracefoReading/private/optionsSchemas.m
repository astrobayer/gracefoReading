function registry = optionsSchemas()
%OPTIONSSCHEMAS  The options targets of the toolbox and the schema of each.
%
%   registry = optionsSchemas()
%
%   The ONE authority for the options of the functions of gracefoReading: name,
%   default, class, size, range and admitted values (options standard R3). Read
%   by gracefoReading.optionSet through the common options engine. A target has the
%   name of its function (a class method: Class_method). The rows were
%   generated from the arguments blocks of main by convertToEngine.py, so they
%   state what the blocks stated; a validator the engine does not state itself
%   is run as it is (iRunValidators).
%
%   SYNTAX
%     registry = optionsSchemas()
%
%   INPUTS
%     none
%
%   OUTPUTS
%     registry  (1,1) struct   one field per target, each a (1,1)
%                              function_handle returning the target's
%                              schema: .name, .version, .fields (n,6) cell
%                              {Name, Default, Class, Size, Description,
%                              Extras}, .rules (m,3) cell
%
%   ERRORS
%     none; the engine checks a schema when it reads it
%     (its badSchema kind)
%
%   ALGORITHM
%     A table of rows; nothing is computed here but derived defaults,
%     which the engine evaluates.
%
%   EXAMPLE
%     r = optionsSchemas(); S = r.("<target>")();   % from gracefoReading.optionSet
%
%   See also gracefoReading.optionSet.
%
%   Generated 2026-12-18 22:24 UTC by Claude Opus 5.5 (Anthropic); convertToEngine.py.
registry = struct();
    % the three option sets of the five readers, written by hand in 5.0.0: a set is shared
    % by the single-file and the multi-file reader (readL1b, readL1bMulti; readItsgProduct,
    % readItsgProductMulti), which hand the stamped struct on
    registry.readL1b = @localReadL1b;
    registry.readItsgProduct = @localReadItsgProduct;
    registry.readL1bDay = @localReadL1bDay;
    registry.checkQuaternionNorm = @iTarget_checkQuaternionNorm;
    registry.dataPool = @iTarget_dataPool;
    registry.downloadItsg = @iTarget_downloadItsg;
    registry.downloadL1a = @iTarget_downloadL1a;
    registry.downloadL1b = @iTarget_downloadL1b;
    registry.findGaps = @iTarget_findGaps;
    registry.findItsgFiles = @iTarget_findItsgFiles;
    registry.findL1bFiles = @iTarget_findL1bFiles;
    registry.poolFiles = @iTarget_poolFiles;
    registry.readEventList = @iTarget_readEventList;
    registry.readGroopsInstrument = @iTarget_readGroopsInstrument;
    registry.verifyDataPool = @iTarget_verifyDataPool;
    registry.writeGroopsInstrument = @iTarget_writeGroopsInstrument;
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_checkQuaternionNorm()
% The options of gracefoReading.checkQuaternionNorm,
% generated from its arguments block by convertToEngine.py.
S.name = "checkQuaternionNorm";
S.version = 1;
S.fields = {
    "Tolerance", 1e-6, "double", [1 1], ...
        "see the help of gracefoReading.checkQuaternionNorm", ...
        {"Min", 0, "MinExclusive", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_dataPool()
% The options of gracefoReading.dataPool,
% generated from its arguments block by convertToEngine.py.
S.name = "dataPool";
S.version = 1;
S.fields = {
    "DataPool", "", "string", [1 1], ...
        "see the help of gracefoReading.dataPool", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_downloadItsg()
% The options of gracefoReading.downloadItsg,
% generated from its arguments block by convertToEngine.py.
S.name = "downloadItsg";
S.version = 1;
S.fields = {
    "Satellites", ["GRACEFO-1", "GRACEFO-2"], "string", [NaN NaN], ...
        "see the help of gracefoReading.downloadItsg", ...
        {}
    "Products", "kinematicOrbit", "string", [NaN NaN], ...
        "see the help of gracefoReading.downloadItsg", ...
        {"Allowed", ["kinematicOrbit",  "covariance", "reducedDynamicOrbit", "attitude",  "nonConservativeForces"]}
    "Mode", "update", "string", [1 1], ...
        "see the help of gracefoReading.downloadItsg", ...
        {"Allowed", ["update", "all"]}
    "DateRange", datetime.empty, ["datetime" "string"], [NaN NaN], ...
        "see the help of gracefoReading.downloadItsg", ...
        {"AllowEmpty", true}
    "DataPool", "", "string", [1 1], ...
        "see the help of gracefoReading.downloadItsg", ...
        {}
    "DryRun", false, "logical", [1 1], ...
        "see the help of gracefoReading.downloadItsg", ...
        {}
    "Timeout", 600, "double", [1 1], ...
        "see the help of gracefoReading.downloadItsg", ...
        {"Min", 0, "MinExclusive", true}
    "Verbose", true, "logical", [1 1], ...
        "see the help of gracefoReading.downloadItsg", ...
        {}
    "FileID", -1, "double", [1 1], ...
        "File identifier from fopen the messages also go to (-1: none)", ...
        {"Integer", true}
    "ShowOnScreen", true, "logical", [1 1], ...
        "Print the messages on screen", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_downloadL1a()
% The options of gracefoReading.downloadL1a,
% generated from its arguments block by convertToEngine.py.
S.name = "downloadL1a";
S.version = 1;
S.fields = {
    "Mode", "update", "string", [1 1], ...
        "see the help of gracefoReading.downloadL1a", ...
        {"Allowed", ["update", "all"]}
    "DateRange", datetime.empty, ["datetime" "string"], [NaN NaN], ...
        "see the help of gracefoReading.downloadL1a", ...
        {"AllowEmpty", true}
    "Sets", strings(1, 0), "string", [NaN NaN], ...
        "see the help of gracefoReading.downloadL1a", ...
        {}
    "DataPool", "", "string", [1 1], ...
        "see the help of gracefoReading.downloadL1a", ...
        {}
    "DryRun", false, "logical", [1 1], ...
        "see the help of gracefoReading.downloadL1a", ...
        {}
    "Timeout", 600, "double", [1 1], ...
        "see the help of gracefoReading.downloadL1a", ...
        {"Min", 0, "MinExclusive", true}
    "Verbose", true, "logical", [1 1], ...
        "see the help of gracefoReading.downloadL1a", ...
        {}
    "FileID", -1, "double", [1 1], ...
        "File identifier from fopen the messages also go to (-1: none)", ...
        {"Integer", true}
    "ShowOnScreen", true, "logical", [1 1], ...
        "Print the messages on screen", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_downloadL1b()
% The options of gracefoReading.downloadL1b,
% generated from its arguments block by convertToEngine.py.
S.name = "downloadL1b";
S.version = 1;
S.fields = {
    "Mode", "update", "string", [1 1], ...
        "see the help of gracefoReading.downloadL1b", ...
        {"Allowed", ["update", "all"]}
    "DateRange", datetime.empty, ["datetime" "string"], [NaN NaN], ...
        "see the help of gracefoReading.downloadL1b", ...
        {"AllowEmpty", true}
    "Sets", strings(1, 0), "string", [NaN NaN], ...
        "see the help of gracefoReading.downloadL1b", ...
        {}
    "DataPool", "", "string", [1 1], ...
        "see the help of gracefoReading.downloadL1b", ...
        {}
    "DryRun", false, "logical", [1 1], ...
        "see the help of gracefoReading.downloadL1b", ...
        {}
    "Timeout", 600, "double", [1 1], ...
        "see the help of gracefoReading.downloadL1b", ...
        {"Min", 0, "MinExclusive", true}
    "Verbose", true, "logical", [1 1], ...
        "see the help of gracefoReading.downloadL1b", ...
        {}
    "FileID", -1, "double", [1 1], ...
        "File identifier from fopen the messages also go to (-1: none)", ...
        {"Integer", true}
    "ShowOnScreen", true, "logical", [1 1], ...
        "Print the messages on screen", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_findGaps()
% The options of gracefoReading.findGaps,
% generated from its arguments block by convertToEngine.py.
S.name = "findGaps";
S.version = 1;
S.fields = {
    "NominalInterval", NaN, "double", [1 1], ...
        "Nominal sampling interval in seconds; NaN = estimated from the data", ...
        {"AllowNaN", true, "Aliases", "NominalRate", "DeprecatedSince", "2.6.0"}
    "Tolerance", 1.5, "double", [1 1], ...
        "see the help of gracefoReading.findGaps", ...
        {"Min", 0, "MinExclusive", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_findItsgFiles()
% The options of gracefoReading.findItsgFiles,
% generated from its arguments block by convertToEngine.py.
S.name = "findItsgFiles";
S.version = 1;
S.fields = {
    "DateRange", datetime.empty, ["datetime" "string"], [NaN NaN], ...
        "see the help of gracefoReading.findItsgFiles", ...
        {}
    "Satellite", "", "string", [1 1], ...
        "see the help of gracefoReading.findItsgFiles", ...
        {}
    "Recursive", true, "logical", [1 1], ...
        "see the help of gracefoReading.findItsgFiles", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_findL1bFiles()
% The options of gracefoReading.findL1bFiles,
% generated from its arguments block by convertToEngine.py.
S.name = "findL1bFiles";
S.version = 1;
S.fields = {
    "DateRange", datetime.empty, ["datetime" "string"], [NaN NaN], ...
        "see the help of gracefoReading.findL1bFiles", ...
        {}
    "Satellite", "", "string", [1 1], ...
        "see the help of gracefoReading.findL1bFiles", ...
        {}
    "Release", "04", "string", [1 1], ...
        "see the help of gracefoReading.findL1bFiles", ...
        {}
    "Recursive", true, "logical", [1 1], ...
        "see the help of gracefoReading.findL1bFiles", ...
        {}
    "DataPool", "", "string", [1 1], ...
        "see the help of gracefoReading.findL1bFiles", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_poolFiles()
% The options of gracefoReading.poolFiles,
% generated from its arguments block by convertToEngine.py.
S.name = "poolFiles";
S.version = 1;
S.fields = {
    "DataPool", "", "string", [1 1], ...
        "see the help of gracefoReading.poolFiles", ...
        {}
    "Pattern", "*", "string", [1 1], ...
        "see the help of gracefoReading.poolFiles", ...
        {}
    "Products", "", "string", [NaN NaN], ...
        "Products to return and to keep in the cache; empty text for all", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_readEventList()
% The options of gracefoReading.readEventList,
% generated from its arguments block by convertToEngine.py.
S.name = "readEventList";
S.version = 1;
S.fields = {
    "ListType", "auto", "string", [1 1], ...
        "Which list the file is: ""soe"", ""sce"" or ""auto"" (detected)", ...
        {"Allowed", ["auto","soe","sce"], "Aliases", "Format", "DeprecatedSince", "2.6.0"}
    "Satellite", "", "string", [1 1], ...
        "see the help of gracefoReading.readEventList", ...
        {}
    "TimeFormat", "mjd", "string", [1 1], ...
        "Time column: ""mjd"" [MJD, seconds of day], ""datetime"" or ""gpsns"" (int64)", ...
        {"Allowed", ["mjd","datetime","gpsns"]}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_readGroopsInstrument()
% The options of gracefoReading.readGroopsInstrument,
% generated from its arguments block by convertToEngine.py.
S.name = "readGroopsInstrument";
S.version = 1;
S.fields = {
    "TimeFormat", "mjd", "string", [1 1], ...
        "see the help of gracefoReading.readGroopsInstrument", ...
        {"Allowed", ["mjd", "datetime", "gpsns"]}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_verifyDataPool()
% The options of gracefoReading.verifyDataPool,
% generated from its arguments block by convertToEngine.py.
S.name = "verifyDataPool";
S.version = 1;
S.fields = {
    "DataPool", "", "string", [1 1], ...
        "see the help of gracefoReading.verifyDataPool", ...
        {}
    "Manifests", string.empty, "string", [1 NaN], ...
        "Absolute manifest files to check against; empty = those found in the pool", ...
        {"Kind", "inputFile", "AllowEmpty", true}
    "Recursive", true, "logical", [1 1], ...
        "see the help of gracefoReading.verifyDataPool", ...
        {}
    "ReportUnlisted", true, "logical", [1 1], ...
        "see the help of gracefoReading.verifyDataPool", ...
        {}
    "Verbose", false, "logical", [1 1], ...
        "Print one line per manifest as it is processed", ...
        {"Aliases", "Progress", "DeprecatedSince", "2.6.0"}
    "OpenArchives", true, "logical", [1 1], ...
        "Check the files inside each archive against the manifest", ...
        {"Aliases", "Archives", "DeprecatedSince", "2.6.0"}
    "FileID", -1, "double", [1 1], ...
        "File identifier from fopen the messages also go to (-1: none)", ...
        {"Integer", true}
    "ShowOnScreen", true, "logical", [1 1], ...
        "Print the messages on screen", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_writeGroopsInstrument()
% The options of gracefoReading.writeGroopsInstrument,
% generated from its arguments block by convertToEngine.py.
S.name = "writeGroopsInstrument";
S.version = 1;
S.fields = {
    "TypeCode", 0, "double", [1 1], ...
        "see the help of gracefoReading.writeGroopsInstrument", ...
        {"Integer", true}
    "Version", 20200123, "double", [1 1], ...
        "see the help of gracefoReading.writeGroopsInstrument", ...
        {"Integer", true}
    "NumberFormat", "%.16e", "string", [1 1], ...
        "printf format of every data value", ...
        {"Aliases", "Format", "DeprecatedSince", "2.6.0"}
    };
S.rules = cell(0, 3);
end

% ---------------------------------------------------------------------------------------------
% The readers' option sets (5.0.0), moved here from private/optionsSchemas.m in 6.0.0.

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
