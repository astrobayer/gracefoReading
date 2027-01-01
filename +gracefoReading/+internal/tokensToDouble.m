function values = tokensToDouble(tokens)
%TOKENSTODOUBLE  Text tokens to numbers: str2double's result, faster.
%
%   SYNTAX
%     values = gracefoReading.internal.tokensToDouble(tokens)
%
%   DESCRIPTION
%     str2double converts a cell array token by token, which was 73 % of
%     the time of reading a day of Level-1B. double(string(tokens))
%     converts them together, about 9 times faster, to the same nearest
%     double. The two differ on text Level-1B does not hold (hexadecimal,
%     imaginary, thousands separators), so the fast conversion is used
%     only where every token consists of the characters 0-9 + - . e E,
%     and a token it cannot read goes through str2double. Everything
%     else is str2double's.
%
%   INPUT
%     tokens - cellstr, [N x M]
%                The tokens, without blanks. Required, positional.
%
%   OUTPUT
%     values - double, [N x M]
%                NaN where a token is no number, as str2double.
%
%   ACCURACY AND LIMITATIONS
%     - Bit for bit str2double's result: testTimeAccuracy compares the
%       two on random mission-era numbers and on malformed tokens.
%
%   EXAMPLE
%     gracefoReading.internal.tokensToDouble({'1.5e-9'; 'nan'; '-3'})
%
%   See also gracefoReading.internal.parseDataSection, str2double
%
%   Toolbox:  gracefoReading v6.2.0
%   Created:  2026-12-28
%   Updated:  2026-12-28
%   Author:   Matthias Weigelt with support of Anthropic Claude

plain = false(1, 128);
plain('0123456789+-.eE') = true;
text = [tokens{:}];
if isempty(text) || any(text > 127) || ~all(plain(text))
    values = str2double(tokens);
    return
end
values = double(string(tokens));
unread = isnan(values);
values(unread) = str2double(tokens(unread));
end
