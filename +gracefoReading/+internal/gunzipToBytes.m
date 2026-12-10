function bytes = gunzipToBytes(fileName)
%GUNZIPTOBYTES  Decompress a gzip file into memory as raw bytes.
%
%   SYNTAX
%     bytes = gracefoReading.internal.gunzipToBytes(fileName)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for gzip decompression in this toolbox,
%     shared by readBytesMaybeGz and readTextMaybeGz. The file is
%     decompressed in memory through the JVM's GZIPInputStream; if that
%     fails, or yields nothing, MATLAB's gunzip writes it to a
%     temporary folder, the bytes are read from there and the folder is
%     removed again. Internal function - the public interface is
%     gracefoReading.readL1b, which accepts .gz paths directly.
%
%   INPUT
%     fileName - string | char, 1x1
%                Path of a gzip-compressed file. Its existence is
%                checked by the callers.
%                Required, positional.
%
%   OUTPUT
%     bytes - uint8, [1 x B]
%                Every byte of the decompressed content, in order;
%                B = decompressed size.
%
%   ACCURACY AND LIMITATIONS
%     - The in-memory path reads the whole stream at once via
%       org.apache.commons.io.IOUtils.toByteArray. A byte-buffer read
%       loop (gzs.read(jbuf, ...)) must NOT be used from MATLAB: Java
%       primitive arrays are passed by value, so the out-parameter fills
%       a copy and the MATLAB side silently keeps its zeros. That defect
%       once produced zero-filled text, found by unit test.
%     - The Java path returns int8, which is reinterpreted as uint8
%       without change of any bit.
%     - No encoding is applied; callers that want text convert with
%       char() themselves.
%     - Memory use is roughly the uncompressed size.
%     - Only gzip is handled; zip and bz2 must be unpacked beforehand.
%
%   ERRORS
%     (none of its own; propagates errors from gunzip and fopen)
%
%   EXAMPLE
%     % internal use only; called by readBytesMaybeGz and readTextMaybeGz
%     % for a path ending in .gz:
%     gz = gzip('ACT1B_2020-01-01_C_04.txt', tempname);   % make a .gz copy
%     b = gracefoReading.internal.gunzipToBytes(gz{1});
%     isequal(b, fileread('ACT1B_2020-01-01_C_04.txt') + 0)  % true for ASCII
%
%   See also gracefoReading.internal.readBytesMaybeGz,
%            gracefoReading.internal.readTextMaybeGz
%
%   Toolbox:  gracefoReading v3.1.1
%   Created:  2026-12-03
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

% In-memory decompression via Java, no temporary files. IOUtils performs
% the whole read inside Java and returns the finished array, avoiding the
% out-parameter pattern described above.
try
    fis = java.io.FileInputStream(char(fileName));
    clnF = onCleanup(@() fis.close());
    gzs = java.util.zip.GZIPInputStream(fis);
    jb = org.apache.commons.io.IOUtils.toByteArray(gzs);   % int8 vector
    gzs.close();
    if ~isempty(jb)
        bytes = reshape(typecast(int8(jb), 'uint8'), 1, []);
        return
    end
catch
    % fall through to gunzip
end

outDir = tempname; mkdir(outDir);
cleanupTmp = onCleanup(@() rmdir(outDir, 's'));
unzipped = gunzip(fileName, outDir);
fid = fopen(unzipped{1}, 'r');
closeTmp = onCleanup(@() fclose(fid));
bytes = reshape(fread(fid, inf, '*uint8'), 1, []);
end
