function t = isdcTransport(timeout)
%ISDCTRANSPORT  The three HTTP operations the downloaders use, as function handles.
%
%   SYNTAX
%     t = gracefoReading.internal.isdcTransport()
%     t = gracefoReading.internal.isdcTransport(timeout)
%
%   DESCRIPTION
%     THE ONLY FILE OF THE TOOLBOX THAT TOUCHES THE NETWORK
%     (docsrc/sourceIntegrity.py check 4 and
%     testSourceIntegrity/testNoNetworkCallInShippedCode allow network
%     calls here and nowhere else). It returns a struct of three
%     function handles; gracefoReading.downloadL1a, downloadL1b and
%     (since 3.1.0) downloadItsg take the struct as their 'Transport'
%     option, so the tests replace it by one that serves a simulated
%     server and never connect. Nothing in it is specific to ISDC: the
%     same handles fetch from ftp.tugraz.at.
%
%       t.listing(url)        -> char, the page at url (a folder's
%                                directory index), via webread
%       t.head(url)           -> struct with fields
%                                  bytes     double, Content-Length
%                                  modified  datetime UTC, Last-Modified
%                                via an HTTP HEAD request
%                                (matlab.net.http)
%       t.get(url, file)      -> writes the body of url to file, via
%                                websave
%
%     All three use MATLAB's web preferences, so a proxy configured in
%     Preferences > Web is used. https is used as given; the server
%     offers no FTP to this client (the reason these functions exist).
%
%   INPUT
%     timeout - double, 1x1
%                Seconds to wait for a connection and between received
%                packets. Optional, positional.
%                Default: 600.
%
%   OUTPUT
%     t - struct, 1x1
%                Fields listing, head, get (function handles), as above.
%
%   ACCURACY AND LIMITATIONS
%     - websave cannot resume a partial transfer: an interrupted
%       download starts again from the first byte.
%     - A response other than 200 is raised as an error by the handle
%       (webread/websave raise their own; head raises
%       gracefoReading:isdcTransport:httpStatus).
%     - The HEAD request waits timeout seconds for the connection and
%       timeout seconds between received packets, as webread and
%       websave do with weboptions Timeout (since 2.6.0; before, only
%       the connection was bounded). Not testable without a network:
%       the tests replace the whole transport.
%
%   ERRORS
%     (internal identifiers: isdcDownload catches every error of a
%     handle and reports its message in the failed row's message, so
%     neither id reaches the caller of downloadL1a or downloadL1b)
%     gracefoReading:isdcTransport:httpStatus   a HEAD request was not
%                                               answered with 200
%     gracefoReading:isdcTransport:noLength     the answer names no
%                                               Content-Length
%
%   EXAMPLE
%     % internal use only; the default of the 'Transport' option:
%     t = gracefoReading.internal.isdcTransport(120);
%     h = t.head("https://isdc-data.gfz.de/grace-fo/Level-1B/JPL/" + ...
%         "INSTRUMENT/RL04/2026/gracefo_1B_2026-01-01_RL04.ascii.LRI.tgz")
%
%   See also gracefoReading.downloadL1a, gracefoReading.downloadL1b,
%            gracefoReading.downloadItsg, webread, websave, matlab.net.http.RequestMessage
%
%   Toolbox:  gracefoReading v3.1.0
%   Created:  2026-12-02
%   Updated:  2026-12-05
%   Author:   Matthias Weigelt with support of Anthropic Claude

arguments
    timeout (1,1) double {mustBePositive} = 600
end

opts = weboptions('Timeout', timeout, 'ContentType', 'text');
t = struct( ...
    'listing', @(url) char(webread(char(url), opts)), ...
    'head', @(url) localHead(url, timeout), ...
    'get', @(url, file) localGet(url, file, timeout));
end

% ========================================================================
function h = localHead(url, timeout)
req = matlab.net.http.RequestMessage(matlab.net.http.RequestMethod.HEAD);
% the same bounds as weboptions('Timeout', timeout) gives webread/websave
options = matlab.net.http.HTTPOptions('ConnectTimeout', timeout, 'DataTimeout', timeout);
resp = req.send(matlab.net.URI(char(url)), options);
if resp.StatusCode ~= matlab.net.http.StatusCode.OK
    % internal id (see ERRORS): isdcDownload's localFetch catches it
    error('gracefoReading:isdcTransport:httpStatus', ...
        'HEAD %s was answered with %d %s.', url, ...
        double(resp.StatusCode), char(resp.StatusLine.ReasonPhrase));
end
len = resp.getFields('Content-Length');
if isempty(len)
    error('gracefoReading:isdcTransport:noLength', ...
        'HEAD %s names no Content-Length.', url);
end
h.bytes = str2double(string(len(1).Value));
lm = resp.getFields('Last-Modified');
if isempty(lm)
    h.modified = NaT('TimeZone', 'UTC');
else
    h.modified = datetime(string(lm(1).Value), 'InputFormat', ...
        'eee, dd MMM yyyy HH:mm:ss ''GMT''', 'Locale', 'en_US', 'TimeZone', 'UTC');
end
end

function localGet(url, file, timeout)
websave(char(file), char(url), weboptions('Timeout', timeout));
end
