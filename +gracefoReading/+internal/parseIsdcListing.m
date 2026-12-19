function entries = parseIsdcListing(html)
%PARSEISDCLISTING  Entries of an Apache directory index page (ISDC, TU Graz).
%
%   SYNTAX
%     entries = gracefoReading.internal.parseIsdcListing(html)
%
%   DESCRIPTION
%     Reads the "Index of ..." page that https://isdc-data.gfz.de/
%     serves for a folder (Apache mod_autoindex, <pre> layout), or that
%     https://ftp.tugraz.at/ serves (the same module, <table> layout;
%     since 3.1.0, for gracefoReading.downloadItsg), and
%     returns one row per file or sub-folder: the name, the time of
%     last modification and the size as the page prints it. The sort
%     links of the header ("?C=N;O=D") and the parent-folder link are
%     not entries.
%
%     The page prints the time in the server's local time, Europe/Berlin
%     (measured 2026-12-02: the listing's "2026-01-20 18:42" of
%     gracefo_1B_2026-01-01_RL04.ascii.LRI.tgz is the HTTP header's
%     "Last-Modified: Tue, 20 Jan 2026 17:42:31 GMT", and
%     "2026-07-22 18:14" of a summer file is "16:14:58 GMT"). It is
%     returned in UTC. The TU Graz server prints Europe/Vienna local
%     time, which follows the same rules (measured 2026-12-05: listing
%     "2026-07-21 12:25" is "10:25:12 GMT", "2026-12-03 13:39" is
%     "12:39:23 GMT"), so one conversion serves both servers.
%
%     The size is printed rounded (Apache apr_strfsize): below 973 bytes
%     the exact number, otherwise in K, M, G or T (powers of 1024) with
%     one decimal below 9.95 and none above. sizeBytes is the printed
%     value times its unit and sizeTolerance the largest distance an
%     exact size can have from it (0 for an exact byte count, 0.6 of
%     the last printed digit otherwise). Measured on 24 files of
%     2018, 2020 and 2026: the exact Content-Length lay within half a
%     digit of the printed value in every case (e.g. 3637 bytes as
%     "3.6K", 143110804 as "136M", 6160393 as "5.9M").
%     Internal function - the public interfaces are
%     gracefoReading.downloadL1a, gracefoReading.downloadL1b and
%     gracefoReading.downloadItsg.
%
%   INPUT
%     html - string | char, 1x1
%                The page as text. Required, positional.
%
%   OUTPUT
%     entries - table, [E x 6]
%                One row per entry, in page order, variables:
%                  name           string, file or folder name (a folder
%                                 without its trailing "/")
%                  isFolder       logical, true for a sub-folder
%                  modified       datetime, UTC, minute resolution
%                  sizeText       string, the size as printed ("-" for
%                                 a folder)
%                  sizeBytes      double, nominal size in bytes (NaN
%                                 for a folder)
%                  sizeTolerance  double, bytes (NaN for a folder)
%
%   ACCURACY AND LIMITATIONS
%     - Minute resolution: the page does not print seconds.
%     - In the hour that the clocks go back (last Sunday of October,
%       02:00-03:00 Berlin) a printed time is ambiguous; MATLAB takes
%       one of the two instants, so such a time can be off by one hour.
%     - Only the <pre> layout (ISDC) and the <table> layout (TU Graz)
%       of mod_autoindex are read, as the servers send them without
%       "?F=..." (the <table> layout since 3.1.0); a page in another layout,
%       or with another date or size format, yields fewer entries than
%       it links. isdcDownload compares the two and raises
%       unparsableListing (since 2.5.0; before, such a page read as an
%       empty folder and the download reported nothing to fetch).
%
%   EXAMPLE
%     % internal use only; called by gracefoReading.internal.isdcDownload:
%     html = sprintf(['<pre><a href="?C=N;O=D">Name</a>\n', ...
%         '<a href="old/">old/</a>  2026-07-22 18:14    -\n', ...
%         '<a href="x.LRI.tgz">x.LRI.tgz</a>  2026-01-20 18:42  3.6K\n</pre>']);
%     e = gracefoReading.internal.parseIsdcListing(html)
%     % 2 rows: folder "old"; "x.LRI.tgz", 17:42 UTC, 3686.4 +- 61.44 bytes
%
%   See also gracefoReading.downloadL1a, gracefoReading.downloadL1b,
%            gracefoReading.downloadItsg
%
%   Toolbox:  gracefoReading v6.0.3
%   Created:  2026-12-02
%   Updated:  2026-12-05
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    html {mustBeTextScalar}
end

html = string(html);
% Between the link and the date, and between the date and the size, the
% <pre> layout has blanks, the <table> layout cell boundaries; a row's
% end (</tr>) is not allowed in between, so a match never spans two rows.
gap = '(?:\s|</td>|<td[^>]*>)+';
expr = ['<a href="(?<href>[^"]+)">[^<]*</a>', gap, ...
    '(?<time>\d{4}-\d{2}-\d{2} \d{2}:\d{2})', gap, '(?<size>[^\s<]+)'];
tok = regexp(html, expr, 'names');

n = numel(tok);
name = strings(n, 1);
isFolder = false(n, 1);
sizeText = strings(n, 1);
sizeBytes = NaN(n, 1);
sizeTolerance = NaN(n, 1);
timeText = strings(n, 1);
keep = true(n, 1);
for k = 1:n
    href = string(tok(k).href);
    if contains(href, "?")
        keep(k) = false;
        continue
    end
    isFolder(k) = endsWith(href, "/");
    parts = split(strip(href, 'right', '/'), "/");
    name(k) = localUnescape(parts(end));
    timeText(k) = tok(k).time;
    sizeText(k) = tok(k).size;
    if ~isFolder(k)
        [sizeBytes(k), sizeTolerance(k)] = localSize(sizeText(k));
    end
end

modified = datetime(timeText(keep), 'InputFormat', 'yyyy-MM-dd HH:mm', ...
    'TimeZone', 'Europe/Berlin');
modified.TimeZone = 'UTC';
entries = table(name(keep), isFolder(keep), modified, sizeText(keep), ...
    sizeBytes(keep), sizeTolerance(keep), 'VariableNames', ...
    ["name", "isFolder", "modified", "sizeText", "sizeBytes", "sizeTolerance"]);
end

% ========================================================================
function [bytes, tol] = localSize(txt)
% Apache apr_strfsize: "118", "3.6K", "136M", "1.2G".
m = regexp(txt, '^(?<v>\d+(\.\d+)?)(?<u>[KMGT]?)$', 'names', 'once');
if isempty(m)
    bytes = NaN;
    tol = NaN;
    return
end
v = str2double(m.v);
u = char(m.u);
if isempty(u)
    unit = 1;
else
    unit = 1024 ^ strfind('KMGT', u);
end
bytes = v * unit;
if isempty(u)
    tol = 0;
elseif contains(string(m.v), ".")
    tol = 0.06 * unit;
else
    tol = 0.6 * unit;
end
end

function s = localUnescape(s)
% %20 and friends in an href.
s = string(localPercentDecode(char(s)));
end

function out = localPercentDecode(in)
% Percent-decoding without the network toolbox.
out = in;
[tok, starts] = regexp(in, '%([0-9A-Fa-f]{2})', 'tokens', 'start');
for k = numel(starts):-1:1
    out = [out(1:starts(k)-1), char(hex2dec(tok{k}{1})), out(starts(k)+3:end)];
end
end
