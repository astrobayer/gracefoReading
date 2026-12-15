function [bits, report] = decodeQualFlags(aux, flagName)
%DECODEQUALFLAGS  Decode a bit-string flag column using the file's own header.
%
%   SYNTAX
%     [bits, report] = gracefoReading.decodeQualFlags(aux)
%     [bits, report] = gracefoReading.decodeQualFlags(aux, flagName)
%
%   DESCRIPTION
%     Decodes a bit-string flag column of a previously read Level-1B
%     product into a logical matrix and summarises how often each bit
%     is set. The bit meanings are taken from the flag_meanings
%     attribute in aux.variableAttributes: for GRACE-FO parsed out of
%     the product file's own header, so the decoding always matches the
%     file actually read; for classic GRACE, whose headers carry none,
%     supplied by readL1b from the product's table in the GRACE Level-1B
%     handbook (JPL D-22027 v1.3, chapter 6) since toolbox 1.3.0.
%     Bits without a documented meaning are still reported, marked as
%     not documented.
%
%   INPUT
%     aux - struct, 1x1
%                Third output of gracefoReading.readL1b or
%                readL1bMulti. Must contain the raw flag field as char
%                [N x B]. The bit meanings are read from
%                aux.variableAttributes.<flagName>.flag_meanings if
%                present; without it every bit reads
%                "(not documented)".
%                Required, positional.
%
%     flagName - string | char, 1x1
%                Name of the flag variable to decode.
%                Options: 'qualflg', 'prod_flag', or any other
%                bit-string column present in aux.
%                Default: 'qualflg'. Optional, positional.
%
%   OUTPUT
%     bits   - logical, [N x B]
%                Column b corresponds to bit b-1; bit 0 is the
%                rightmost character of the bit string, following the
%                GRACE-FO convention.
%     report - table, [B x 4]
%                One row per bit, variables:
%                  bit      double, bit number (0-based)
%                  meaning  string, meaning from the header, or
%                           "(not documented)"
%                  countSet double, records with this bit set
%                  fracSet  double, fraction of records, range 0 to 1
%
%   ACCURACY AND LIMITATIONS
%     - Decoding is exact: it is a character comparison, not a
%       numerical conversion.
%     - Meanings are only as complete as the header of the file at
%       hand. Different releases document different bits, and some
%       products document none, in which case every meaning reads
%       "(not documented)" - this is a property of the data, not a
%       failure of the function.
%     - Each flag_meanings entry must read 'bit N = text' or
%       'bits N-M = text'; the bit number is taken from that text, not
%       from the entry's position. Entries in any other form are
%       ignored and their bits read "(not documented)", as do bits no
%       entry names and bit numbers beyond the width of the flag.
%     - Applies to bit-string columns only. Classic GRACE qualflg is a
%       byte in the binary files, which readL1b renders as the same
%       8-character bit string; the classic ASCII files write it as
%       that bit string already. Both therefore decode here unchanged.
%
%   ERRORS
%     gracefoReading:decodeQualFlags:flagNotFound
%       the requested flag column is not present in aux
%     gracefoReading:decodeQualFlags:notBitString
%       the requested column is not a character bit string
%
%   EXAMPLE
%     % 1. quality flags of an SCA1B day
%     [t, q, aux] = gracefoReading.readL1b(fullfile(pwd, 'SCA1B_2020-01-01_C_04.txt'));
%     [bits, report] = gracefoReading.decodeQualFlags(aux);
%     disp(report)
%
%     % 2. which MAS1B columns are actually present (prod_flag)
%     [~, ~, auxM] = gracefoReading.readL1b(fullfile(pwd, 'MAS1B_2020-01-01_C_04.txt'));
%     [~, rep] = gracefoReading.decodeQualFlags(auxM, 'prod_flag');
%     disp(rep(rep.fracSet > 0, :))
%
%   See also gracefoReading.readL1b, gracefoReading.readL1bMulti
%
%   Toolbox:  gracefoReading v4.2.0
%   Created:  2026-08-01
%   Updated:  2026-09-27
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    aux (1,1) struct
    flagName (1,1) string = "qualflg"
end

fn = matlab.lang.makeValidName(char(flagName));
if ~isfield(aux, fn)
    error('gracefoReading:decodeQualFlags:flagNotFound', ...
        'Field "%s" not found in aux. Available fields: %s', ...
        flagName, strjoin(fieldnames(aux), ', '));
end
raw = aux.(fn);
if ~ischar(raw)
    error('gracefoReading:decodeQualFlags:notBitString', ...
        'aux.%s is not a raw bit-string (char) column.', fn);
end
nBits = size(raw, 2);
bits = raw(:, end:-1:1) == '1';

meanings = repmat("(not documented)", nBits, 1);
if isfield(aux, 'variableAttributes') && isfield(aux.variableAttributes, fn) ...
        && isfield(aux.variableAttributes.(fn), 'flag_meanings')
    fm = aux.variableAttributes.(fn).flag_meanings;
    for i = 1:numel(fm)
        % entries like "bit 6 = No OBC-to-Receiver Time mapping"
        tok = regexp(fm{i}, '^bit\s+(\d+)\s*=\s*(.*)$', 'tokens', 'once');
        if ~isempty(tok)
            b = str2double(tok{1});
            if b < nBits, meanings(b+1) = string(strtrim(tok{2})); end
            continue
        end
        % entries like "bits 0-5 = Not defined"
        tok = regexp(fm{i}, '^bits\s+(\d+)\s*-\s*(\d+)\s*=\s*(.*)$', 'tokens', 'once');
        if ~isempty(tok)
            b1 = str2double(tok{1}); b2 = str2double(tok{2});
            for b = b1:min(b2, nBits-1)
                meanings(b+1) = string(strtrim(tok{3}));
            end
        end
    end
end

countSet = sum(bits, 1)';
report = table((0:nBits-1)', meanings, countSet, countSet / size(bits,1), ...
    'VariableNames', {'bit', 'meaning', 'countSet', 'fracSet'});
end
