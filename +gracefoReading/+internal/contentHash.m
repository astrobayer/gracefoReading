function key = contentHash(varargin)
%CONTENTHASH  SHA-256 hex digest of the concatenated inputs.
%
%   SYNTAX
%     key = gracefoReading.internal.contentHash(txt1, txt2, ...)
%
%   DESCRIPTION
%     Returns the SHA-256 digest of all inputs, each preceded by its
%     length in bytes, so that the parts cannot run into each other.
%     readL1b uses it as the parse-cache key over file content,
%     toolbox version and the parse-relevant options, which makes the
%     key simultaneously a cache identifier and a provenance
%     fingerprint: identical keys mean identical parse inputs.
%     Internal function - the public interface is the 'CacheDir'
%     option of gracefoReading.readL1b.
%
%   INPUT
%     varargin - char | string, 1x1 each
%                Any number of text inputs, hashed in the order given,
%                each as an 8-byte length followed by its bytes; an
%                empty input contributes its zero length.
%                Required, positional.
%
%   OUTPUT
%     key - string, 1x1
%                64 lowercase hex characters, or "" when hashing is
%                unavailable, which callers treat as caching disabled.
%
%   ACCURACY AND LIMITATIONS
%     - Requires the JVM (java.security.MessageDigest). Under -nojvm
%       the function returns "" instead of raising, and readL1b then
%       parses normally after a cacheUnavailable warning.
%     - An input whose char codes are all below 256 (file content read
%       as bytes, ASCII options) is hashed as those bytes; any other
%       input as its UTF-8 encoding, so no two different texts share
%       bytes by saturation at 255.
%     - Each part is length-prefixed: ("ab","c") and ("a","bc") give
%       different digests. Up to 2.3.1 the parts were concatenated
%       bare, so a 'TimeVariable' and 'ColumnNames' pair could share a
%       key with another split of the same characters (review L-002,
%       2026-12-03); keys written by 2.3.1 differ from these anyway,
%       the version being part of the key.
%     - SHA-256 collisions are not a practical concern, but the digest
%       covers only what is passed in: options applied after parsing
%       are deliberately excluded from the key.
%
%   ERRORS
%     (none; failures are reported by returning "")
%
%   EXAMPLE
%     % internal use only; called by gracefoReading.readL1b:
%     rawText = char(gracefoReading.internal.readBytesMaybeGz("ACT1B_2020-01-01_C_04.txt"));
%     key = gracefoReading.internal.contentHash(rawText, ...
%         gracefoReading.version(), 'gps_time', '')
%     % length-prefixed parts: a different split gives a different key
%     isequal(gracefoReading.internal.contentHash('ab', 'c'), ...
%         gracefoReading.internal.contentHash('a', 'bc'))      % false
%
%   See also gracefoReading.readL1b
%
%   Toolbox:  gracefoReading v3.1.0
%   Created:  2026-08-01
%   Updated:  2026-12-04
%   Author:   Matthias Weigelt with support of Anthropic Claude

try
    md = java.security.MessageDigest.getInstance('SHA-256');
    for iPart = 1:numel(varargin)
        c = char(varargin{iPart});
        if all(c(:) < 256)
            bytes = uint8(c(:)');
        else
            bytes = unicode2native(c(:)', 'UTF-8');
        end
        md.update(typecast(typecast(uint64(numel(bytes)), 'uint8'), 'int8'));
        if ~isempty(bytes)
            md.update(typecast(bytes, 'int8'));
        end
    end
    key = string(sprintf('%02x', typecast(md.digest(), 'uint8')));
catch
    key = "";
end
end
