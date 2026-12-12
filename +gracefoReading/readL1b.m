function [time, obs, aux] = readL1b(fileName, options)
%READL1B  Read one GRACE-FO or classic GRACE Level-1B product file (ASCII, classic binary, .gz).
%
%   SYNTAX
%     [time, obs, aux] = gracefoReading.readL1b(fileName)
%     [time, obs, aux] = gracefoReading.readL1b(fileName, Name, Value)
%
%   DESCRIPTION
%     Reads one Level-1B product file: a GRACE-FO ASCII product, a
%     classic GRACE ASCII product or a classic GRACE binary product,
%     each plain or gzip-compressed (.gz).
%
%     The GRACE-FO Level-1B RL04 ASCII products (ACC1B/ACT1B, SCA1B,
%     KBR1B, LRI1B, GNV1B, THR1B, MAS1B, ...) share one structure: a
%     YAML header terminated by "# End of YAML header" whose
%     "variables:" list declares every data column in order, followed
%     by whitespace-delimited records.
%     The reader is driven entirely by the file's own header, so no
%     release-dependent column tables are hard-coded.
%
%     Handled automatically:
%       - single (gps_time, or CLK1B's receiver-time rcv_time) and
%         split (time_intg + time_frac) time tags
%         with unit-aware fractional scaling, read from each file's own
%         header rather than assumed per product family: microseconds
%         in the real IHK1B/MAS1B/THR1B/TNK1B files, nanoseconds in
%         MAG1B,
%       - bit-string flag columns (qualflg, prod_flag) preserved as
%         character bit patterns and decoded into logical bit matrices,
%       - prod_flag-controlled variable-length records (MAS1B, and the
%         accelerometer housekeeping product AHK1B, whose declared
%         columns are present per record exactly where their bit is
%         set); absent values are returned as NaN,
%       - declared names that are not MATLAB identifiers, such as
%         AHK1B's "TSU Z-": the aux field is renamed under the
%         variableNameAdjusted warning and stays distinct from its
%         siblings, rather than colliding with them,
%       - a trailing free-text column that the header declares as the
%         remaining portion of each record (LHK1B's sensorname): it
%         absorbs the rest of the line, spaces and all, instead of
%         being counted as extra columns,
%       - gzip-compressed input (.gz), decompressed in memory,
%       - strict row-integrity checking with exact line-number reports,
%       - optional content-hashed caching of parsed results.
%
%     Classic GRACE (2002-2017) files, whose headers are "KEY : VALUE"
%     records terminated by "END OF HEADER", are detected
%     automatically, and so is the variant: the header's own
%     "FILE FORMAT 0=BINARY 1=ASCII" record decides whether the data
%     section is packed big-endian binary or whitespace-separated
%     text. Classic headers do not declare their columns, so the
%     layout comes from a per-product table - measured on real RL02
%     files, for the binary variant and for the ASCII one alike
%     - or from the 'ColumnNames' option (ASCII only). See ACCURACY
%     AND LIMITATIONS for what that distinction means.
%
%   INPUT
%     fileName - string | char, 1x1
%                Path to a Level-1B product file: GRACE-FO ASCII,
%                classic GRACE ASCII or classic GRACE binary, plain or
%                gzip-compressed (.gz).
%                Validation: an absolute path (since 4.0.0), or a
%                bare file name which() finds on the MATLAB path
%                (since 4.1.0); an absolute one must be a file.
%                Required, positional.
%
%     'TimeVariable' - string, 1x1
%                Override of the automatic time-tag detection: one
%                variable name, or two joined by '+', e.g.
%                "time_intg+time_frac". A third part raises
%                badTimeVariable (up to 2.4.0 it was dropped from the
%                observations without notice).
%                Options: any variable name declared in the header.
%                Default: "" (automatic detection).
%
%     'TimeRange' - double, 1x2 | datetime, 1x2
%                Inclusive epoch window. Doubles are interpreted as
%                decimal MJD, datetimes on the GPS time scale. Decided
%                on the exact int64 tag: a datetime bound counts to
%                the nanosecond; a decimal-MJD bound is widened by its
%                own spacing (0.63 microsecond around MJD 58849), so a
%                bound formed from a record's epoch keeps that record.
%                Decimal MJD means one number per bound, not the
%                [MJD, seconds-of-day] pair that TimeFormat "mjd"
%                returns; from such a pair use t(:,1) + t(:,2)/86400.
%                Datetimes with a TimeZone are refused (badTimeRange)
%                rather than converted, the bounds being read on the
%                GPS time scale (since 2.6.0; before, MATLAB's own
%                zoned/unzoned error).
%                Default: [] (no restriction).
%
%     'TimeFormat' - string, 1x1
%                Representation of the TIME output.
%                Options: "mjd" (integer MJD + seconds of day),
%                "datetime" (GPS time scale), "gpsns" (int64 GPS
%                nanoseconds past 2000-01-01 12:00:00).
%                Default: "mjd".
%
%     'ApplyQualityFlags' - logical, 1x1
%                If true, every record whose qualflg has ANY bit set is
%                removed; the number removed is reported in
%                aux.numRecordsFlagged. Mutually exclusive with
%                'QualityBitMask'.
%                Options: true | false. Default: false.
%
%     'QualityBitMask' - double, 1xQ
%                Selective alternative to 'ApplyQualityFlags': removes
%                records where any of the LISTED qualflg bits is set.
%                Bit numbering is 0-based, bit 0 = rightmost character
%                of the bit string. Bits beyond the flag width select
%                nothing; they are named by the qualityBitOutOfRange
%                warning (since 2.6.0; silently ignored before).
%                Options: non-negative integers. Default: [] (off).
%
%     'CacheDir' - string, 1x1
%                Absolute path (since 4.0.0) of the directory for
%                content-hashed .mat parse caches, created if it does
%                not exist. The cache key is the
%                SHA-256 digest of file content + toolbox version +
%                'TimeVariable' + 'ColumnNames'; TimeRange, TimeFormat
%                and quality filtering are applied after loading, so
%                one entry serves every combination of them.
%                Default: "" (caching disabled).
%
%     'ColumnNames' - string, 1xC
%                Classic ASCII files only: explicit column names in
%                file order, overriding the built-in layout; an error
%                (columnNamesNotForBinary) for classic binary files;
%                ignored for YAML-header files, which declare their
%                own.
%                Default: [] (use the built-in layout table).
%
%     'DropZeroTime' - logical, 1x1
%                If true, records whose time tag is exactly zero
%                (2000-01-01 12:00:00, the tag epoch itself) are
%                removed. Such records are placeholders, not data:
%                real TIM1B_2020-01-02_D_04 carries 31 of them among
%                10 800. They are counted in aux.numRecordsZeroTime and
%                reported by the zeroTime warning either way.
%                Options: true | false. Default: false (returned
%                unchanged).
%
%   OUTPUT
%     time - double, [N x 2] | datetime, [N x 1] | int64, [N x 1]
%                Epochs according to 'TimeFormat': [N x 2] integer MJD
%                and seconds of day (default), datetime on the GPS time
%                scale, or int64 GPS nanoseconds. GRACE(-FO) time tags
%                count continuous GPS seconds past 2000-01-01 12:00:00
%                with no leap seconds; the MJD split uses floor/mod
%                arithmetic.
%     obs  - double, [N x M]
%                Observation columns: numeric variables that are not
%                time tags, not char-typed, not bit-string flags and
%                not "_id" identifiers. Column j corresponds to
%                aux.obsNames{j}; values absent because of prod_flag
%                are NaN.
%     aux  - struct, 1x1
%                Metadata and non-observation columns. Fields:
%                obsNames, variableNames, variableFieldNames,
%                variableUnits, variableAttributes, timeVariable,
%                timeSystem, epochDescription, epochMJD,
%                numRecordsHeader, numRecordsActual,
%                numRecordsFlagged, numRecordsZeroTime, header,
%                product, fileName,
%                headerFormat ('yaml' | 'classic' (classic ASCII) |
%                'classicBinary'), cacheHit
%                (logical), classicHeaderFields (classic only),
%                qualflg / qualflgBits, prod_flag / prodFlagBits, and
%                one field per further auxiliary column.
%                epochMJD is 51544, the MJD of 2000-01-01 00:00:00; the
%                tag epoch itself is 12:00 that day (MJD 51544.5), as
%                aux.epochDescription states.
%                The record counters: numRecordsActual = records parsed
%                from the file, before any removal; numRecordsFlagged =
%                parsed records that 'ApplyQualityFlags' or
%                'QualityBitMask' selects (0 if neither is set or the
%                file has no qualflg), whether or not 'DropZeroTime' or
%                'TimeRange' also remove them; numRecordsZeroTime =
%                parsed records whose time tag is exactly zero, whether
%                or not 'DropZeroTime' removes them. Removals by
%                'TimeRange' are not counted; numRecordsActual minus
%                size(time, 1) is the total removed.
%                variableFieldNames gives, per declared variable, the
%                aux field that carries it; it equals variableNames
%                except where a declared name is not a valid or unique
%                MATLAB field name. See the HTML reference page for
%                the full table.
%
%   ACCURACY AND LIMITATIONS
%     - Time in the default "mjd" format is a double pair whose
%       seconds of day are formed from the whole second and the
%       fraction apart; each is within 7.3e-12 s of the file's tag
%       (measured on real MAS1B, THR1B and LHK1B: at most 1.8e-12 s).
%       That meets the LRI requirement - a tag error times a range
%       rate of 1 m/s far below a nanometre - for the microsecond tags
%       and the nanosecond tags of MAG1B and LHK1B alike. Up to 2.3.1
%       the seconds of day came from a double near 6.3e8 s and were up
%       to 60 ns off. "datetime" is built from the same pair. The
%       "gpsns" format is exact integer arithmetic and the recommended
%       handoff to nanosecond pipelines, since a single double cannot
%       hold 2020-era GPS nanoseconds (~6.3e17 > 2^53) without
%       rounding.
%     - A time token that is not a finite number is refused
%       (badTimeToken) with its line number; it is never turned into
%       a NaN epoch or a time tag 0.
%     - Values are converted with str2double, i.e. to the nearest
%       double; the ASCII products carry fewer significant digits than
%       a double, so no precision is lost relative to the file.
%     - Quality filtering removes whole records; it does not repair or
%       interpolate. Gaps that result are reported by
%       gracefoReading.findGaps, not by this function.
%     - Classic GRACE (2002-2017) comes in two variants, and they are
%       NOT on the same footing:
%         BINARY (the ".dat" files, header "FILE FORMAT ... : 0") is
%         read from a MEASURED layout and does not warn. ACC1B, SCA1B,
%         GNV1B, KBR1B, THR1B, MAS1B, MAG1B and AHK1B were derived
%         from real RL02 files of 2008-01-01 and each checked against
%         a physical quantity it must reproduce. The layouts hold for
%         release 03 as well as 02: SCA1B and KBR1B, the only products
%         RL03 publishes, were checked against real RL03 files.
%         ASCII (the ".asc" files) no longer warns either. Its column
%         order and rendering are MEASURED against the JPL Level-1
%         read software's own Bin2AsciiLevel1 output, which is not
%         the binary order everywhere: MAG1B prints GRACE_id before
%         time_ref, and AHK1B writes `status` as a bit string. Both
%         come from classicLayout. A caller-supplied 'ColumnNames'
%         still warns, because that layout is the caller's.
%       Classic qualflg was the open question and is now answered: the
%       binary files store it as a single BYTE bitmask, which the
%       reader renders as the same 8-character bit string the GRACE-FO
%       products use, so decodeQualFlags works on both unchanged.
%       Classic headers state neither units nor bit meanings. Since
%       1.3.0 both come from the product's table in the GRACE Level-1B
%       handbook (JPL D-22027 v1.3, chapter 6) and land in
%       aux.variableUnits and aux.variableAttributes.<name>.flag_meanings
%       where a GRACE-FO header puts them, spelled as the GRACE-FO
%       headers spell the same quantity (seconds, milliseconds, m/s2,
%       ...). AHK1B has no chapter-6 table and states none; a caller's
%       'ColumnNames' gets none either.
%     - Binary classic products are read; binary GRACE-FO products are
%       not, there being none in the ASCII releases this toolbox reads.
%     - Caching trusts the SHA-256 content digest; if no JVM is
%       available the digest cannot be computed and the file is parsed
%       normally after a cacheUnavailable warning.
%
%     - A record may carry MORE whitespace-separated tokens than the
%       header declares variables only when the last declared variable
%       says so itself, in its comment or long_name, as LHK1B's
%       sensorname does ("Entire remaining portion of each record").
%       That column then takes the rest of the line verbatim,
%       internal spacing included, and is returned as text in aux.
%       Every other surplus token is still columnMismatch with its
%       line number, and a record SHORT of the declared count is an
%       error either way. The rule is the header's sentence, never the
%       column's position, and it does not apply to a file that also
%       declares prod_flag.
%
%   ERRORS
%     gracefoReading:path:notAbsolute             fileName is neither absolute
%                                                 nor a bare file name on the
%                                                 MATLAB path, or 'CacheDir' is
%                                                 relative (since 4.0.0)
%     gracefoReading:readL1b:badHeader            no recognized header end marker
%     gracefoReading:readL1b:binaryNotSupported   GRACE-FO YAML header declares
%                                                 a binary format
%     gracefoReading:readL1b:noVariables          no variables declared
%     gracefoReading:readL1b:noTime               no time tag identified
%     gracefoReading:readL1b:timeVariableNotFound 'TimeVariable' not in header
%     gracefoReading:readL1b:unknownFracUnit      unsupported time_frac unit
%     gracefoReading:readL1b:columnMismatch       row-integrity violation
%     gracefoReading:readL1b:noData               no data records
%     gracefoReading:readL1b:conflictingQualityOptions
%                                                 both quality options given
%     gracefoReading:readL1b:badBitString
%       a classic ASCII column written as bit characters holds
%       something that is not a bit string
%     gracefoReading:readL1b:classicUndefinedProdFlagBit
%       a classic record sets a prod_flag bit its layout does not
%       define; the field's width is unknown, so it is refused
%     gracefoReading:readL1b:unsupportedClassicProduct
%                                                 classic file without a known
%                                                 layout and no 'ColumnNames'
%     gracefoReading:readL1b:classicRecordMismatch
%                                                 classic binary record length
%                                                 disagrees with the file
%     gracefoReading:readL1b:columnNamesNotForBinary
%                                                 'ColumnNames' given for a
%                                                 classic BINARY product
%     gracefoReading:readL1b:fileUnreadable       file could not be opened
%     gracefoReading:readL1b:badClassicType       unknown classic field type
%     gracefoReading:readL1b:badTimeToken         a time-tag token is not a
%                                                 finite number
%     gracefoReading:readL1b:badTimeRange         'TimeRange' is not two
%                                                 finite epochs, or holds
%                                                 datetimes with a TimeZone
%     gracefoReading:readL1b:badTimeVariable      'TimeVariable' has more
%                                                 than two parts or an
%                                                 empty part
%
%   WARNINGS
%     gracefoReading:readL1b:recordCountMismatch  header/actual count differ
%     gracefoReading:readL1b:cacheUnavailable     hashing failed; parsed fresh
%     gracefoReading:readL1b:classicExperimental  classic ASCII read
%                                                 with caller-supplied
%                                                 'ColumnNames'
%     gracefoReading:readL1b:variableNameAdjusted declared variable name
%                                                 not usable as a struct
%                                                 field; aux field renamed
%     gracefoReading:readL1b:zeroTime             records whose time tag
%                                                 is exactly zero; says
%                                                 whether 'DropZeroTime'
%                                                 removed them
%     gracefoReading:readL1b:qualityBitOutOfRange 'QualityBitMask' names
%                                                 bits beyond the qualflg
%                                                 width (since 2.6.0)
%
%   EXAMPLE
%     % 1. plain read of one daily accelerometer file
%     [t, acc, aux] = gracefoReading.readL1b(fullfile(pwd, 'ACT1B_2020-01-01_C_04.txt'));
%     plot(t(:,2)/3600, acc(:, strcmp(aux.obsNames,'lin_accl_x')));
%
%     % 2. exact int64 nanoseconds, cached, selective flag filtering
%     [tns, m, aux] = gracefoReading.readL1b(fullfile(pwd, 'MAS1B_2020-01-01_C_04.txt'), ...
%         'TimeFormat', 'gpsns', 'QualityBitMask', [6 7], ...
%         'CacheDir', fullfile(tempdir, 'l1bcache'));
%
%     % 3. one hour of a KBR1B file as datetime (a .gz copy is read
%     %    the same way, under its .gz name)
%     [t, kbr] = gracefoReading.readL1b(fullfile(pwd, 'KBR1B_2020-01-01_Y_04.txt'), ...
%         'TimeFormat', 'datetime', ...
%         'TimeRange', [datetime(2020,1,1,0,0,0), datetime(2020,1,1,1,0,0)]);
%
%     % 4. a classic GRACE binary file; its header decides the variant
%     [t, sca, aux] = gracefoReading.readL1b(fullfile(pwd, 'SCA1B_2008-01-01_A_02.dat'));
%     disp(aux.headerFormat)                 % classicBinary
%
%   See also gracefoReading.readL1bMulti, gracefoReading.findGaps,
%            gracefoReading.findL1bFiles, gracefoReading.decodeQualFlags,
%            gracefoReading.checkQuaternionNorm,
%            gracefoReading.writeGroopsInstrument,
%            gracefoReading.readGroopsInstrument, gracefoReading.version
%
%   Toolbox:  gracefoReading v4.1.1
%   Created:  2026-08-01
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    fileName (1,1) string {gracefoReading.internal.mustBeFilePath(fileName, "exist")}
    options.TimeVariable (1,1) string = ""
    options.TimeRange {mustBeTimeRange} = []
    options.TimeFormat (1,1) string ...
        {mustBeMember(options.TimeFormat, ["mjd","datetime","gpsns"])} = "mjd"
    options.ApplyQualityFlags (1,1) logical = false
    options.QualityBitMask (1,:) double {mustBeInteger, mustBeNonnegative} = []
    options.CacheDir (1,1) string = ""      % "" = off; else absolute, checked below
    options.ColumnNames (1,:) string = string.empty
    options.DropZeroTime (1,1) logical = false
end
fileName = gracefoReading.internal.resolveFilePath(fileName);   % a bare name on the path: its full path
if options.CacheDir ~= ""
    gracefoReading.internal.mustBeAbsolutePath(options.CacheDir);
end

if options.ApplyQualityFlags && ~isempty(options.QualityBitMask)
    error('gracefoReading:readL1b:conflictingQualityOptions', ...
        ['Specify either ''ApplyQualityFlags'' (all bits) or ', ...
         '''QualityBitMask'' (selected bits), not both.']);
end

% ---- read file (gzip-aware) -------------------------------------------
% Bytes, not text, and then char() over the bytes. The classic GRACE
% products are BINARY after an ASCII header, and a char read applies the
% file encoding: an arbitrary byte sequence is not valid UTF-8, so bytes
% would be replaced or merged and the records destroyed - silently,
% because the ASCII header would still look perfectly readable.
% char() of a uint8 row maps each byte to the same code point, so the
% text paths below see exactly what they saw before.
rawBytes = gracefoReading.internal.readBytesMaybeGz(fileName);
rawText = char(rawBytes);

% ---- cache lookup ------------------------------------------------------
cacheFile = localCacheFile(rawText, options);

if cacheFile ~= "" && isfile(cacheFile)
    S = load(cacheFile, 'timeMjd', 'timeNs', 'obs', 'aux');
    timeMjd = S.timeMjd; timeNs = S.timeNs; obs = S.obs; aux = S.aux;
    aux.fileName = fileName;      % cache may have been written elsewhere
    aux.cacheHit = true;
else
    [timeMjd, timeNs, obs, aux] = localParse(rawText, rawBytes, fileName, ...
        options.TimeVariable, options.ColumnNames);
    aux.cacheHit = false;
    if cacheFile ~= ""
        save(cacheFile, 'timeMjd', 'timeNs', 'obs', 'aux');
    end
end
nRec = size(timeMjd, 1);

% ---- zero time tags (issue #29) ---------------------------------------
isZeroTime = timeNs == 0;
aux.numRecordsZeroTime = nnz(isZeroTime);
localWarnZeroTime(isZeroTime, options.DropZeroTime, fileName);

% ---- quality filtering -------------------------------------------------
[keep, aux] = localQualityKeep(aux, options, nRec, fileName);
if options.DropZeroTime
    keep = keep & ~isZeroTime;
end

% ---- time-range filtering ---------------------------------------------
if ~isempty(options.TimeRange)
    [lo, hi] = localRangeNs(options.TimeRange);
    keep = keep & timeNs >= lo & timeNs <= hi;
end

if ~all(keep)
    timeMjd = timeMjd(keep, :);
    timeNs  = timeNs(keep, :);
    obs = obs(keep, :);
    aux = gracefoReading.internal.filterAuxRecords(aux, keep, nRec);
end

% ---- output time format ------------------------------------------------
time = gracefoReading.internal.formatEpoch(timeMjd, timeNs, ...
    options.TimeFormat, aux.epochMJD);
end

% ========================================================================
function cacheFile = localCacheFile(rawText, options)
% Path of the content-hashed parse cache, "" when caching is off or the
% content hash cannot be computed.
cacheFile = "";
if options.CacheDir ~= ""
    key = gracefoReading.internal.contentHash(rawText, ...
        gracefoReading.version(), char(options.TimeVariable), ...
        strjoin(options.ColumnNames, ','));
    if key == ""
        warning('gracefoReading:readL1b:cacheUnavailable', ...
            'Content hashing unavailable (no JVM?); parsing without cache.');
    else
        if ~isfolder(options.CacheDir), mkdir(options.CacheDir); end
        cacheFile = fullfile(options.CacheDir, "gracefoReading_" + key + ".mat");
    end
end
end

% ========================================================================
function localWarnZeroTime(isZeroTime, dropZeroTime, fileName)
% A tag of exactly zero is the tag epoch itself, 2000-01-01 12:00:00:
% a placeholder the producer wrote where it had no time, never a real
% epoch of a 2002-or-later mission. Reported whether or not it is
% removed, because a caller who never asked should still learn that
% the file carries such records.
numZero = nnz(isZeroTime);
if numZero > 0
    if dropZeroTime
        action = 'removed (''DropZeroTime'')';
    else
        action = 'returned unchanged; ''DropZeroTime'', true removes them';
    end
    warning('gracefoReading:readL1b:zeroTime', ...
        ['%s: %d of %d record(s) carry the time tag 0 (2000-01-01 12:00:00), ', ...
         'the first at record %d; %s.'], ...
        fileName, numZero, numel(isZeroTime), find(isZeroTime, 1), action);
end
end

% ========================================================================
function [keep, aux] = localQualityKeep(aux, options, nRec, fileName)
% Records the quality options keep, and aux.numRecordsFlagged for the
% ones they select. A file without qualflg keeps every record.
keep = true(nRec, 1);
if isfield(aux, 'qualflgBits')
    if options.ApplyQualityFlags
        keep = ~any(aux.qualflgBits, 2);
    elseif ~isempty(options.QualityBitMask)
        cols = options.QualityBitMask + 1;
        localWarnBitsOutOfRange(options.QualityBitMask, ...
            size(aux.qualflgBits, 2), fileName);
        cols = cols(cols <= size(aux.qualflgBits, 2));
        keep = ~any(aux.qualflgBits(:, cols), 2);
    end
    aux.numRecordsFlagged = nnz(~keep);
end
end

% ========================================================================
function localWarnBitsOutOfRange(bitMask, nBits, fileName)
% Bits past the flag width cannot be set in any record, so they select
% nothing; named here because a mask meant for another product's wider
% flag would otherwise filter less than its caller believes.
outside = unique(bitMask(bitMask >= nBits));
if ~isempty(outside)
    warning('gracefoReading:readL1b:qualityBitOutOfRange', ...
        ['%s: ''QualityBitMask'' bit(s) %s lie beyond the %d-bit qualflg ', ...
         '(bits 0 to %d) and select no record.'], ...
        fileName, strjoin(string(outside), ', '), nBits, nBits - 1);
end
end

% ========================================================================
function [timeMjd, timeNs, obs, aux] = localParse(rawText, rawBytes, fileName, ...
    timeVarOpt, columnNames)
% Dispatch on whichever header-end marker comes first; for classic files
% the binary/ASCII variant is decided by the header's FILE FORMAT field,
% never by bytes in the data section.
lines = splitlines(string(rawText));

yamlEnd = find(contains(lines, "End of YAML header"), 1);
classicEnd = find(strtrim(lines) == "END OF HEADER", 1);

if ~isempty(yamlEnd) && (isempty(classicEnd) || yamlEnd < classicEnd)
    [timeMjd, timeNs, obs, aux] = gracefoReading.internal.parseYamlProduct( ...
        lines, yamlEnd, fileName, timeVarOpt);
    aux.headerFormat = 'yaml';
elseif ~isempty(classicEnd)
    [timeMjd, timeNs, obs, aux] = localParseClassic(lines, classicEnd, ...
        rawBytes, fileName, timeVarOpt, columnNames);
else
    error('gracefoReading:readL1b:badHeader', ...
        ['No "# End of YAML header" (GRACE-FO) or "END OF HEADER" ', ...
         '(classic GRACE) marker found in %s; not a supported L1B ASCII product.'], fileName);
end
end

% ========================================================================
function [timeMjd, timeNs, obs, aux] = localParseClassic(lines, classicEnd, ...
    rawBytes, fileName, timeVarOpt, columnNames)
% Classic GRACE file: binary or ASCII variant by the header's FILE FORMAT.
%
% Looked up by the key the header actually prints, not by a sanitised
% field name: makeValidName rewrites "FILE FORMAT 0=BINARY 1=ASCII" in a
% way that is its business, not this dispatch's, and getting it wrong
% would silently route a binary file through the text parser.
[~, hdrKeys, hdrValues] = ...
    gracefoReading.internal.parseClassicHeader(lines(1:classicEnd));
iFmt = find(startsWith(hdrKeys, "FILE FORMAT"), 1);
isBinary = ~isempty(iFmt) && str2double(hdrValues(iFmt)) == 0;
if isBinary
    if ~isempty(columnNames)
        error('gracefoReading:readL1b:columnNamesNotForBinary', ...
            ['%s is a classic BINARY product; its record layout is a ', ...
             'sequence of typed fields, so ''ColumnNames'' cannot ', ...
             'describe it. Names come from the measured layout table.'], ...
            fileName);
    end
    [timeMjd, timeNs, obs, aux] = gracefoReading.internal.parseClassicBinary( ...
        rawBytes, fileName, timeVarOpt);
    aux.headerFormat = 'classicBinary';
else
    % The measured layouts now cover the ASCII variant as well, so it no
    % longer warns. What still does is a CALLER-SUPPLIED layout: those
    % names are the caller's claim about the file, not something this
    % toolbox has checked.
    if ~isempty(columnNames)
        warning('gracefoReading:readL1b:classicExperimental', ...
            ['Classic GRACE ASCII file %s is being read with ', ...
             '''ColumnNames'' you supplied. Those columns are your ', ...
             'claim about the file - this toolbox has not validated ', ...
             'them against it, and a wrong order yields plausible ', ...
             'numbers rather than an error. The built-in layouts are ', ...
             'measured; omit ''ColumnNames'' to use them.'], fileName);
    end
    [timeMjd, timeNs, obs, aux] = gracefoReading.internal.parseClassicProduct( ...
        lines, classicEnd, fileName, timeVarOpt, columnNames);
    aux.headerFormat = 'classic';
end
end

% ========================================================================
function mustBeTimeRange(tr)
% Validator of 'TimeRange': empty (no restriction), or two finite epochs
% as decimal MJD or as unzoned datetimes. Rejects exactly the inputs the
% range conversion below could not use, under one identifier.
if isempty(tr)
    return
end
if numel(tr) ~= 2 || (isdatetime(tr) && any(isnat(tr(:)))) || ...
        (~isdatetime(tr) && ~(isnumeric(tr) && all(isfinite(double(tr(:))))))
    error('gracefoReading:readL1b:badTimeRange', ...
        ['''TimeRange'' must be two finite epochs: two decimal-MJD numbers ', ...
         'or two datetimes.']);
end
if isdatetime(tr) && ~isempty(tr.TimeZone)
    error('gracefoReading:readL1b:badTimeRange', ...
        ['''TimeRange'' datetimes must have no TimeZone (given: "%s"); they ', ...
         'are read on the GPS time scale.'], tr.TimeZone);
end
end

% ========================================================================
function [lo, hi] = localRangeNs(tr)
%LOCALRANGENS  'TimeRange' as inclusive int64 GPS-nanosecond bounds.
%   Compared on the exact tag, never on decimal MJD (review N-002,
%   2026-12-03: two roundings of the same epoch disagreed for about one
%   bound in twenty). A datetime is split into its day and its time of
%   day, each exact; a decimal-MJD bound cannot name an epoch closer than
%   its own spacing, so it is widened by that spacing. tr has passed
%   mustBeTimeRange.
nsDay = int64(86400) * int64(1e9);
noon = int64(43200) * int64(1e9);
if isdatetime(tr)
    tr = sort(tr(:));
    day0 = dateshift(tr, 'start', 'day');
    nDay = int64(round(days(day0 - datetime(2000, 1, 1))));
    ns = nDay * nsDay - noon + int64(round(seconds(tr - day0) * 1e9));
    lo = ns(1);
    hi = ns(2);
else
    tr = sort(double(tr(:)));
    whole = floor(tr);
    ns = (int64(whole) - int64(51544)) * nsDay - noon + ...
        int64(round((tr - whole) * 86400e9));
    spacing = int64(ceil(eps(tr) * 86400e9));
    lo = ns(1) - spacing(1);
    hi = ns(2) + spacing(2);
end
end
