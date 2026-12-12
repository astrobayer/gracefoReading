function [timeMjd, timeNs, mjdEpoch] = gpsSecondsToMjd(intSeconds, fracSeconds)
%GPSSECONDSTOMJD  GPS seconds past the 2000 epoch to MJD pair and int64 ns.
%
%   SYNTAX
%     [timeMjd, timeNs] = ...
%         gracefoReading.internal.gpsSecondsToMjd(intSeconds, fracSeconds)
%     [timeMjd, timeNs, mjdEpoch] = ...
%         gracefoReading.internal.gpsSecondsToMjd(intSeconds, fracSeconds)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for the epoch arithmetic of this toolbox.
%     Both L1B record parsers - the header-driven ASCII one and the
%     classic binary one - convert their time tags here, so the
%     formula exists once. The 2026-09-14 entry of HANDOVER.md section F
%     states why: the datetime epoch formula was once about to live in
%     two files, and a divergence would shift every epoch of one reader
%     with nothing visible to say so.
%
%     The GRACE and GRACE-FO products share one epoch: GPS seconds
%     counted from 2000-01-01 12:00:00, which is MJD 51544.5. The
%     integer and fractional parts are kept apart on purpose. The
%     nanosecond output is formed by integer arithmetic from the
%     integer second, never by scaling the sum, because a 2020-era
%     GPS-nanosecond value is about 6.3e17 and past the 2^53 where a
%     double still counts integers exactly.
%
%   INPUT
%     intSeconds - double | int32 | int64, [N x 1]
%                Whole GPS seconds past the epoch; N = records.
%                Required, positional.
%     fracSeconds - double, [N x 1]
%                Fractional part IN SECONDS, already scaled by the
%                caller from whatever unit the file declares. Pass
%                zeros for a product whose tag is a whole second.
%                Required, positional.
%
%   OUTPUT
%     timeMjd - double, [N x 2]
%                Integer MJD in column 1, seconds of day in column 2.
%     timeNs - int64, [N x 1]
%                Exact GPS nanoseconds past 2000-01-01 12:00:00.
%     mjdEpoch - double, 1x1
%                The integer MJD the epoch falls in, 51544. Returned
%                rather than written out again by each caller: the
%                number belongs to the formula, and a second copy is
%                a second thing to get wrong.
%
%   ACCURACY AND LIMITATIONS
%     - timeNs is exact to the nanosecond for any fracSeconds that is
%       itself exact to the nanosecond; the rounding is a single
%       round() of the fractional part alone.
%     - timeMjd column 2 is formed from the whole second and the
%       fraction APART: the whole second is reduced to the day exactly
%       (integers below 2^53 are exact in a double) and the fraction
%       is added last. Its error is therefore that of one addition
%       below 86400, at most 7.3e-12 s, and not that of a double near
%       6.3e8 s (up to 6e-8 s, as up to version 2.3.1). The target is
%       the LRI: a tag error times a range rate of 1 m/s must stay far
%       below a nanometre, i.e. the tag far below 1 ns. "gpsns" stays
%       the exact handoff for nanosecond pipelines.
%     - A fraction outside [0, 1) s, or a whole second that is not
%       whole, is carried into the right day; the result is the same.
%     - No leap seconds: the scale is GPS throughout, as the products
%       are.
%
%   EXAMPLE
%     % internal use only; called by the record parsers:
%     [mjd, ns] = gracefoReading.internal.gpsSecondsToMjd( ...
%         252417600, 0);         % 2008-01-01 00:00:00 GPS -> MJD 54466
%
%   See also gracefoReading.readL1b,
%            gracefoReading.internal.parseDataSection,
%            gracefoReading.internal.formatEpoch
%
%   Toolbox:  gracefoReading v4.1.1
%   Created:  2026-09-22
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    intSeconds (:,1)
    fracSeconds (:,1) double
end

mjdEpoch = 51544;
timeNs = int64(intSeconds) * 1000000000 + int64(round(fracSeconds * 1e9));

% Whole seconds reduced to the day in exact integer arithmetic, the
% fraction added last: never a double near 6.3e8 s, whose spacing of
% 1.2e-7 s would put every tag up to 60 ns off (review N-001, 2026-12-03).
wholeSec = floor(double(intSeconds));
fracSec = fracSeconds + (double(intSeconds) - wholeSec);
noonSec = wholeSec + 43200;              % epoch is noon, not midnight
daysFull = floor(noonSec / 86400);
secOfDay = (noonSec - daysFull * 86400) + fracSec;
% a fraction outside [0, 1) carries into the neighbouring day
over = secOfDay >= 86400;
daysFull(over) = daysFull(over) + 1;
secOfDay(over) = secOfDay(over) - 86400;
under = secOfDay < 0;
daysFull(under) = daysFull(under) - 1;
secOfDay(under) = secOfDay(under) + 86400;
timeMjd = [mjdEpoch + daysFull, secOfDay];
end
