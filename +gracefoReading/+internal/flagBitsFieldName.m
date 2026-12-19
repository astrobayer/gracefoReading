function bitsName = flagBitsFieldName(flagFieldName)
%FLAGBITSFIELDNAME  Aux field name of the decoded bits of a bit-string flag column.
%
%   SYNTAX
%     bitsName = gracefoReading.internal.flagBitsFieldName(flagFieldName)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for the name under which the L1B readers
%     store the logical bit matrix of a bit-string flag column, next to
%     the column's own character bit patterns. Both record parsers - the
%     header-driven ASCII one (parseDataSection) and the classic binary
%     one (parseClassicBinary) - call it, so the two cannot name the
%     same flag differently.
%
%     The rule: prod_flag gives prodFlagBits, qualflg gives
%     qualflgBits (both case-insensitive), any other name gives the
%     name with its underscores removed followed by "Bits".
%     Internal function - the public interface is gracefoReading.readL1b.
%
%   INPUT
%     flagFieldName - char, [1 x C]
%                Aux field name of the flag column, as
%                gracefoReading.internal.variableFieldNames returns it.
%                Required, positional.
%
%   OUTPUT
%     bitsName - char, [1 x D]
%                Field name of the decoded bit matrix, e.g.
%                'qualflgBits', 'prodFlagBits' or 'statusflagBits' for
%                'status_flag'.
%
%   ACCURACY AND LIMITATIONS
%     - The name is not checked for a collision with another aux field;
%       no product declares a column that the rule maps onto.
%     - Removing underscores can only shorten a valid field name, so
%       the result stays a valid field name of at most namelengthmax
%       characters plus the four of "Bits"; a 60-plus-character flag
%       name would exceed namelengthmax and fail on assignment.
%
%   ERRORS
%     (none)
%
%   EXAMPLE
%     % internal use only; called by the record parsers:
%     bitsName = gracefoReading.internal.flagBitsFieldName('qualflg');
%     % bitsName is 'qualflgBits'
%
%   See also gracefoReading.readL1b,
%            gracefoReading.internal.parseDataSection,
%            gracefoReading.internal.parseClassicBinary
%
%   Toolbox:  gracefoReading v6.0.3
%   Created:  2026-12-03
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

bitsName = [regexprep(flagFieldName, '_', ''), 'Bits'];
if strcmpi(flagFieldName, 'prod_flag'), bitsName = 'prodFlagBits'; end
if strcmpi(flagFieldName, 'qualflg'),   bitsName = 'qualflgBits';  end
end
