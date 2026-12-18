function [gaps, stats] = findGaps(time, options)
%FINDGAPS  Detect sampling gaps and contiguous segments in an L1B time series.
%
%   SYNTAX
%     [gaps, stats] = gracefoReading.findGaps(time)
%     [gaps, stats] = gracefoReading.findGaps(time, Name, Value)
%
%   DESCRIPTION
%     Analyses the epoch spacing of a time series read with
%     gracefoReading.readL1b or readL1bMulti and reports every gap
%     exceeding Tolerance times the nominal sampling interval, together
%     with the contiguous segments between the gaps. Downstream
%     processing - filtering, arc segmentation, differentiation -
%     requires contiguous data, so this moves a routine and
%     error-prone preprocessing step into tested code. All three
%     readL1b time formats are accepted and produce identical results;
%     gap epochs are always reported as MJD and seconds of day.
%
%   INPUT
%     time - double, [N x 2] | datetime, [N x 1] | int64, [N x 1]
%                Epochs as returned by readL1b: [N x 2] integer MJD and
%                seconds of day, datetime on the GPS time scale, or
%                int64 GPS nanoseconds past 2000-01-01 12:00:00. Must
%                be sorted ascending.
%                Required, positional.
%
%     'NominalInterval' - double, 1x1
%                Nominal sampling interval in seconds (e.g. 1 for
%                ACT1B, 5 for KBR1B, 2 for LRI1B, 3600 for MAS1B).
%                (since 2.6.0; replaces 'NominalRate')
%                Options: any positive value, or NaN to estimate the
%                interval as the median of the epoch differences.
%                Default: NaN (estimate from the data).
%
%     'NominalRate' - double, 1x1
%                (deprecated since 2.6.0, use 'NominalInterval') The
%                same interval in seconds under its old name; the value
%                is used exactly as 'NominalInterval' would use it.
%                Giving both raises conflictingOptions, unless
%                'NominalInterval' is NaN, which leaves the alias in
%                charge.
%                Default: [] (not given).
%
%     'Tolerance' - double, 1x1
%                A step dt counts as a gap when
%                dt > Tolerance * NominalInterval.
%                Options: any positive value; 1.5 tolerates jitter of
%                half a sampling interval.
%                Default: 1.5.
%
%   OUTPUT
%     gaps  - table, [G x 8]
%                One row per detected gap, variables:
%                  indexBefore    double, record index before the gap
%                  indexAfter     double, record index after the gap
%                  mjdBefore      double, integer MJD of last record
%                  secBefore      double, seconds of day of last record
%                  mjdAfter       double, integer MJD of next record
%                  secAfter       double, seconds of day of next record
%                  durationSec    double, gap length in seconds
%                  missingRecords double, round(durationSec/interval) - 1
%                If the series is contiguous, the table is empty (G = 0).
%     stats - struct, 1x1
%                  n              double, epochs analysed
%                  nominalInterval double, sampling interval used [s]
%                                 (since 2.6.0)
%                  nominalRate    double, the same value (deprecated
%                                 since 2.6.0, use nominalInterval)
%                  rateEstimated  logical, true if estimated from data
%                  numGaps        double, height(gaps)
%                  totalMissing   double, sum of missingRecords
%                  longestGapSec  double, 0 if no gaps
%                  segments       double [G+1 x 2], first and last
%                                 record index of each contiguous
%                                 segment; [0 x 2] for an
%                                 empty series
%
%   ACCURACY AND LIMITATIONS
%     - Steps are formed in the input's own representation: int64
%       differences in integer nanoseconds (exact, one rounding to
%       double), datetime differences in datetime arithmetic, MJD
%       pairs as day and second differences apart. Each step and each
%       reported duration is within 1e-11 s of the exact value
%       (measured 7e-8 s for int64 input up to 2.3.1, which summed
%       near 6.3e8 s). The reported MJD and seconds of day are split
%       exactly for int64 and datetime input.
%     - Automatic rate estimation uses the median difference and
%       therefore requires that most steps are nominal; for series
%       dominated by gaps, pass 'NominalInterval' explicitly. A median step
%       of zero - at least half the steps repeat an epoch, as in the
%       long-format products such as LHK1B - is refused (noNominalRate)
%       rather than turned into an interval of 0 and infinite missing
%       records.
%     - Fewer than two epochs have no step: the result is an empty gap
%       table, and stats.nominalInterval is the given 'NominalInterval'
%       (NaN when it is to be estimated).
%     - missingRecords is a count derived from the assumed constant
%       interval, rounded and floored at 1; it is an estimate, not a
%       statement about which epochs the data centre actually intended
%       to deliver.
%     - Duplicate epochs (dt = 0) are not gaps and are not reported
%       here; use the monotonicity warning of readL1bMulti.
%     - The input must be sorted; unsorted input raises an error rather
%       than being silently sorted, since sorting would break the
%       correspondence to obs.
%
%   ERRORS
%     gracefoReading:findGaps:notSorted      time not ascending
%     gracefoReading:findGaps:badTimeFormat  unrecognized time layout
%     gracefoReading:findGaps:nonFiniteTime  an epoch is NaN, Inf or NaT
%     gracefoReading:findGaps:badNominalRate 'NominalInterval' (or
%                                            'NominalRate') is not
%                                            positive and finite (and
%                                            not NaN)
%     gracefoReading:findGaps:noNominalRate  the median step is zero; pass
%                                            'NominalInterval'
%     gracefoReading:findGaps:conflictingOptions
%                                            'NominalInterval' and its
%                                            alias 'NominalRate' both
%                                            given
%
%   EXAMPLE
%     % 1. automatic rate detection on a KBR1B day (5 s nominal)
%     [t, kbr] = gracefoReading.readL1b(fullfile(pwd, 'KBR1B_2020-01-01_Y_04.txt'));
%     [gaps, stats] = gracefoReading.findGaps(t);
%     fprintf('%d gap(s), %d record(s) missing\n', stats.numGaps, stats.totalMissing);
%
%     % 2. the contiguous segments, for processing each separately
%     [~, stats] = gracefoReading.findGaps(t, 'NominalInterval', 5);
%     for s = 1:size(stats.segments, 1)
%         idx = stats.segments(s,1):stats.segments(s,2);
%         fprintf('segment %d: records %d to %d (%d epochs)\n', ...
%             s, idx(1), idx(end), numel(idx));
%     end
%
%   See also gracefoReading.readL1b, gracefoReading.readL1bMulti
%
%   Toolbox:  gracefoReading v5.0.1
%   Created:  2026-08-01
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    time
    options.NominalInterval (1,1) double = NaN
    options.NominalRate double {mustBeScalarOrEmpty} = []   % deprecated alias
    options.Tolerance (1,1) double {mustBePositive} = 1.5
