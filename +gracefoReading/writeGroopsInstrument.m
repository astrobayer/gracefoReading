function writeGroopsInstrument(fileName, time, data, options)
%WRITEGROOPSINSTRUMENT  Export time and observations as a GROOPS ASCII instrument file.
%
%   SYNTAX
%     gracefoReading.writeGroopsInstrument(fileName, time, data)
%     gracefoReading.writeGroopsInstrument(fileName, time, data, Name, Value)
%
%   DESCRIPTION
%     Writes an ASCII instrument file in the GROOPS convention
%
%         groops instrument version=<version>
%         <typeCode> <dataColumns>          (type/dimension header)
%         <numRecords>                      (record-count line)
%         <decimalMJD> <data1> <data2> ...  (one line per record)
%
%     closing the loop from PO.DAAC Level-1B files read with this
%     toolbox to GROOPS-based processing without intermediate scripts.
%     Output always uses Unix line endings (LF) on every platform, so
%     files written on Windows and Linux are byte-identical.
%
%   INPUT
%     fileName - string | char, 1x1
%                Absolute output path (since 4.0.0); an existing file
%                is overwritten. Required, positional.
%
%     time - double, [N x 2] | datetime, [N x 1]
%                Epochs as returned by gracefoReading.readL1b: integer
%                MJD and seconds of day, or datetime on the GPS time
%                scale (without a TimeZone). Converted to the decimal
%                MJD that GROOPS expects. int64 GPS nanoseconds
%                (readL1b 'TimeFormat' "gpsns") and a datetime with a
%                TimeZone are refused with badTimeFormat (since 2.6.0;
%                both failed before, with a less specific error).
%                Required, positional.
%
%     data - double, [N x M]
%                Observation columns to write; M may be zero, which
%                produces a time-only file.
%                Required, positional.
%
%     'TypeCode' - double, 1x1
%                GROOPS epoch-type code written as the first integer of
%                the type/dimension header.
%                Options: integer-valued; 0 denotes a generic
%                MISCVALUES-style record, other codes denote typed
%                records (accelerometer, star camera, ...) as defined
%                by the GROOPS release in use.
%                Default: 0.
%
%     'Version' - double, 1x1
%                Version tag written on the first line.
%                Options: integer-valued, e.g. 20200123.
%                Default: 20200123.
%
%     'NumberFormat' - string, 1x1
%                printf format applied to each data value (since 2.6.0;
%                replaces 'Format').
%                Options: any valid floating-point conversion, e.g.
%                "%.16e" for full double precision or "%.6f" for
%                compact output.
%                Default: "%.16e".
%
%     'Format' - string, 1x1
%                (deprecated since 2.6.0, use 'NumberFormat') The same
%                printf format under its old name. Giving both raises
%                conflictingOptions.
%                Default: "" (not given).
%
%   OUTPUT
%     (none) - the file is written as a side effect
%
%   ACCURACY AND LIMITATIONS
%     - Time is written as decimal MJD in a single double, as the
%       GROOPS convention requires. Around MJD 58849 consecutive
%       doubles are 0.63 microsecond apart, so a tag is written up to
%       0.31 microsecond off (measured 0.31 microsecond; 1.26
%       microsecond spacing from MJD 65536 on). That is adequate for
%       1 Hz Level-1B products but far from the LRI requirement of a
%       tag well below 1 ns: LRI-grade timing must not round-trip
%       through decimal MJD. The int64 "gpsns" format of readL1b
%       preserves the full time tag inside MATLAB.
%     - Data values are written with 'NumberFormat'; the default keeps full
%       double precision, a shorter format silently truncates.
%     - The version tag (20200123) matches real GROOPS files, and
%       gracefoReading.readGroopsInstrument, verified on five real ITSG
%       files, reads the export back. Whether a GROOPS installation reads
%       the export is NOT verified: real GROOPS files carry a type-name
%       comment, a column legend and a rule that this writer omits, and
%       write 1 as the second header integer where this writer writes the
%       column count (HANDOVER.md, open topic O-2). Check with your
%       GROOPS version before production use.
%     - NaN values are written as the platform's printf representation
%       of NaN; GROOPS may not accept them, so filter or fill gaps
%       before export.
%
%   ERRORS
%     gracefoReading:path:notAbsolute
%       fileName is a relative path (since 4.0.0)
%     gracefoReading:writeGroopsInstrument:sizeMismatch
%       number of rows of time and data differ, or a numeric time is
%       not [N x 2]
%     gracefoReading:writeGroopsInstrument:badTimeFormat
%       time is int64 GPS nanoseconds, or a datetime with a TimeZone
%     gracefoReading:writeGroopsInstrument:conflictingOptions
%       'NumberFormat' and its deprecated alias 'Format' both given
%     gracefoReading:writeGroopsInstrument:openFailed
%       the output file could not be opened for writing
%
%   EXAMPLE
%     % 1. export the three linear accelerations of one day
%     [t, acc, aux] = gracefoReading.readL1b(fullfile(pwd, 'ACT1B_2020-01-01_C_04.txt'));
%     gracefoReading.writeGroopsInstrument(fullfile(tempdir, 'act.txt'), t, acc(:,1:3));
%
%     % 2. typed record with compact formatting, then verify
%     gracefoReading.writeGroopsInstrument(fullfile(tempdir, 'act.txt'), t, acc(:,1:3), ...
%         'TypeCode', 3, 'NumberFormat', "%.9e");
%     [t2, d2, info] = gracefoReading.readGroopsInstrument(fullfile(tempdir, 'act.txt'));
%
%   See also gracefoReading.readGroopsInstrument, gracefoReading.readL1b
%
%   Toolbox:  gracefoReading v4.1.0
%   Created:  2026-08-01
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    fileName (1,1) string {gracefoReading.internal.mustBeAbsolutePath}
    time
    data (:,:) double
    options.TypeCode (1,1) double {mustBeInteger} = 0
    options.Version (1,1) double {mustBeInteger} = 20200123
    options.NumberFormat (1,1) string = ""  % "" = not given -> "%.16e"
    options.Format (1,1) string = ""        % deprecated alias of NumberFormat
