function idx = parseTimeVariableOption(timeVariable, varNames, listName)
%PARSETIMEVARIABLEOPTION  Column indices named by readL1b's 'TimeVariable' option.
%
%   SYNTAX
%     idx = gracefoReading.internal.parseTimeVariableOption( ...
%         timeVariable, varNames, listName)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for parsing and validating a non-empty
%     'TimeVariable' value: one variable name, or two joined by '+'
%     (whole and fractional seconds). Each part is matched
%     case-insensitively against the declared names. Shared by the
%     header-driven path (resolveTime) and the classic binary path
%     (parseClassicBinary), so both accept and refuse the same values
%     under the same identifiers. Internal function - the public
%     interface is gracefoReading.readL1b.
%
%   INPUT
%     timeVariable - string, 1x1
%                The option value, not "" (the callers handle automatic
%                detection themselves).
%                Required, positional.
%     varNames - cellstr, [1 x V]
%                Declared variable names in column order.
%                Required, positional.
%     listName - char, [1 x C]
%                What varNames is called in the timeVariableNotFound
%                message, e.g. 'header variables' or 'classic columns'.
%                Required, positional.
%
%   OUTPUT
%     idx - double, [1 x 1] | [1 x 2]
%                Column index of each part, in the order given: the
%                single tag, or the whole and the fractional seconds.
%
%   ACCURACY AND LIMITATIONS
%     - Matching is case-insensitive and takes the first declared
%       match; parts are trimmed of surrounding blanks.
%     - Only the syntax and the presence of the names are checked; what
%       the columns hold, and the unit of a fractional part, are the
%       caller's business.
%
%   ERRORS
%     gracefoReading:readL1b:badTimeVariable       more than two parts, or
%                                                  an empty part
%     gracefoReading:readL1b:timeVariableNotFound  a part names no declared
%                                                  variable
%
%   EXAMPLE
%     % internal use only; called by resolveTime and parseClassicBinary:
%     idx = gracefoReading.internal.parseTimeVariableOption( ...
%         "time_intg+time_frac", {'time_intg', 'time_frac', 'v'}, ...
%         'header variables');
%     % idx is [1 2]
%
%   See also gracefoReading.readL1b, gracefoReading.internal.resolveTime,
%            gracefoReading.internal.parseClassicBinary
%
%   Toolbox:  gracefoReading v6.0.0
%   Created:  2026-12-03
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

parts = strtrim(split(timeVariable, '+'));
if numel(parts) > 2 || any(strlength(parts) == 0)
    error('gracefoReading:readL1b:badTimeVariable', ...
        ['TimeVariable "%s" names %d part(s); it must be one variable or ', ...
         'two joined by ''+'' (whole and fractional seconds).'], ...
        timeVariable, numel(parts));
end
idx = zeros(1, numel(parts));
for p = 1:numel(parts)
    iCol = find(strcmpi(varNames, parts(p)), 1);
    if isempty(iCol)
        error('gracefoReading:readL1b:timeVariableNotFound', ...
            'TimeVariable "%s" not found among %s: %s', ...
            timeVariable, listName, strjoin(varNames, ', '));
    end
    idx(p) = iCol;
end
end
