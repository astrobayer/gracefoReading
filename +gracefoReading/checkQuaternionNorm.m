function [ok, stats] = checkQuaternionNorm(obs, aux, varargin)
%CHECKQUATERNIONNORM  Verify unit norm of SCA1B attitude quaternions.
%
%   SYNTAX
%     [ok, stats] = gracefoReading.checkQuaternionNorm(obs, aux)
%     [ok, stats] = gracefoReading.checkQuaternionNorm(obs, aux, Name, Value)
%
%   DESCRIPTION
%     Checks, record by record, that the star-camera attitude
%     quaternion read from an SCA1B product has unit norm - a cheap and
%     effective detector of parsing errors, column mix-ups and corrupt
%     records before the attitude data enter any rotation. The four
%     components are located by name (quatangle, quaticoeff,
%     quatjcoeff, quatkcoeff) in aux.obsNames, so obs can be passed
%     exactly as returned by readL1b.
%
%     Convention: the quaternion is scalar-first. quatangle is the
%     SCALAR part, the cosine of half the rotation angle - despite its
%     name it is not an angle - and quaticoeff, quatjcoeff, quatkcoeff
%     are the i, j and k coefficients of the vector part. The norm is
%     sqrt(quatangle^2 + quaticoeff^2 + quatjcoeff^2 + quatkcoeff^2)
%     per record; it does not depend on the component order.
%     Rotation and coordinate transformations are deliberately out of
%     scope for this toolbox; only the norm sanity check is provided.
%
%   INPUT
%     obs - double, [N x M]
%                Observation matrix from readL1b or readL1bMulti of an
%                SCA1B product.
%                Required, positional.
%
%     aux - struct, 1x1
%                Matching aux output; aux.obsNames is used to locate
%                the four quaternion columns.
%                Required, positional.
%
%     'Tolerance' - double, 1x1
%                Maximum allowed absolute deviation |norm(q) - 1| per
%                record.
%                Options: any positive value; 1e-6 is loose enough for
%                the ASCII rounding of the products and tight enough to
%                expose real problems.
%                Default: 1e-6.
%
%   OUTPUT
%     ok    - logical, [N x 1]
%                True where |norm(q) - 1| <= Tolerance; false for a
%                record with a NaN component.
%     stats - struct, 1x1
%                  numRecords     double, records checked, N (since 2.6.0)
%                  n              double, the same value (deprecated
%                                 since 2.6.0, use numRecords)
%                  numViolations  double, count of ok == false, NaN
%                                 records included
%                  maxDeviation   double, max |norm(q) - 1| over the
%                                 records without NaN; NaN when there
%                                 are none (also for N = 0, since 2.6.0)
%                  rmsDeviation   double, rms of (norm(q) - 1) over the
%                                 records without NaN; NaN when there
%                                 are none (also for N = 0)
%                  tolerance      double, Tolerance used
%                  columns        double [1 x 4], obs column indices
%                                 in the order quatangle, quaticoeff,
%                                 quatjcoeff, quatkcoeff
%
%   ACCURACY AND LIMITATIONS
%     - The ASCII products store quaternion components with finite
%       digits, so a small nonzero deviation is normal; real SCA1B
%       files show |norm-1| of order 1e-10 (measured: at most 9.1e-11
%       on the committed 2020-01-01 GRACE-C excerpt, 9.6e-11 over a
%       full RL03 day).
%     - Unit norm is necessary but not sufficient for correctness: a
%       quaternion can be normalised and still describe a wrong
%       attitude, and a sign flip (q and -q describe the same rotation)
%       is invisible to this test.
%     - The check requires all four components in obs; if a product
%       stores any of them as an auxiliary column the function raises
%       columnsNotFound rather than guessing.
%     - No renormalisation is performed. Correcting attitude data is
%       left to the processing that uses it.
%     - A record with a NaN component counts as a violation (ok is
%       false) but is left out of maxDeviation and rmsDeviation, which
%       describe the records that could be evaluated.
%
%   ERRORS
%     gracefoReading:options:<kind>
%       an option is unknown (unknownName, with the nearest name), of the
%       wrong class, size or range (badType, badSize, badRange), not admitted
%       (notAllowed), or given with its deprecated alias (duplicateName);
%       every problem of a call in one error (since 6.0.0)
%     gracefoReading:checkQuaternionNorm:columnsNotFound
%       one of the four quaternion columns is absent from aux.obsNames,
%       i.e. obs is not from an SCA1B-like product
%
%   EXAMPLE
%     % 1. quick verdict for one day
%     [t, q, aux] = gracefoReading.readL1b(fullfile(pwd, 'SCA1B_2020-01-01_C_04.txt'));
%     [ok, stats] = gracefoReading.checkQuaternionNorm(q, aux);
%     fprintf('max |norm-1| = %.3g, violations: %d\n', ...
%             stats.maxDeviation, stats.numViolations);
%
%     % 2. inspect the offending epochs
%     bad = find(~ok);
%     disp(t(bad, :));
%
%   See also gracefoReading.readL1b, gracefoReading.decodeQualFlags
%
%   Toolbox:  gracefoReading v6.1.0
%   Created:  2026-08-01
%   Updated:  2026-12-03
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    obs (:,:) double
    aux (1,1) struct
end
arguments (Repeating)
    varargin
end
options = gracefoReading.internal.optionsEntry("checkQuaternionNorm", string.empty, varargin);
wanted = {'quatangle', 'quaticoeff', 'quatjcoeff', 'quatkcoeff'};
cols = zeros(1, 4);
for k = 1:4
    idxCol = find(strcmpi(aux.obsNames, wanted{k}), 1);
    if isempty(idxCol)
        error('gracefoReading:checkQuaternionNorm:columnsNotFound', ...
            ['Quaternion column "%s" not found in aux.obsNames {%s}. ', ...
             'Is this an SCA1B product?'], wanted{k}, strjoin(aux.obsNames, ', '));
    end
    cols(k) = idxCol;
end

q = obs(:, cols);
dev = sqrt(sum(q.^2, 2)) - 1;
ok = abs(dev) <= options.Tolerance;

stats = struct();
stats.n             = size(q, 1);
stats.numRecords    = stats.n;
stats.numViolations = nnz(~ok);
if stats.numRecords == 0
    % max([], [], 'omitnan') is empty, not a scalar: keep both statistics
    % scalar, NaN as for records that are all NaN.
    stats.maxDeviation = NaN;
    stats.rmsDeviation = NaN;
else
    stats.maxDeviation = max(abs(dev), [], 'omitnan');
    stats.rmsDeviation = sqrt(mean(dev.^2, 'omitnan'));
end
stats.tolerance     = options.Tolerance;
stats.columns       = cols;
end
