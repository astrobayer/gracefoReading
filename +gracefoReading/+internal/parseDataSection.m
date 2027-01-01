function [timeMjd, timeNs, obs, aux] = parseDataSection(dataLines, dataLineNos, ...
    varNames, varAttrs, fileName, timeVarOpt, numRecordsHeader, headerLines)
%PARSEDATASECTION  Parse the record section shared by all L1B ASCII formats.
%
%   SYNTAX
%     [timeMjd, timeNs, obs, aux] = gracefoReading.internal.parseDataSection( ...
%         dataLines, dataLineNos, varNames, varAttrs, fileName, ...
%         timeVarOpt, numRecordsHeader, headerLines)
%
%   DESCRIPTION
%     Core engine behind gracefoReading.readL1b: tokenization,
%     prod_flag-aware row-integrity checking, column type
%     classification, time conversion and aux assembly. Used by both
%     the GRACE-FO YAML header path and the classic GRACE header path,
%     so classic support reuses every validated code path. Internal
%     function - the public interface is gracefoReading.readL1b.
%
%   INPUT
%     dataLines - string, [R x 1]
%                Non-empty data lines of the file.
%                Required, positional.
%     dataLineNos - double, [R x 1]
%                Original file line numbers, used so that error
%                messages point at the real line.
%                Required, positional.
%     varNames - cellstr, [1 x V]
%                Declared variables in file column order.
%                Required, positional.
%     varAttrs - struct, 1x1
%                Per-variable attributes; the units attribute drives
%                char-column detection and fractional time scaling.
%                Required, positional.
%     fileName - string, 1x1
%                Source path, used in messages and stored in aux.
%                Required, positional.
%     timeVarOpt - string, 1x1
%                Time-tag override, "" for automatic detection.
%                Required, positional.
%     numRecordsHeader - double, 1x1
%                Record count declared in the header, NaN if none;
%                a mismatch produces a warning, not an error.
%                Required, positional.
%     headerLines - cellstr, [H x 1]
%                Raw header, stored verbatim in aux.header.
%                Required, positional.
%
%   OUTPUT
%     timeMjd - double, [N x 2]
%                Integer MJD and seconds of day.
%     timeNs  - int64, [N x 1]
%                GPS nanoseconds past 2000-01-01 12:00:00, formed by
%                exact integer arithmetic without a double round-trip.
%     obs     - double, [N x M]
%                Observation columns.
%     aux     - struct, 1x1
%                Core metadata fields; see gracefoReading.readL1b.
%
%   ACCURACY AND LIMITATIONS
%     - timeNs is exact for any fraction that is itself exact to 1 ns,
%       the microsecond and the nanosecond tags of the L1B products
%       alike; a sub-nanosecond part is rounded to the nanosecond. The
%       arithmetic is gracefoReading.internal.gpsSecondsToMjd's, which
%       states the exact bounds.
%     - timeMjd is a double pair and therefore not bit-identical to
%       timeNs; use timeNs where exactness matters.
%     - Numeric conversion is str2double's, i.e. nearest double, bit for
%       bit (gracefoReading.internal.tokensToDouble).
%     - A column is classified as observation only if it is numeric and
%       neither a time tag, char column, bit-string flag nor an "_id"
%       identifier; products that break these naming conventions would
%       be classified wrongly.
%     - Row integrity is checked per record, which is O(R) in MATLAB
%       loops for prod_flag products; for the fixed-width majority a
%       vectorized path is used.
%
%   ERRORS
%     Raised with gracefoReading:readL1b:* identifiers so that the
%     public function's documented error contract holds regardless of
%     which internal path produced them: badBitString, columnMismatch,
%     noData, noTime, timeVariableNotFound, unknownFracUnit,
%     badTimeToken.
%
%   WARNINGS
%     gracefoReading:readL1b:variableNameAdjusted declared variable name
%                                                 not usable as a struct
%                                                 field; aux field renamed
%     gracefoReading:readL1b:recordCountMismatch  header num_records and
%                                                 records read differ
%
%   EXAMPLE
%     % internal use only; called by parseYamlProduct (prepared as there):
%     f = "ACT1B_2020-01-01_C_04.txt";
%     lines = splitlines(string(fileread(f)));
%     hdrEnd = find(contains(lines, "End of YAML header"), 1);
%     hdr = cellstr(lines(1:hdrEnd));
%     [varNames, varAttrs] = gracefoReading.internal.parseHeaderVariables(hdr);
%     dataLines = lines(hdrEnd+1:end);
%     nonEmpty = strlength(strtrim(dataLines)) > 0;
%     [timeMjd, timeNs, obs, aux] = gracefoReading.internal.parseDataSection( ...
%         dataLines(nonEmpty), hdrEnd + find(nonEmpty), varNames, varAttrs, ...
%         f, "", 120, hdr);
%     size(obs)                                  % 120 x 9
%
%   See also gracefoReading.readL1b, gracefoReading.internal.parseYamlProduct,
%            gracefoReading.internal.parseClassicProduct
%
%   Toolbox:  gracefoReading v6.2.1
%   Created:  2026-08-01
%   Updated:  2026-12-04
%   Author:   Matthias Weigelt with support of Anthropic Claude

