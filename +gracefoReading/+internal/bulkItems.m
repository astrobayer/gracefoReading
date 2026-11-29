function items = bulkItems(c)
%BULKITEMS  The downloads the catalogue's default extent consists of, one per file.
%
%   SYNTAX
%     items = gracefoReading.internal.bulkItems(c)
%
%   DESCRIPTION
%     Expands each entry of gracefoReading.internal.poolCatalogue into
%     the single downloads its default extent stands for, composed by
%     the same functions the fetches use (l1bArchive,
%     itsgKinematicFile, aeiMonth), so the setup's plan, its sizes and
%     the tests that check the plan all read one expansion.
%     Internal function - the public interface is setupGraceFOReading.
%
%   INPUT
%     c - struct, [P x 1]
%                The catalogue, as gracefoReading.internal.poolCatalogue
%                returns it. Required, positional.
%
%   OUTPUT
%     items - struct, [I x 1]
%                One element per download:
%                  id            string, the catalogue entry's id
%                  kind          string, "archive" (one file, through
%                                fetchArchive) | "aei" (one month,
%                                through gracefoReading.fetchAeiLri1b)
%                  name          string, the upstream file name (for
%                                "aei" the monthly archive in the zip)
%                  url           string, the first URL the download asks
%                                for (for "aei" the dataset's listing)
%                  folder        string, the folder below the pool
%                  checksumName  string, the name an archive's checksum
%                                member is kept under
%                  expect        string [E x 1], files whose presence
%                                means the download is not needed
%                  MB            double, the download size, 1e6 bytes
%                  month         datetime, the month ("aei"; NaT else)
%                  digests       string [Q x 2], recorded SHA-256 pairs
%
%   ACCURACY AND LIMITATIONS
%     - Not applicable: a pure expansion of the catalogue.
%
%   EXAMPLE
%     % internal use only; called by setupGraceFOReading:
%     items = gracefoReading.internal.bulkItems( ...
%         gracefoReading.internal.poolCatalogue());
%
%   See also gracefoReading.internal.poolCatalogue, setupGraceFOReading
%
%   Toolbox:  gracefoReading v1.6.0
%   Created:  2026-11-29
%   Updated:  2026-11-29
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    c struct
end

items = struct('id', {}, 'kind', {}, 'name', {}, 'url', {}, 'folder', {}, ...
    'checksumName', {}, 'expect', {}, 'MB', {}, 'month', {}, 'digests', {});
for e = c(:)'
    f = e.fetch;
    switch f.function
        case "fetchL1b"
            for d = f.days
                for k = 1:numel(f.archives)
                    a = gracefoReading.internal.l1bArchive(d, f.mission, ...
                        f.level, f.release, f.archives(k));
                    items(end+1, 1) = localItem(e.id, "archive", a.name, a.url, ...
                        a.folder, a.checksumName, strings(0, 1), e.MB(k), NaT, ...
                        strings(0, 2)); %#ok<AGROW>
                end
            end
        case "fetchKinematicOrbit"
            for d = f.days
                for k = 1:numel(f.satellites)
                    g = gracefoReading.internal.itsgKinematicFile(d, f.satellites(k));
                    items(end+1, 1) = localItem(e.id, "archive", g.name, g.url, ...
                        g.folder, "checksum", g.name, e.MB(k), NaT, ...
                        strings(0, 2)); %#ok<AGROW>
                end
            end
        case "fetchAeiLri1b"
            for k = 1:numel(f.months)
                a = gracefoReading.internal.aeiMonth(f.months(k));
                items(end+1, 1) = localItem(e.id, "aei", a.member, a.listingUrl, ...
                    a.folder, "checksum", strings(0, 1), e.MB(k), a.month, ...
                    f.digests); %#ok<AGROW>
            end
    end
end
end

function it = localItem(id, kind, name, url, folder, checksumName, expect, mb, ...
        month, digests)
it = struct('id', id, 'kind', kind, 'name', name, 'url', url, 'folder', folder, ...
    'checksumName', checksumName, 'expect', expect, 'MB', mb, 'month', month, ...
    'digests', digests);
end
