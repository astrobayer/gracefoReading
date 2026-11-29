function [t, ok] = parseDays(t, unit)
%PARSEDAYS  Calendar days or months from datetime or text, for the fetch functions.
%
%   SYNTAX
%     [t, ok] = gracefoReading.internal.parseDays(t, unit)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for how the fetch functions read their
%     first argument: gracefoReading.fetchL1b and
%     gracefoReading.fetchKinematicOrbit take days, gracefoReading.
%     fetchAeiLri1b takes months. Text must be exactly "yyyy-MM-dd"
%     (days) or "yyyy-MM" (months); a datetime is cut to the start of
%     its day or month. Repeats are dropped, the order of first
%     appearance is kept. The caller raises its own error when ok is
%     false, so the identifier names the function the user called.
%
%   INPUT
%     t - datetime | string | char, [N x M]
%                The days or months. Required, positional.
%     unit - string, 1x1
%                Options: "day" | "month". Required, positional.
%
%   OUTPUT
%     t - datetime, [N x 1]
%                Unique days (Format yyyy-MM-dd) or months (yyyy-MM);
%                empty when ok is false.
%     ok - logical, 1x1
%                false when text was given that does not have the form.
%
%   ACCURACY AND LIMITATIONS
%     - Not applicable beyond the calendar: times of day are dropped.
%
%   ERRORS
%     MATLAB:validators:mustBeA  t is neither datetime nor text
%
%   EXAMPLE
%     % internal use only; called by the fetch functions:
%     [d, ok] = gracefoReading.internal.parseDays("2020-01-01", "day");
%
%   See also gracefoReading.fetchL1b, gracefoReading.fetchKinematicOrbit,
%            gracefoReading.fetchAeiLri1b
%
%   Toolbox:  gracefoReading v1.6.0
%   Created:  2026-11-29
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    t
    unit (1,1) string {mustBeMember(unit, ["day", "month"])}
end

form = "yyyy-MM-dd";
if unit == "month"
    form = "yyyy-MM";
end
ok = true;
if isstring(t) || ischar(t) || iscellstr(t)
    txt = string(t);
    try
        t = datetime(txt, 'InputFormat', form);
    catch
        t = NaT(size(txt));
    end
    if any(isnat(t(:))) || any(strlength(txt(:)) ~= strlength(form))
        ok = false;
        t = datetime.empty(0, 1);
        return
    end
end
mustBeA(t, 'datetime');
t = unique(dateshift(t(:), 'start', unit), 'stable');
t.Format = form;
end