nVar = numel(varNames);
nRec = numel(dataLines);
if nRec == 0
    error('gracefoReading:readL1b:noData', 'No data records found in %s', fileName);
end

% ---- classify columns --------------------------------------------------
cls = localClassifyColumns(varNames, varAttrs, fileName);

% ---- prod_flag layout --------------------------------------------------
% Looked up once: it decides the row-integrity rule, the token layout and
% whether the rest-of-line rule may apply at all.
pfIdx = find(strcmpi(varNames, 'prod_flag'), 1);
hasProdFlag = ~isempty(pfIdx);
if hasProdFlag
    nFixed = pfIdx;
else
    nFixed = nVar;
end

% ---- rest-of-line column ----------------------------------------------
restIdx = localFindRestOfLineColumn(varAttrs, cls.fieldNames, nVar, hasProdFlag);
hasRestOfLine = restIdx > 0;
if hasRestOfLine
    % Free text by construction: never numeric, and never a bit string
    % even if the name happened to contain "flag".
    cls.isCharCol(restIdx) = true;
    cls.isBitStr(restIdx) = false;
end

% ---- identify time columns --------------------------------------------
[timeColIdx, timeVarUsed, fracScale] = gracefoReading.internal.resolveTime( ...
    varNames, varAttrs, timeVarOpt, cls.fieldNames);

% ---- tokenize ----------------------------------------------------------
tokens = regexp(cellstr(dataLines), '\S+', 'match');
tokenCounts = cellfun(@numel, tokens);

% ---- row-integrity check ----------------------------------------------
localCheckRowIntegrity(tokens, tokenCounts, dataLineNos, nVar, nFixed, ...
    pfIdx, hasProdFlag, hasRestOfLine);
localWarnRecordCount(numRecordsHeader, nRec, fileName);

% ---- assemble per-variable token columns ------------------------------
colTok = localSplitTokensToColumns(tokens, dataLines, nVar, nRec, nFixed, ...
    pfIdx, hasProdFlag, hasRestOfLine);

% ---- convert columns ---------------------------------------------------
[data, isNumericCol] = localConvertColumns(colTok, cls, varNames, fileName, ...
    nRec, nVar);

% ---- time tags ---------------------------------------------------------
[timeMjd, timeNs, mjdEpoch] = localBuildTimeTags(data, isNumericCol, colTok, ...
    timeColIdx, fracScale, dataLineNos, fileName, varNames);

% ---- classify obs vs aux and assemble aux ------------------------------
[obs, aux] = localAssembleAux(data, isNumericCol, colTok, cls, varNames, ...
    varAttrs, timeColIdx, timeVarUsed, mjdEpoch, fileName, ...
    numRecordsHeader, nRec, headerLines);
end

