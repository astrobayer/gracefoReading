function w = classicTypeWidth(typeName)
%CLASSICTYPEWIDTH  Bytes per value of a classic GRACE record field type.
%
%   SYNTAX
%     w = gracefoReading.internal.classicTypeWidth(typeName)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for the byte width of the field types a
%     classic GRACE (2002-2017) binary record is built from. The type
%     names are the ones gracefoReading.internal.classicLayout writes
%     into layout.types. classicLayout uses the width to derive the
%     record length and the number of prod_flag bits;
%     parseClassicBinary uses it to walk the records. One table for
%     both means the layout and the reader cannot disagree about a
%     width. Internal function; the public interface is
%     gracefoReading.readL1b.
%
%   INPUT
%     typeName - char, 1 x L
%                Field type name.
%                Options: char | uint8 | int16 | uint16 | int32 |
%                uint32 | single | double.
%                Required, positional.
%
%   OUTPUT
%     w - double, 1x1
%                Bytes per value: 1 for char and uint8, 2 for int16 and
%                uint16, 4 for int32, uint32 and single, 8 for double.
%
%   ACCURACY AND LIMITATIONS
%     - The widths are those of the C types the JPL read software
%       declares in GRACEiolib.h (char, unsigned char, short, int,
%       float, double); classic records are packed, without padding.
%     - The type names come from the toolbox's own layout table, never
%       from a file, so an unknown name is a defect of that table
%       rather than of the data.
%
%   ERRORS
%     gracefoReading:readL1b:badClassicType
%       typeName is not one of the eight supported types
%
%   EXAMPLE
%     % internal use only; called by classicLayout and parseClassicBinary:
%     L = gracefoReading.internal.classicLayout('SCA1B');
%     w = cellfun(@gracefoReading.internal.classicTypeWidth, L.types);
%     fprintf('SCA1B record: %d bytes\n', sum(w));
%
%   See also gracefoReading.internal.classicLayout,
%            gracefoReading.internal.parseClassicBinary
%
%   Toolbox:  gracefoReading v6.0.1
%   Created:  2026-12-03
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

switch typeName
    case {'char', 'uint8'},          w = 1;
    case {'int16','uint16'},         w = 2;
    case {'int32','uint32','single'},w = 4;
    case 'double',                   w = 8;
    otherwise
        error('gracefoReading:readL1b:badClassicType', ...
            'Unknown classic field type "%s".', typeName);
end
end
