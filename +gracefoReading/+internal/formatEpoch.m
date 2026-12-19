function time = formatEpoch(timeMjd, timeNs, timeFormat, epochMjd)
%FORMATEPOCH  Render parsed epochs in the requested output format.
%
%   SYNTAX
%     time = gracefoReading.internal.formatEpoch(timeMjd, timeNs, ...
%         timeFormat, epochMjd)
%
%   DESCRIPTION
%     Shared by every reader that offers the 'TimeFormat' option, so the
%     mapping from a parsed epoch to the three published representations
%     is defined once. Callers parse epochs into the two exact forms the
%     toolbox carries internally - a double [MJD, seconds of day] pair
%     and an int64 nanosecond count - and this function selects between
%     them. It performs no arithmetic on the nanosecond count, which is
%     what keeps "gpsns" exact: the int64 value is handed through
%     untouched rather than rebuilt from the double pair.
%
%     The function exists because the datetime formula was previously
%     written out at each call site. The 2026-09-14 entry of HANDOVER.md
%     section F records the decision: two copies of one rule is the
%     failure mode this repository had already paid for (the
%     help-block boundaries, 2026-09-06), and a divergence between two
%     epoch origins would shift every epoch of one reader with nothing
%     visible to say so. Internal function - the public interfaces are
%     gracefoReading.readL1b and gracefoReading.readGroopsInstrument.
%
%   INPUT
%     timeMjd - double, [N x 2]
%                Integer MJD in column 1, seconds of day in column 2.
%                Required, positional.
%     timeNs - int64, [N x 1]
%                Exact GPS nanoseconds past 2000-01-01 12:00:00,
%                returned unchanged for the "gpsns" format.
%                Required, positional.
%     timeFormat - string, 1x1
%                Requested representation.
%                Options: "mjd", "datetime", "gpsns". Any other value
%                yields the "mjd" default, because callers validate the
%                option with mustBeMember before calling.
%                Required, positional.
%     epochMjd - double, 1x1
%                Must be 51544, the MJD of the datetime origin
%                datetime(2000,1,1) used below; passed so that callers
%                state which epoch they assume.
%                Required, positional.
%
%   OUTPUT
%     time - double, [N x 2] | datetime, [N x 1] | int64, [N x 1]
%                Epochs in the requested representation: the unchanged
%                [MJD, seconds of day] pair, a datetime on the GPS time
%                scale, or the unchanged int64 nanosecond count.
%
%   ACCURACY AND LIMITATIONS
%     - "gpsns" is exact: the int64 argument is passed through without
%       arithmetic, so no rounding is introduced here. Whether it is
%       exact with respect to the file is the calling parser's claim,
%       not this function's.
%     - "datetime" is built from the double pair and inherits its
%       accuracy; the datetime arithmetic itself adds nothing
%       measurable (an exact pair converts back to the same seconds of
%       day). On real LHK1B nanosecond tags the result is within 2e-11 s
%       of the file's tag, which meets the LRI requirement of a tag
%       well below 1 ns. "gpsns" remains the exact handoff.
%     - The GPS time scale carries no leap seconds; the returned
%       datetime is therefore GPS time, not UTC, and is not tagged with
%       a time zone.
%
%   EXAMPLE
%     % internal use only; called by readL1b after parsing:
%     [tMjd, tNs, ep] = gracefoReading.internal.gpsSecondsToMjd(631108800, 0);
%     t = gracefoReading.internal.formatEpoch(tMjd, tNs, "datetime", ep)
%     % 2020-01-01 00:00:00 on the GPS time scale
%     ns = gracefoReading.internal.formatEpoch(tMjd, tNs, "gpsns", ep)
%     % int64 631108800000000000, passed through unchanged
%
%   See also gracefoReading.readL1b, gracefoReading.readGroopsInstrument
%
%   Toolbox:  gracefoReading v6.0.2
%   Created:  2026-09-14
%   Updated:  2026-12-04
%   Author:   Matthias Weigelt with support of Anthropic Claude

switch timeFormat
    case "datetime"
        time = datetime(2000, 1, 1, 0, 0, 0) ...
             + days(timeMjd(:,1) - epochMjd) + seconds(timeMjd(:,2));
    case "gpsns"
        time = timeNs;
    otherwise
        time = timeMjd;
end
end
