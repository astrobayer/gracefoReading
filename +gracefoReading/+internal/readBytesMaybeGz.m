function bytes = readBytesMaybeGz(fileName)
%READBYTESMAYBEGZ  Read a file as raw bytes, transparently un-gzipping.
%
%   SYNTAX
%     bytes = gracefoReading.internal.readBytesMaybeGz(fileName)
%
%   DESCRIPTION
%     Byte-exact counterpart of readTextMaybeGz. gracefoReading.readL1b
%     reads EVERY input through it - GRACE-FO ASCII, classic ASCII and
%     classic binary alike - and converts to text with char() itself,
%     because the classic binary products carry BINARY records after
%     an ASCII header and the variant is only known once the header
%     has been read.
%
%     Those files cannot go through a text reader. fileread returns
%     char, and a char read applies the file encoding: an arbitrary
%     byte sequence is not valid UTF-8, so bytes would be replaced or
%     merged and the record structure destroyed - silently, because
%     the ASCII header would still look perfectly readable. This
%     function opens the stream in binary mode and reads '*uint8', so
%     what comes back is what is on disk whatever the encoding
%     setting. Internal function - the public interface is
%     gracefoReading.readL1b.
%
%   INPUT
%     fileName - string | char, 1x1
%                Path of the file, plain or gzip-compressed (".gz").
%                Validation: mustBeFile. Required, positional.
%
%   OUTPUT
%     bytes - uint8, [1 x B]
%                Every byte of the (decompressed) file, in order;
%                B = decompressed size. Empty for an empty file.
%
%   ACCURACY AND LIMITATIONS
%     - The whole file is held in memory. A classic daily product is a
%       few megabytes, so this is not a constraint here; a caller
%       reading a mission of days should read one file at a time.
%     - Gzip is decompressed by gracefoReading.internal.gunzipToBytes,
%       in memory via Java when available, else through a temporary
%       file; its help records why IOUtils.toByteArray is used rather
%       than a read loop.
%     - No encoding is applied, deliberately. Callers that want text
%       convert with char() themselves.
%
%   EXAMPLE
%     % internal use only; called by gracefoReading.readL1b for every
%     % input file:
%     b = gracefoReading.internal.readBytesMaybeGz('ACC1B_2008-01-01_A_02.dat');
%
%   See also gracefoReading.readL1b,
%            gracefoReading.internal.readTextMaybeGz,
%            gracefoReading.internal.gunzipToBytes,
%            gracefoReading.internal.parseClassicBinary
%
%   Toolbox:  gracefoReading v3.1.0
%   Created:  2026-09-22
%   Updated:  2026-09-22
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    fileName (1,1) string {mustBeFile}
end

if ~endsWith(fileName, ".gz", 'IgnoreCase', true)
    fid = fopen(fileName, 'r');
    if fid < 0
        error('gracefoReading:readL1b:fileUnreadable', ...
            'Could not open %s for reading.', fileName);
    end
    closeFile = onCleanup(@() fclose(fid));
    bytes = reshape(fread(fid, inf, '*uint8'), 1, []);
    return
end

bytes = gracefoReading.internal.gunzipToBytes(fileName);
end