% ========================================================================
function cls = localClassifyColumns(varNames, varAttrs, fileName)
% Column classes by name and declared attributes, and the field name of
% each variable; warns (variableNameAdjusted) where a declared name had
% to be mapped. Fields of cls: fieldNames, isBitStr, isCharCol,
% isBitStringNumeric, isIdCol, each [1 x V].
nVar = numel(varNames);
isBitStr = ~cellfun('isempty', regexpi(varNames, 'flag|qualflg', 'once'));
% One rule, one call: the field names used here are the same ones
% parseHeaderVariables keyed varAttrs with, so a name that had to be
% adjusted (AHK1B's "TSU Z-") still finds its attributes.
[fieldNames, nameAdjusted] = gracefoReading.internal.variableFieldNames(varNames);
isCharCol = false(1, nVar);
isBitStringNumeric = false(1, nVar);
for k = 1:nVar
    a = varAttrs.(fieldNames{k});
    isCharCol(k) = isfield(a, 'units') && strcmpi(a.units, 'char');
    % A column the ASCII variant writes as BIT CHARACTERS but which is
    % a number: classic AHK1B's `status`. Read as decimal it would be
    % 10111111 instead of 191, silently. It is decoded back to its
    % value rather than exposed as a bit string, because it is
    % CONDITIONAL - absent in most records - and a bit string cannot
    % represent "absent" the way NaN can.
    isBitStringNumeric(k) = isfield(a, 'bitStringNumeric') && a.bitStringNumeric;
end
if any(nameAdjusted)
    idx = find(nameAdjusted);
    pairs = arrayfun(@(k) sprintf('"%s" -> aux.%s', varNames{k}, fieldNames{k}), ...
        idx, 'UniformOutput', false);
    warning('gracefoReading:readL1b:variableNameAdjusted', ...
        ['%d of %d declared variable name(s) in %s are not usable as struct ', ...
         'fields verbatim and were mapped: %s. aux.variableNames and ', ...
         'aux.obsNames keep the declared names.'], ...
        numel(idx), nVar, fileName, strjoin(pairs, ', '));
end
isIdCol = ~cellfun('isempty', regexpi(varNames, '_id$', 'once'));

cls = struct('fieldNames', {fieldNames}, 'isBitStr', isBitStr, ...
    'isCharCol', isCharCol, 'isBitStringNumeric', isBitStringNumeric, ...
    'isIdCol', isIdCol);
end

% ========================================================================
function restIdx = localFindRestOfLineColumn(varAttrs, fieldNames, nVar, hasProdFlag)
% Index of the column that takes the rest of each line, 0 if none.
%
% LHK1B and the other long-format housekeeping products end in a free-text
% column that the header itself describes as taking what is left of the
% line. Real LHK1B of 2020-01-01 declares:
%
%     - sensorname:
%         comment: Entire remaining portion of each record
%         long_name: Sensor name.  Max number of characters = 1,000
%
% and 2 886 of its 1 169 274 records use that licence: "fpga_state:
% science_state" and "mode: science" carry a SPACE, so the record has one
% whitespace-separated token more than the header declares columns. Until
% 2026-09-22 that raised columnMismatch on line 537 and the product could
% not be read at all (issue #19).
%
% The rule is read off the file, not assumed from the position: only a
% last column whose own comment or long_name says it takes the remaining
% portion absorbs the surplus. It cannot be inferred from "units: char"
% either - sensorname does not declare units at all.
%
% A file driven by prod_flag already has a rule for its variable columns;
% the rest-of-line rule is for the products that have no prod_flag at all.
% No known product declares both, and one that did would need reading
% before it could be handled.
restIdx = 0;
if ~hasProdFlag && nVar >= 2
    aLast = varAttrs.(fieldNames{nVar});
    claim = '';
    if isfield(aLast, 'comment'),   claim = [claim, ' ', aLast.comment];   end
    if isfield(aLast, 'long_name'), claim = [claim, ' ', aLast.long_name]; end
    if ~isempty(regexpi(claim, 'remaining\s+portion', 'once'))
        restIdx = nVar;
    end
end
end

% ========================================================================
function localCheckRowIntegrity(tokens, tokenCounts, dataLineNos, nVar, ...
    nFixed, pfIdx, hasProdFlag, hasRestOfLine)
% Every record must carry exactly the tokens its layout declares
% (columnMismatch with the file line number otherwise).
if hasProdFlag
    for r = 1:numel(tokens)
        if tokenCounts(r) < nFixed
            error('gracefoReading:readL1b:columnMismatch', ...
                'Data line %d has %d token(s); at least %d fixed columns expected.', ...
                dataLineNos(r), tokenCounts(r), nFixed);
        end
        pf = tokens{r}{pfIdx};
        expected = nFixed + sum(pf == '1');
        if tokenCounts(r) ~= expected
            error('gracefoReading:readL1b:columnMismatch', ...
                ['Data line %d has %d token(s), expected %d ', ...
                 '(%d fixed + %d set prod_flag bits). File may be corrupted.'], ...
                dataLineNos(r), tokenCounts(r), expected, nFixed, sum(pf == '1'));
        end
    end
elseif hasRestOfLine
    % Surplus tokens are the last column's text, so only a SHORTFALL is a
    % defect here. The check stays strict in that direction.
    badIdx = find(tokenCounts < nVar, 1);
    if ~isempty(badIdx)
        error('gracefoReading:readL1b:columnMismatch', ...
            ['Data line %d has %d whitespace-separated token(s); at least %d ', ...
             'expected (%d declared variables, the last of which the header ', ...
             'declares as the remaining portion of the record). File may be ', ...
             'truncated or corrupted.'], ...
            dataLineNos(badIdx), tokenCounts(badIdx), nVar, nVar);
    end
else
    badIdx = find(tokenCounts ~= nVar, 1);
    if ~isempty(badIdx)
        error('gracefoReading:readL1b:columnMismatch', ...
            ['Data line %d has %d whitespace-separated token(s), expected %d ', ...
             '(from %d declared variables). File may be truncated or corrupted.'], ...
            dataLineNos(badIdx), tokenCounts(badIdx), nVar, nVar);
    end
end
end

% ========================================================================
function localWarnRecordCount(numRecordsHeader, nRec, fileName)
% A header count that disagrees with the records read is reported, not
% refused.
if ~isnan(numRecordsHeader) && numRecordsHeader ~= nRec
    warning('gracefoReading:readL1b:recordCountMismatch', ...
        'Header declares num_records=%d but %d data record(s) were read from %s.', ...
        numRecordsHeader, nRec, fileName);
end
end

% ========================================================================
function colTok = localSplitTokensToColumns(tokens, dataLines, nVar, nRec, ...
    nFixed, pfIdx, hasProdFlag, hasRestOfLine)
% One [nRec x 1] cellstr of tokens per declared variable; '' where a
% prod_flag column is absent from a record.
colTok = cell(1, nVar);
if hasProdFlag
    for k = 1:nVar, colTok{k} = repmat({''}, nRec, 1); end
    for r = 1:nRec
        tk = tokens{r};
        for k = 1:nFixed, colTok{k}{r} = tk{k}; end
        [cols, vals] = localPlaceProdFlagTokens(tk, pfIdx, nFixed, nVar);
        for m = 1:numel(cols)
            colTok{cols(m)}{r} = vals{m};
        end
    end
elseif hasRestOfLine
    % The leading columns are ordinary tokens; the last one is the rest of
    % the raw line, sliced at the end of token nVar-1 so that its internal
    % spacing survives verbatim. vertcat cannot be used here: with a
    % variable token count the rows are not one matrix.
    for k = 1:nVar-1
        colTok{k} = cellfun(@(tk) tk{k}, tokens, 'UniformOutput', false);
    end
    tokEnds = regexp(cellstr(dataLines), '\S+', 'end');
    cut = cellfun(@(e) e(nVar-1), tokEnds);
    colTok{nVar} = cellstr(strtrim(extractAfter(string(dataLines(:)), cut(:))));
else
    tokMat = vertcat(tokens{:});
    for k = 1:nVar, colTok{k} = tokMat(:, k); end
end
end

% ========================================================================
function [cols, vals] = localPlaceProdFlagTokens(tk, pfIdx, nFixed, nVar)
% The conditional columns one prod_flag record carries: for every set
% bit b (bit 0 = rightmost character) the next token belongs to column
% pfIdx + 1 + b. Bits past the declared columns consume their token but
% place nothing.
pf = tk{pfIdx};
nb = numel(pf);
pos = nFixed;
cols = zeros(1, 0);
vals = cell(1, 0);
for b = 0:nb-1                       % bit 0 = rightmost char
    if pf(nb - b) == '1'
        pos = pos + 1;
        kk = pfIdx + 1 + b;
        if kk <= nVar
            cols(end+1) = kk;        %#ok<AGROW> at most nb entries
            vals{end+1} = tk{pos};   %#ok<AGROW>
        end
    end
end
end

% ========================================================================
function [data, isNumericCol] = localConvertColumns(colTok, cls, varNames, ...
    fileName, nRec, nVar)
% Numeric value of every column that is neither a bit string nor text;
% a column with a token str2double cannot read is marked non-numeric.
data = nan(nRec, nVar);
isNumericCol = true(1, nVar);
for k = 1:nVar
    if cls.isBitStr(k) || cls.isCharCol(k)
        isNumericCol(k) = false;
        continue
    end
    present = ~cellfun('isempty', colTok{k});
    vals = nan(nRec, 1);
    if cls.isBitStringNumeric(k)
        tok = colTok{k}(present);
        bad = find(~cellfun(@(t) all(ismember(t, '01')), tok), 1);
        if ~isempty(bad)
            error('gracefoReading:readL1b:badBitString', ...
                ['Column "%s" of %s is declared as bit characters but ', ...
                 'record %d holds "%s". Refusing to guess a number from ', ...
                 'it.'], varNames{k}, fileName, bad, tok{bad});
        end
        vals(present) = cellfun(@(t) bin2dec(t), tok);
        data(:, k) = vals;
        continue
    end
    vals(present) = gracefoReading.internal.tokensToDouble(colTok{k}(present));
    stillNaN = present & isnan(vals);
    litNaN = present & (strcmpi(colTok{k}, 'nan') | strcmpi(colTok{k}, 'nanf'));
    if any(stillNaN & ~litNaN)
        isNumericCol(k) = false;
    else
        data(:, k) = vals;
    end
end
end

% ========================================================================
function [timeMjd, timeNs, mjdEpoch] = localBuildTimeTags(data, isNumericCol, ...
    colTok, timeColIdx, fracScale, dataLineNos, fileName, varNames)
% Double MJD pair AND exact int64 nanoseconds from the time-tag columns.
%
% Every time-tag token must be a finite number. A token str2double cannot
% read made the whole column non-numeric, and a NaN tag became int64 0,
% the tag-0 placeholder: refused here with its line instead (review
% R-003, 2026-12-03).
for c = timeColIdx
    tv = data(:, c);
    if ~isNumericCol(c)
        tv = gracefoReading.internal.tokensToDouble(colTok{c});
    end
    bad = find(~isfinite(tv), 1);
    if ~isempty(bad)
        error('gracefoReading:readL1b:badTimeToken', ...
            ['Data line %d of %s: time-tag column "%s" holds "%s", which is ', ...
             'not a finite number. Refusing to invent an epoch for it.'], ...
            dataLineNos(bad), fileName, varNames{c}, colTok{c}{bad});
    end
end

% The epoch arithmetic itself lives in internal/gpsSecondsToMjd, shared
% with the classic binary parser. Splitting the tag into whole and
% fractional seconds is this function's job, because only here is the
% declared unit of the fractional column known.
if isscalar(timeColIdx)
    v = data(:, timeColIdx);
    intPart = floor(v);
    fracPart = v - intPart;
else
    intPart = data(:, timeColIdx(1));
    fracPart = fracScale * data(:, timeColIdx(2));
end
[timeMjd, timeNs, mjdEpoch] = ...
    gracefoReading.internal.gpsSecondsToMjd(intPart, fracPart);
end

% ========================================================================
function [obs, aux] = localAssembleAux(data, isNumericCol, colTok, cls, ...
    varNames, varAttrs, timeColIdx, timeVarUsed, mjdEpoch, fileName, ...
    numRecordsHeader, nRec, headerLines)
% Observation matrix and the aux struct: metadata, units, attributes and
% one field per auxiliary column.
fieldNames = cls.fieldNames;
nVar = numel(varNames);

% ---- classify obs vs aux ----------------------------------------------
isAux = ~isNumericCol | cls.isBitStr | cls.isCharCol | cls.isIdCol;
isAux(timeColIdx) = true;
obsCols = find(~isAux);
obs = data(:, obsCols);

% ---- metadata ----------------------------------------------------------
aux = struct();
aux.fileName = fileName;
[~, base] = fileparts(fileName);
prodTok = regexp(char(base), '^([A-Z]{3}1B)', 'tokens', 'once');
if isempty(prodTok), aux.product = ''; else, aux.product = prodTok{1}; end
aux.obsNames = varNames(obsCols);
aux.variableNames = varNames;
aux.timeVariable = timeVarUsed;
aux.timeSystem = 'GPS';
aux.epochDescription = 'Continuous seconds past 2000-01-01 12:00:00 GPS (no leap seconds)';
aux.epochMJD = mjdEpoch;
aux.numRecordsHeader = numRecordsHeader;
aux.numRecordsActual = nRec;
aux.numRecordsFlagged = 0;
aux.header = headerLines(:);

aux.variableFieldNames = fieldNames;
unitStruct = struct();
for k = 1:nVar
    fn = fieldNames{k};
    a = varAttrs.(fn);
    if isfield(a, 'units'), unitStruct.(fn) = a.units; end
end
aux.variableUnits = unitStruct;
aux.variableAttributes = varAttrs;

% ---- auxiliary columns -------------------------------------------------
for k = 1:nVar
    if ~isAux(k) || any(k == timeColIdx), continue; end
    fn = fieldNames{k};
    if cls.isBitStr(k)
        raw = char(colTok{k});
        aux.(fn) = raw;
        aux.(gracefoReading.internal.flagBitsFieldName(fn)) = raw(:, end:-1:1) == '1';
    elseif isNumericCol(k)
        aux.(fn) = data(:, k);
    else
        col = colTok{k};
        if all(cellfun('length', col) == 1)
            aux.(fn) = char(col);
        else
            aux.(fn) = col;
        end
    end
end
end
