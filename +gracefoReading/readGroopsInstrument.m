function [time, data, info] = readGroopsInstrument(fileName, varargin)
%READGROOPSINSTRUMENT  Read a GROOPS ASCII instrument file.
%
%   SYNTAX
%     [time, data, info] = gracefoReading.readGroopsInstrument(fileName)
%     [time, data, info] = gracefoReading.readGroopsInstrument(fileName, ...
%         Name, Value)
%
%   DESCRIPTION
%     Reads a GROOPS ASCII instrument file, plain or gzip-compressed, in
%     either of the two dialects in use:
%
%       - the one gracefoReading.writeGroopsInstrument emits: a version
%         line, a "<typeCode> <dataColumns>" header, a lone record count
%         and one record per line starting with the decimal MJD;
%       - the one real GROOPS installations emit, e.g. the TU Graz (ITSG)
%         orbit products: the same lines with '#' comment lines
%         interleaved, which carry the epoch type name and a column
%         legend ("Time [MJD]   data0: pos x [m]   data1: ..."). Comment
%         lines are separated from the header before it is parsed, the
%         legend names and units the columns, and where a legend exists
%         it - not the second header integer - fixes the column count.
%
%     It is the counterpart of the writer and serves two purposes:
%     roundtrip verification of the export, and reading GROOPS-produced
%     series back into MATLAB for comparison with Level-1B data.
%     gracefoReading.readItsgProduct builds on the same parser and adds
%     what the ITSG files do not carry (frame, padding columns).
%
%     The decimal-MJD time tag is recovered from the DIGITS of the
%     record line, not from the double that sscanf would return. The
%     integer and fractional parts are split at the decimal point and
%     converted with int64 arithmetic, so the epoch is exact to every
%     digit the file prints. Reading the same token through a double
%     loses the low digits: a double holds MJD 58849 to an ulp of 0.63
%     microseconds, and over 200 000 epochs of 2020-01-01 the double
%     path misplaced them by up to 314 ns while the digit path was
%     exact. That is why 'TimeFormat', "gpsns" is offered here at all -
%     it would otherwise return nine digits of which three are noise.
%
%   INPUT
%     fileName - string | char, 1x1
%                Path to a GROOPS ASCII instrument file, plain or
%                gzip-compressed (.gz), in either dialect.
%                Validation: an absolute path (since 4.0.0), or a
%                bare file name which() finds on the MATLAB path
%                (since 4.1.0); an absolute one must be a file.
%                Required, positional.
%
%     'TimeFormat' - string, 1x1
%                Representation of the TIME output, matching
%                gracefoReading.readL1b so the two readers hand off to
%                the same downstream code.
%                Options: "mjd" (integer MJD + seconds of day),
%                "datetime" (GPS time scale), "gpsns" (int64 GPS
%                nanoseconds past 2000-01-01 12:00:00).
%                Default: "mjd".
%
%   OUTPUT
%     time - double, [N x 2] | datetime, [N x 1] | int64, [N x 1]
%                Epochs according to 'TimeFormat': integer MJD and
%                seconds of day (default), datetime on the GPS time
%                scale, or int64 GPS nanoseconds. The MJD column and
%                the nanosecond count are both derived by integer
%                arithmetic from the printed digits.
%     data - double, [N x M]
%                Data columns; M equals info.dataColumns.
%     info - struct, 1x1
%                Header content, fields:
%                  version         double, version tag from the first line
%                  typeCode        double, first integer of the type
%                                  header (GROOPS epoch type code)
%                  typeName        char, epoch type name from the first
%                                  comment line that is not the legend or
%                                  a rule, e.g. 'ORBIT'; '' when none
%                  headerCount     double, the second integer of the type
%                                  header, raw. In the writer's dialect it
%                                  is the column count; the ITSG products
%                                  write 1 there whatever their columns
%                  dataColumns     double, number of data columns read:
%                                  the legend's entry count when the file
%                                  has a legend, otherwise headerCount
%                  numRecords      double, declared number of records
%                  columnNames     cell, [1 x C] column names from the
%                                  legend, e.g. 'pos x'; {} without one
%                  columnUnits     cell, [1 x C] units from the legend's
%                                  [..] brackets, '' where none; {}
%                                  without a legend
%                  timeColumnLabel char, the legend's text before data0,
%                                  e.g. 'Time [MJD]'; '' without a legend
%                  comments        cell, [H x 1] the raw '#' lines
%
%   ACCURACY AND LIMITATIONS
%     - Time is exact with respect to what the file prints. It is NOT
%       exact with respect to a series that went through the writer:
%       writeGroopsInstrument forms the decimal MJD as a double before
%       printing it, so a write-then-read roundtrip is limited to about
%       0.6 microseconds by the writer, not by this reader. Only a file
%       whose digits carry true sub-microsecond information delivers it.
%     - The nanosecond is the correctly rounded value of the first 18
%       fractional digits, formed in exact integer arithmetic. Digits
%       past the 18th (below 8.6e-14 s) are dropped; they can decide
%       the rounding only for a tag within 8.6e-5 ns of a half
%       nanosecond. Up to 2.4.0 the digits were cut at 15 BEFORE the
%       rounding, which could round the wrong way (0.559 ns instead of
%       0.441 ns from the file's value).
%     - Rounding to whole nanoseconds can reach a full day (a tag
%       within 0.5 ns of midnight). The carry into the MJD column is
%       applied, so seconds of day stays in [0, 86400).
%     - Every record line must hold the time and the declared data
%       columns; a line with more or fewer values raises countMismatch
%       naming the record, also when another line makes the total
%       right (up to 2.4.0 the rows were shifted without notice).
%     - Time tags must be plain fixed-point decimals. An exponential
%       tag such as 5.8849e4 raises badTimeToken rather than being read
%       through a double, because the digit path is what makes the
%       nanosecond output meaningful. A sign is accepted only as '+':
%       MJD is positive for every real epoch, and a negative tag would
%       need floor semantics the integer split does not implement.
%     - Time tags are validated before the declared column count, so a
%       malformed tag raises badTimeToken and not countMismatch. The
%       other order names the wrong cause: a tag like "58849.5.5" makes
%       sscanf return three values where two columns were declared, and
%       the reader would report a count error for a time problem.
%     - Only the ASCII instrument format is read; GROOPS binary files
%       are not supported.
%     - Declared record and column counts are enforced (the column
%       count as info.dataColumns defines it), which catches truncated
%       files, but the type code is not interpreted: the function does
%       not know what the columns mean beyond the legend's names. Consult
%       the GROOPS documentation of the type code in info.
%     - Both dialects are tested: the writer's by roundtrip, the real one
%       on the five ITSG products bundled in tests/data/realdata. Comment
%       lines are recognised by a leading '#' anywhere after the version
%       line; a dialect with another comment marker is not read.
%
%   ERRORS
%     gracefoReading:options:<kind>
%       an option is unknown (unknownName, with the nearest name), of the
%       wrong class, size or range (badType, badSize, badRange), not admitted
%       (notAllowed), or given with its deprecated alias (duplicateName);
%       every problem of a call in one error (since 6.0.0)
%     gracefoReading:path:notAbsolute
%       fileName is neither absolute nor a bare file name on the
%       MATLAB path (since 4.0.0; bare names since 4.1.0)
%     gracefoReading:readGroopsInstrument:badFormat
%       first line or header lines not in the expected convention
%     gracefoReading:readGroopsInstrument:countMismatch
%       declared record or column count does not match the data
%     gracefoReading:readGroopsInstrument:badTimeToken
%       a time tag is not a plain fixed-point decimal MJD
%
%   EXAMPLE
%     % 1. roundtrip check of the exporter
%     [t, acc] = gracefoReading.readL1b(fullfile(pwd, 'ACT1B_2020-01-01_C_04.txt'));
%     gracefoReading.writeGroopsInstrument(fullfile(tempdir, 'act.txt'), t, acc(:,1:3));
%     [t2, acc2, info] = gracefoReading.readGroopsInstrument(fullfile(tempdir, 'act.txt'));
%     fprintf('max |dt| = %.3g s\n', ...
%         max(abs((t2(:,1)-t(:,1))*86400 + t2(:,2)-t(:,2))));
%
%     % 2. real GROOPS output: an ITSG orbit, columns named by its legend
%     [tg, dg, info] = gracefoReading.readGroopsInstrument( ...
%         fullfile(pwd, 'GRACEFO-1_reducedDynamicOrbit_2020-01-01.txt'));
%     fprintf('%s: %s\n', info.typeName, strjoin(info.columnNames, ', '));
%
%     % 3. exact int64 nanoseconds, for a lossless handoff
%     tns = gracefoReading.readGroopsInstrument( ...
%         fullfile(pwd, 'GRACEFO-1_kinematicOrbit_2020-01-01.txt'), 'TimeFormat', 'gpsns');
%
%   See also gracefoReading.writeGroopsInstrument, gracefoReading.readL1b
%
%   Toolbox:  gracefoReading v6.0.3
%   Created:  2026-08-01
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    fileName (1,1) string {gracefoReading.internal.mustBeFilePath(fileName, "exist")}
end
arguments (Repeating)
    varargin
end
options = gracefoReading.internal.optionsEntry("readGroopsInstrument", string.empty, varargin);
fileName = gracefoReading.internal.resolveFilePath(fileName);   % a bare name on the path: its full path

[timeMjd, timeNs, data, info] = ...
    gracefoReading.internal.parseGroopsInstrument(fileName);

time = gracefoReading.internal.formatEpoch(timeMjd, timeNs, options.TimeFormat, 51544);
end
