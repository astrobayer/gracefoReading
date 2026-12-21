function [eventRows, aux] = readEventList(fileName, varargin)
%READEVENTLIST  Read an official GRACE/GRACE-FO event list (TN-01, TN-01a).
%
%   SYNTAX
%     eventRows = gracefoReading.readEventList(fileName)
%     eventRows = gracefoReading.readEventList(fileName, Name, Value)
%     [eventRows, aux] = gracefoReading.readEventList(___)
%
%   DESCRIPTION
%     Reads the two official event lists the project publishes beside
%     the Level-1 data and returns one table row per event, with the
%     provenance of every row (G-05, issue #20):
%
%       TN-01  "sequence of events", machine-readable. Each line is
%              <epoch> <satellite> <key> <count> <count values>
%              <free text>, where epoch is GPS seconds past
%              2000-01-01 12:00 and a leading "x" disables the line.
%              The manoeuvres are the rows whose key is MANV.
%       TN-01a "spacecraft events", written by the operators. Entries
%              are grouped under a YYYY-MM-DD date; an entry starts at
%              the indentation of the date field and wrapped text is
%              indented deeper.
%
%     **This function reads; it does not interpret.** The values of a
%     TN-01 row are returned as the numbers the file gives, under the
%     key the file gives, and a TN-01a entry is returned as its date
%     and its text. Nothing is inferred that the list does not state -
%     turning these rows into mask layers and calibration windows is
%     the business of the preprocessing chain, which knows what it
%     wants them for. That division is why the text and the line
%     number travel with every row.
%
%   INPUT
%     fileName - string | char, 1x1
%                Path to TN-01_SOE.txt, TN-01a_SCE.txt, or a copy of
%                either. Plain or gzip-compressed.
%                Validation: an absolute path (since 4.0.0), or a
%                bare file name which() finds on the MATLAB path
%                (since 4.1.0); an absolute one must be a file.
%                Required, positional.
%
%     'ListType' - string, 1x1
%                Which list this is (since 2.6.0; replaces 'Format').
%                Options: "auto" | "soe" | "sce". "auto" decides from
%                the content: a file whose first data line parses as
%                the TN-01 grammar is an SOE, one led by YYYY-MM-DD
%                entries is an SCE.
%                Default: "auto".
%
%     'Format' - string, 1x1
%                (deprecated since 2.6.0, use 'ListType') The same
%                choice under its old name. Giving both raises
%                gracefoReading:options:duplicateName.
%                Options: "auto" | "soe" | "sce".
%                Default: "" (not given).
%
%     'Satellite' - string, 1x1
%                Keep only rows whose satellite token matches, case
%                insensitively ("gracec" keeps the GRACEC rows).
%                Options: any token the file uses, e.g. "GRACEC",
%                "GRACED"; "" keeps everything. Only TN-01 rows carry
%                a satellite token, so a non-empty value removes every
%                TN-01a row. GRACE-FO 1 = C (L1B file names) =
%                GRACEFO-1 (ITSG) = GRACEC (TN-01); GRACE-FO 2 = D =
%                GRACEFO-2 = GRACED. A value that keeps no row returns
%                an empty table with the noEventsForSatellite warning
%                (since 2.6.0).
%                Default: "" (no filter).
%
%     'TimeFormat' - string, 1x1
%                Representation of the time column.
%                Options: "mjd" (an [N x 2] integer MJD and seconds of
%                day) | "datetime" ([N x 1] datetime on the GPS scale) |
%                "gpsns" ([N x 1] int64 GPS nanoseconds past 2000-01-01
%                12:00:00, as the other readers; since 6.0.0).
%                Default: "mjd".
%
%   OUTPUT
%     eventRows - table, [N x 8]
%                One row per event, in file order; N = rows kept.
%                Variables:
%                  time       double [N x 2], datetime or int64 [N x 1]
%                  satellite  string, "" for a TN-01a entry
%                  key        string, the TN-01 key, "" for TN-01a
%                  values     cell, the TN-01 numeric values as a row
%                             vector, {} for TN-01a
%                  text       string, the free text of the row
%                  disabled   logical, true for a TN-01 line commented
%                             out with a leading "x"
%                  dayOnly    logical, true when the file gave a DATE
%                             and no time of day, which is every
%                             TN-01a row. Such a time is the start of
%                             that day and must not be read as an
%                             instant.
%                  line       double, line number in the source file
%     aux - struct, 1x1
%                fileName, format ("soe" | "sce"), numRows, numDisabled,
%                numUnparsable, unparsableLines (double [U x 1]),
%                headerComments (string [H x 1], the leading "#" lines)
%                and timeSystem. timeSystem is the string "GPS" for an
%                SOE, whose epochs are GPS seconds, and "date" for an
%                SCE, whose dates carry no time scale at all. It is a
%                string here, where readL1b and readItsgProduct return
%                the char 'GPS'; compare with == or strcmp, not isequal.
%
%   ACCURACY AND LIMITATIONS
%     - **TN-01a is prose.** Its entries are a human log; only the date
%       and the entry text are structured, and this function returns
%       exactly those. Extracting a manoeuvre window from a sentence
%       like "performed a calibration maneuver from 06:19:26 to
%       06:21:33 (2.0 cm/sec)" is pattern-matching over free text
%       written by different operators over years, and is deliberately
%       NOT done here.
%     - Where a TN-01a entry ends and the next begins is decided by
%       indentation: a line indented as far as the date field starts an
%       entry, a deeper one continues it. That is the file's own
%       convention, stated in its header, and it is the only rule
%       available; a misaligned line would be joined to its
%       predecessor. The line number of every row is returned so a
%       caller can check.
%     - A TN-01 epoch of 0 is what the file uses for an initial default
%       rather than a real event. It converts to 2000-01-01 12:00 GPS
%       like any other zero and is NOT filtered out, because which
%       defaults matter is the caller's decision.
%     - TN-01 epochs are GPS seconds past the same epoch the L1B
%       products use, so they need no leap-second handling. The whole
%       and fractional seconds are read from the token's digits apart,
%       so the time column is within 7.3e-12 s of the file's epoch (as
%       readL1b, LRI precision). A double of the whole tag would be up
%       to 6e-8 s off; 45 ns on a real manoeuvre line up to 2.3.1/2.4.0.
%       Only a tag in exponent form is read through the double.
%     - A TN-01a date that is no calendar date (2018-02-30, month 13)
%       is reported in aux.unparsableLines with the entries under it,
%       not shifted into the next month by the date formula. TN-01a
%       dates are calendar dates as the operators wrote them; no time
%       scale is stated in the file and none is assumed here.
%     - A TN-01 line whose value count does not match its declared
%       count, or whose values are not numeric, is not guessed at: it
%       is left out and its line number is reported in
%       aux.unparsableLines.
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
%     gracefoReading:readEventList:formatNotRecognised
%       'ListType' is "auto" and the content matches neither list
%     gracefoReading:readEventList:noEvents
%       the file holds no parsable event at all
%
%   WARNINGS
%     gracefoReading:readEventList:unparsableLines
%       at least one line matched neither grammar and was skipped
%     gracefoReading:readEventList:noEventsForSatellite
%       'Satellite' keeps no row of a file that holds events; the
%       message names the satellite tokens present
%
%   EXAMPLE
%     % 1. every manoeuvre of GRACE-C, as datetimes
%     ev = gracefoReading.readEventList(fullfile(pwd, 'TN-01_SOE.txt'), ...
%         'Satellite', "GRACEC", 'TimeFormat', "datetime");
%     manv = ev(ev.key == "MANV", :);
%     fprintf('%d manoeuvre(s), first %s\n', height(manv), string(manv.time(1)));
%
%     % 2. the operators' log for one day (MJD 58262 = 2018-05-24)
%     sce = gracefoReading.readEventList(fullfile(pwd, 'TN-01a_SCE.txt'));
%     onDay = sce(sce.time(:,1) == 58262, :);
%     disp(onDay.text);
%
%     % 3. what the reader could not parse
%     [~, a] = gracefoReading.readEventList(fullfile(pwd, 'TN-01_SOE.txt'));
%     fprintf('%d event row(s) read, %d line(s) unparsable\n', ...
%         a.numRows, a.numUnparsable);
%
%   See also gracefoReading.readL1b, gracefoReading.findGaps,
%            gracefoReading.decodeQualFlags
%
%   Toolbox:  gracefoReading v6.1.0
%   Created:  2026-09-22
%   Updated:  2026-12-11
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    fileName (1,1) string {gracefoReading.internal.mustBeFilePath(fileName, "exist")}
    % "" = not given, so that giving both names can be detected
