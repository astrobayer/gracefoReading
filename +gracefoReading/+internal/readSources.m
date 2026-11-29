function s = readSources(file)
%READSOURCES  The test-data list tests/data/SOURCES.json, normalised.
%
%   SYNTAX
%     s = gracefoReading.internal.readSources(file)
%
%   DESCRIPTION
%     SINGLE POINT OF ACCESS for reading the test-data list. The list
%     says, per source, where it is downloaded from (url), which pool
%     folder it belongs in (folder, docs/DATA_POOL.md section 3), which
%     files the tests read from it (files, relative to folder), its
%     size, SHA-256 and licence. setupGraceFOReading downloads from it;
%     testRealData.resolveFixture looks a fixture up in its folder;
%     testDataSources checks it against the tests. All three read it
%     through this function, so the JSON quirks are handled once:
%     jsondecode returns a struct array when every entry has the same
%     fields and a cell array when they differ, and a one-element list
%     as a char rather than a cell.
%
%   INPUT
%     file - string | char, 1x1
%                Path of SOURCES.json. Required, positional.
%
%   OUTPUT
%     s - struct, [S x 1]
%                One element per source with fields id, url, folder,
%                files (string [F x 1]), MB, sha256 ("" when absent),
%                keepChecksumAs ("checksum" when absent), licence,
%                licenceText, description, and schema (the file's).
%
%   ACCURACY AND LIMITATIONS
%     - Fields are copied, not validated: testDataSources validates the
%       list, and a source missing url, folder or files cannot be
%       fetched or found, which its caller reports.
%     - Schema 1 (until 1.5.0) had no folder; such an entry gets
%       folder "RawData/tests/realdata", where schema 1 put every file.
%
%   EXAMPLE
%     % internal use only; called by setupGraceFOReading:
%     s = gracefoReading.internal.readSources( ...
%         fullfile(toolboxRoot, 'tests', 'data', 'SOURCES.json'));
%
%   See also setupGraceFOReading
%
%   Toolbox:  gracefoReading v1.7.0
%   Created:  2026-11-28
%   Updated:  2026-11-28
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    file (1,1) string
end

m = jsondecode(fileread(file));
raw = m.sources;
if isstruct(raw)
    raw = num2cell(raw);
end
raw = raw(:);
s = repmat(struct('id', "", 'url', "", 'folder', "", 'files', strings(0, 1), ...
    'MB', NaN, 'sha256', "", 'keepChecksumAs', "checksum", 'licence', "", ...
    'licenceText', "", 'description', "", 'schema', m.schema), numel(raw), 1);
for k = 1:numel(raw)
    e = raw{k};
    for f = ["id", "url", "folder", "sha256", "keepChecksumAs", "licence", ...
             "licenceText", "description"]
        if isfield(e, f)
            s(k).(f) = string(e.(f));
        end
    end
    if isfield(e, 'files') && ischar(e.files)
        s(k).files = string(e.files);       % a one-element list
    elseif isfield(e, 'files')
        s(k).files = string(e.files(:));
    end
    if isfield(e, 'MB')
        s(k).MB = e.MB;
    end
    if ~isfield(e, 'folder')
        s(k).folder = "RawData/tests/realdata";
    end
end
end
