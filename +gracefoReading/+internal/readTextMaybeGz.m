function txt = readTextMaybeGz(fileName)
%READTEXTMAYBEGZ  Read a text file, transparently handling gzip input.
%
%   SYNTAX
%     txt = gracefoReading.internal.readTextMaybeGz(fileName)
%
%   DESCRIPTION
%     Returns the full text content of a file as a char row vector.
%     A plain file is read with fileread. A file ending in ".gz" is
%     decompressed by gracefoReading.internal.gunzipToBytes (in memory
%     via the JVM when available, else through a temporary folder) and
%     its bytes are mapped one to one onto characters. Internal
%     function - its callers are gracefoReading.readEventList and
%     gracefoReading.internal.parseGroopsInstrument; readL1b reads
%     through gracefoReading.internal.readBytesMaybeGz instead.
%
%   INPUT
%     fileName - string | char, 1x1
%                Path to a plain-text or gzip-compressed text file.
%                Validation: mustBeFile. Required, positional.
%
%   OUTPUT
%     txt - char, [1 x C]
%                Complete file content, line endings preserved.
%
%   ACCURACY AND LIMITATIONS
%     - Decompression is gunzipToBytes'; its help records the Java
%       pass-by-value trap that rules out a byte-buffer read loop.
%     - Memory use is roughly the uncompressed size; a full day of
%       1 Hz ASCII data is a few tens of megabytes, which is
%       comfortable, but very large concatenated archives should be
%       read file by file.
%     - Only gzip is handled. Other containers (zip, bz2) must be
%       unpacked beforehand.
%     - Content is returned as char. A .gz file is interpreted as
%       8-bit text (one character per byte); a plain file goes through
%       fileread and its default encoding. The ASCII products contain
%       no multi-byte characters, so both give the same text.
%
%   ERRORS
%     (none of its own; propagates errors from gunzip or fileread)
%
%   EXAMPLE
%     % internal use only; called by gracefoReading.readEventList and
%     % gracefoReading.internal.parseGroopsInstrument:
%     txt = gracefoReading.internal.readTextMaybeGz('TN-01_SOE.txt');
%
%   See also gracefoReading.readEventList,
%            gracefoReading.internal.parseGroopsInstrument,
%            gracefoReading.internal.gunzipToBytes,
%            gracefoReading.internal.readBytesMaybeGz
%
%   Toolbox:  gracefoReading v5.0.1
%   Created:  2026-08-01
%   Updated:  2026-08-14
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    fileName (1,1) string {mustBeFile}
end

if ~endsWith(fileName, ".gz", 'IgnoreCase', true)
    txt = fileread(fileName);
    return
end

txt = char(gracefoReading.internal.gunzipToBytes(fileName));
end