end
arguments (Repeating)
    varargin
end
options = gracefoReading.internal.optionsEntry("readEventList", string.empty, varargin);
fileName = gracefoReading.internal.resolveFilePath(fileName);   % a bare name on the path: its full path

% 'Format' (deprecated since 2.6.0; it names which LIST this is) is an alias in the
% schema: the engine maps it, warns, and refuses it together with ListType (duplicateName)

txt = gracefoReading.internal.readTextMaybeGz(fileName);
fileLines = splitlines(string(txt));

isComment = startsWith(strtrim(fileLines), "#");
headerComments = fileLines(isComment);

fmt = options.ListType;
if fmt == "auto"
    fmt = localDetectFormat(fileLines, isComment, fileName);
end

if fmt == "soe"
    [tbl, unparsable] = localParseSoe(fileLines, isComment);
    timeSystem = "GPS";
else
    [tbl, unparsable] = localParseSce(fileLines, isComment);
    timeSystem = "date";
end

if ~isempty(unparsable)
    warning('gracefoReading:readEventList:unparsableLines', ...
        ['%d line(s) of %s matched neither the declared value count nor a ', ...
         'date entry and were skipped: line(s) %s.'], ...
        numel(unparsable), fileName, ...
        strjoin(string(unparsable(1:min(10, numel(unparsable))))', ', '));
end

if isempty(tbl)
    error('gracefoReading:readEventList:noEvents', ...
        'No parsable event found in %s (read as format "%s").', fileName, fmt);
end

if strlength(options.Satellite) > 0
    present = unique(tbl.satellite(tbl.satellite ~= ""));
    keep = strcmpi(tbl.satellite, options.Satellite);
    tbl = tbl(keep, :);
    % noEvents above guards the file, not the filter: a token the file does
    % not use returned an empty table without a word (up to 2.5.2)
    if height(tbl) == 0
        if isempty(present)
            presentText = "none (a TN-01a list carries no satellite token)";
        else
            presentText = strjoin(present', ", ");
        end
        warning('gracefoReading:readEventList:noEventsForSatellite', ...
            ['No row of %s has the satellite token "%s" (compared case ', ...
             'insensitively); the result is empty. Tokens present: %s.'], ...
            fileName, options.Satellite, presentText);
    end
end

if options.TimeFormat == "datetime"
    % One renderer for the datetime epoch, shared with readL1b, and the
    % epoch integer comes from the same place the conversion does rather
    % than being written out again here.
    [~, ~, mjdEpoch] = gracefoReading.internal.gpsSecondsToMjd(0, 0);
    tbl.time = gracefoReading.internal.formatEpoch(tbl.time, ...
        zeros(height(tbl), 1, 'int64'), "datetime", mjdEpoch);
elseif options.TimeFormat == "gpsns"
    % The int64 count of the other readers, formed by integer arithmetic from the
    % integer MJD and the seconds of day rounded to the nanosecond (since 6.0.0).
    tbl.time = gracefoReading.internal.formatEpoch(tbl.time, localGpsNs(tbl.time), ...
        "gpsns", 51544);
end
eventRows = tbl;

aux = struct();
aux.fileName = fileName;
aux.format = fmt;
aux.numRows = height(eventRows);
aux.numDisabled = sum(eventRows.disabled);
aux.numUnparsable = numel(unparsable);
aux.unparsableLines = unparsable(:);
aux.headerComments = headerComments(:);
aux.timeSystem = timeSystem;
end

% ========================================================================
function fmt = localDetectFormat(fileLines, isComment, fileName)
% Decided from the content, never from the file name: a copy renamed by
% a fetch script must still read correctly.
body = strtrim(fileLines(~isComment & strlength(strtrim(fileLines)) > 0));
if isempty(body)
    error('gracefoReading:readEventList:formatNotRecognised', ...
        '%s holds no content outside its comment lines.', fileName);
end
nDate = sum(~cellfun('isempty', regexp(cellstr(body), '^\d{4}-\d{2}-\d{2}\s', 'once')));
nSoe = sum(~cellfun('isempty', regexp(cellstr(body), ...
    '^(x\s+)?[-\d.]+\s+\S+\s+\S+\s+\d+\s', 'once')));
if nSoe >= nDate && nSoe > 0
    fmt = "soe";
elseif nDate > 0
    fmt = "sce";
else
    error('gracefoReading:readEventList:formatNotRecognised', ...
        ['%s matches neither the TN-01 grammar (epoch satellite key count ', ...
         'values) nor the TN-01a one (YYYY-MM-DD entries). Name the list ', ...
         'with the ''ListType'' option if it is one of them.'], fileName);
end
end

% ========================================================================
function [tbl, unparsable] = localParseSoe(fileLines, isComment)
n = numel(fileLines);
time = zeros(n, 2); sat = strings(n, 1); key = strings(n, 1);
vals = cell(n, 1); txt = strings(n, 1);
disabled = false(n, 1); lineNo = zeros(n, 1);
unparsable = zeros(0, 1);
m = 0;

for i = 1:n
    if isComment(i), continue; end
    s = strtrim(fileLines(i));
    if strlength(s) == 0, continue; end

    % a leading "x" comments the line out; the row is kept and marked
    isOff = false;
    if ~isempty(regexp(char(s), '^x\s', 'once'))
        isOff = true;
        s = strtrim(extractAfter(s, 1));
    end

    tok = split(strtrim(s));
    tok = tok(strlength(tok) > 0);
    if numel(tok) < 4
        unparsable(end+1, 1) = i; %#ok<AGROW>
        continue
    end
    epoch = str2double(tok(1));
    nValues = str2double(tok(4));
    if isnan(epoch) || isnan(nValues) || nValues < 0 || ...
            mod(nValues, 1) ~= 0 || numel(tok) < 4 + nValues
        unparsable(end+1, 1) = i; %#ok<AGROW>
        continue
    end
    v = str2double(tok(5:4+nValues))';
    if any(isnan(v)) && nValues > 0
        unparsable(end+1, 1) = i; %#ok<AGROW>
        continue
    end

    m = m + 1;
    [intSec, fracSec] = localSplitEpoch(tok(1), epoch);
    mjd = gracefoReading.internal.gpsSecondsToMjd(intSec, fracSec);
    time(m, :) = mjd;
    sat(m) = upper(tok(2));
    key(m) = tok(3);
    vals{m} = v;
    txt(m) = strtrim(strjoin(tok(5+nValues:end), " "));
    disabled(m) = isOff;
    lineNo(m) = i;
end

tbl = localTable(time(1:m,:), sat(1:m), key(1:m), vals(1:m), txt(1:m), ...
    disabled(1:m), false(m, 1), lineNo(1:m));
end

% ========================================================================
function ns = localGpsNs(time)
% GPS nanoseconds past 2000-01-01 12:00:00 (MJD 51544.5) from [integer MJD, seconds of day]:
% whole days and the half day in int64, the seconds of day rounded to the nanosecond
% (a double below 86400 resolves 1.5e-11 s, so a whole-nanosecond epoch is exact).
ns = (int64(time(:, 1)) - int64(51544)) * int64(86400e9) - int64(43200e9) ...
    + int64(round(time(:, 2) * 1e9));
end

% ========================================================================
function [tbl, unparsable] = localParseSce(fileLines, isComment)
% Entries are grouped under a date. A line indented as far as the date
% field starts an entry; a deeper one continues the entry before it.
n = numel(fileLines);
% TN-01a layout (its header: "Each day entry starts with date in YYYY-MM-DD
% format"): entry text begins after "YYYY-MM-DD ", and wrapped lines are
% indented beyond it. A line indented no further than that starts an entry.
entryIndent = strlength("YYYY-MM-DD ");
time = zeros(n, 2); txt = strings(n, 1); lineNo = zeros(n, 1);
unparsable = zeros(0, 1);
m = 0;
curMjd = [];

for i = 1:n
    if isComment(i), continue; end
    raw = fileLines(i);
    if strlength(strtrim(raw)) == 0, continue; end

    tokDate = regexp(char(raw), '^(\d{4})-(\d{2})-(\d{2})\s+(.*)$', ...
        'tokens', 'once');
    if ~isempty(tokDate)
        y = str2double(tokDate{1}); mo = str2double(tokDate{2});
        d = str2double(tokDate{3});
        if ~localIsCalendarDate(y, mo, d)
            % 2018-02-30 would become 2018-03-02 by the civil formula
            unparsable(end+1, 1) = i; %#ok<AGROW>
            curMjd = [];
            continue
        end
        curMjd = [localDateToMjd(y, mo, d), 0];
        m = m + 1;
        time(m, :) = curMjd;
        txt(m) = strtrim(string(tokDate{4}));
        lineNo(m) = i;
        continue
    end

    if isempty(curMjd)
        unparsable(end+1, 1) = i; %#ok<AGROW>
        continue
    end

    indent = strlength(raw) - strlength(strip(raw, 'left'));
    if indent <= entryIndent
        m = m + 1;
        time(m, :) = curMjd;
        txt(m) = strtrim(raw);
        lineNo(m) = i;
    else
        txt(m) = strtrim(txt(m) + " " + strtrim(raw));
    end
end

sat = strings(m, 1); key = strings(m, 1);
vals = repmat({[]}, m, 1);
tbl = localTable(time(1:m,:), sat, key, vals, txt(1:m), ...
    false(m, 1), true(m, 1), lineNo(1:m));
end

% ========================================================================
function [intSec, fracSec] = localSplitEpoch(token, epoch)
% Whole and fractional seconds from the token's own digits. A double of the
% whole tag (~5.8e8 s, spacing 1.2e-7 s) would put the event up to 60 ns
% off (45 ns on a real TN-01 manoeuvre line): the fraction is read alone.
token = strtrim(string(token));
if ~matches(token, digitsPattern + optionalPattern("." + optionalPattern(digitsPattern)))
    % exponent or signed form: no digits to split, read through the double
    intSec = floor(epoch);
    fracSec = epoch - intSec;
    return
end
intSec = str2double(extractBefore(token + ".", "."));
fracDigits = extractAfter(token + ".", ".");
fracDigits = erase(fracDigits, ".");
fracSec = 0;
if strlength(fracDigits) > 0
    fracSec = str2double("0." + fracDigits);
end
end

% ========================================================================
function ok = localIsCalendarDate(y, mo, d)
% True for a real calendar date (no 2018-02-30, no month 13).
ok = mo >= 1 && mo <= 12 && d >= 1;
if ok
    dim = [31 28 31 30 31 30 31 31 30 31 30 31];
    if mod(y, 4) == 0 && (mod(y, 100) ~= 0 || mod(y, 400) == 0)
        dim(2) = 29;
    end
    ok = d <= dim(mo);
end
end

% ========================================================================
function mjd = localDateToMjd(y, mo, d)
% Calendar date to integer MJD. The year is counted from 1 March (a = 1
% for January and February), so the leap day falls last and the days before
% month mm follow as floor((153*mm + 2)/5); the Gregorian leap rule enters
% through the yy/4, yy/100 and yy/400 terms. That gives the Julian Day
% Number of the date at noon, and MJD = JDN - 2400001.
a = floor((14 - mo) / 12);
yy = y + 4800 - a;
mm = mo + 12 * a - 3;
jdn = d + floor((153 * mm + 2) / 5) + 365 * yy + floor(yy / 4) ...
      - floor(yy / 100) + floor(yy / 400) - 32045;
mjd = jdn - 2400001;
end

% ========================================================================
function tbl = localTable(time, sat, key, vals, txt, disabled, dayOnly, lineNo)
tbl = table(time, sat, key, vals, txt, disabled, dayOnly, lineNo, ...
    'VariableNames', {'time','satellite','key','values','text', ...
                      'disabled','dayOnly','line'});
end