end

% 'NominalRate' named an interval in seconds, not a rate; kept as an alias.
% [] tells "not given" apart, since NaN is a meaningful value of both.
if ~isempty(options.NominalRate)
    if ~isnan(options.NominalInterval)
        error('gracefoReading:findGaps:conflictingOptions', ...
            ['''NominalInterval'' and its deprecated alias ''NominalRate'' were ', ...
             'both given; pass ''NominalInterval'' only.']);
    end
    options.NominalInterval = options.NominalRate;
end

[mjd, sec, dt] = localSplit(time);
n = numel(mjd);

bad = find(~isfinite(mjd) | ~isfinite(sec), 1);
if ~isempty(bad)
    error('gracefoReading:findGaps:nonFiniteTime', ...
        'Epoch %d of %d is not finite (NaN, Inf or NaT).', bad, n);
end
if any(dt < 0)
    error('gracefoReading:findGaps:notSorted', ...
        'Time series is not sorted ascending (first decrease at record %d).', ...
        find(dt < 0, 1) + 1);
end

rate = options.NominalInterval;
if ~isnan(rate) && ~(isfinite(rate) && rate > 0)
    error('gracefoReading:findGaps:badNominalRate', ...
        ['''NominalInterval'' (or its alias ''NominalRate'') must be a positive, ', ...
         'finite interval in seconds, or NaN; got %g.'], rate);
end
rateEstimated = false;
if isnan(rate) && ~isempty(dt)
    rate = median(dt);
    rateEstimated = true;
    if ~(rate > 0)
        error('gracefoReading:findGaps:noNominalRate', ...
            ['The median epoch step is %g s: at least half of the %d steps ', ...
             'repeat an epoch, as in a long-format product (LHK1B) that ', ...
             'lists several records per epoch. Pass ''NominalInterval'' or ', ...
             'analyse the unique epochs.'], rate, numel(dt));
    end
end

isGap = dt > options.Tolerance * rate;
idxB = find(isGap);
idxB = idxB(:);
durationSec = dt(idxB);
missing = max(round(durationSec / rate) - 1, 1);

gaps = table(idxB(:), idxB(:) + 1, ...
    mjd(idxB(:)), sec(idxB(:)), mjd(idxB(:)+1), sec(idxB(:)+1), ...
    durationSec(:), missing(:), ...
    'VariableNames', {'indexBefore','indexAfter','mjdBefore','secBefore', ...
                      'mjdAfter','secAfter','durationSec','missingRecords'});

if n == 0
    segStart = zeros(0, 1);
    segEnd = zeros(0, 1);
else
    segStart = [1; idxB(:) + 1];
    segEnd   = [idxB(:); n];
end

stats = struct();
stats.n             = n;
stats.nominalInterval = rate;
stats.nominalRate   = rate;          % deprecated name of nominalInterval
stats.rateEstimated = rateEstimated;
stats.numGaps       = height(gaps);
stats.totalMissing  = sum(gaps.missingRecords);
if stats.numGaps > 0, stats.longestGapSec = max(gaps.durationSec);
else,                 stats.longestGapSec = 0; end
stats.segments      = [segStart, segEnd];
end

function [mjd, sec, dt] = localSplit(time)
%LOCALSPLIT  Integer MJD, seconds of day and the steps, each formed exactly.
%   Never through a double near 6.3e8 s (review N-003, 2026-12-03).
epochMJD = 51544;
if isdatetime(time)
    t = time(:);
    day0 = dateshift(t, 'start', 'day');
    mjd = epochMJD + round(days(day0 - datetime(2000, 1, 1)));
    sec = seconds(t - day0);
    dt = seconds(diff(t));
elseif isa(time, 'int64') && (isvector(time) || isempty(time))
    t = time(:);
    dayNs = int64(86400) * int64(1e9);
    x = t + int64(43200) * int64(1e9);
    d = idivide(x, dayNs, 'floor');
    mjd = epochMJD + double(d);
    sec = double(x - d * dayNs) / 1e9;
    dt = double(diff(t)) * 1e-9;
elseif isnumeric(time) && size(time, 2) == 2
    mjd = double(time(:, 1));
    sec = double(time(:, 2));
    dt = diff(mjd) * 86400 + diff(sec);
else
    error('gracefoReading:findGaps:badTimeFormat', ...
        ['TIME must be [N x 2] (MJD, seconds of day), datetime [N x 1], ', ...
         'or int64 GPS nanoseconds [N x 1].']);
end
dt = dt(:);
end