end

% 'Format' said nothing about WHAT it formats; kept as an alias. "" is "not
% given" for both: an empty printf format is no meaningful value.
if options.Format ~= ""
    if options.NumberFormat ~= ""
        error('gracefoReading:writeGroopsInstrument:conflictingOptions', ...
            ['''NumberFormat'' and its deprecated alias ''Format'' were both ', ...
             'given; pass ''NumberFormat'' only.']);
    end
    options.NumberFormat = options.Format;
end
if options.NumberFormat == ""
    options.NumberFormat = "%.16e";
end

% Both were refused before, with sizeMismatch (int64 has one column) or a
% MATLAB error from mixing zoned and unzoned datetimes; named here.
if isa(time, 'int64') && size(time, 2) ~= 2
    error('gracefoReading:writeGroopsInstrument:badTimeFormat', ...
        ['time is int64 (TimeFormat "gpsns"); pass the [MJD, seconds-of-day] ', ...
         'pair (TimeFormat "mjd") or a datetime.']);
end
if isdatetime(time) && ~isempty(time.TimeZone)
    error('gracefoReading:writeGroopsInstrument:badTimeFormat', ...
        ['time is a datetime with TimeZone "%s"; GROOPS epochs are GPS time, ', ...
         'which has no time zone. Pass a datetime on the GPS scale without a ', ...
         'TimeZone (as readL1b returns it) or the [MJD, seconds-of-day] pair.'], ...
        time.TimeZone);
end

if isdatetime(time)
    mjdDec = 51544 + days(time(:) - datetime(2000,1,1,0,0,0));
else
    if size(time, 2) ~= 2
        error('gracefoReading:writeGroopsInstrument:sizeMismatch', ...
            'TIME must be [N x 2] (MJD, seconds of day) or datetime [N x 1].');
    end
    mjdDec = time(:,1) + time(:,2) / 86400;
end
n = numel(mjdDec);
if size(data, 1) ~= n
    error('gracefoReading:writeGroopsInstrument:sizeMismatch', ...
        'DATA has %d rows but TIME has %d records.', size(data,1), n);
end

% 'w' (not 'wt'): no platform newline translation, so output is always
% LF-terminated and byte-identical across Linux/Windows (reproducible
% checksums; GROOPS runs on Linux and expects plain LF).
fid = fopen(fileName, 'w');
if fid < 0
    error('gracefoReading:writeGroopsInstrument:openFailed', ...
        'Could not open %s for writing.', fileName);
end
cln = onCleanup(@() fclose(fid));

fprintf(fid, 'groops instrument version=%d\n', options.Version);
fprintf(fid, '%d %d\n', options.TypeCode, size(data, 2));
fprintf(fid, '%d\n', n);
lineFmt = ['%.15f', repmat([' ', char(options.NumberFormat)], 1, size(data, 2)), '\n'];
% one call for all records: fprintf cycles lineFmt through the columns of
% [mjdDec data].', record by record; byte-identical to a per-record loop
% and about four times faster for a day at 1 Hz (review P-001, 2026-12-03)
if n > 0
    fprintf(fid, lineFmt, [mjdDec, data].');
end
end
