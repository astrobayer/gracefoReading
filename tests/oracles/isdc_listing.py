#!/usr/bin/env python3
"""isdc_listing.py - Python reference for gracefoReading.internal.parseIsdcListing.

Parses an Apache "Index of" page of https://isdc-data.gfz.de/ (<pre>
layout) or of https://ftp.tugraz.at/ (<table> layout, since 3.1.0) with
an independent implementation (html.parser, zoneinfo) and writes the
expected rows as CSV, which tests/testDownloadL1.m and
tests/testDownloadItsg.m compare with the MATLAB parser:

    name,isFolder,modifiedUtc,sizeText,sizeBytes,sizeTolerance

modifiedUtc is ISO 8601 "yyyy-mm-ddTHH:MM" in UTC (the page prints
Europe/Berlin local time). sizeBytes is the printed value times its
unit (powers of 1024); sizeTolerance is 0 for an exact byte count,
0.06 unit for one decimal, 0.6 unit for none. TU Graz prints
Europe/Vienna local time; it is converted with that zone here, while
the MATLAB parser uses Europe/Berlin for both (same rules), so the
comparison also checks that the two zones agree.

The --check mode compares the parse with exact HTTP headers recorded on
2026-12-02 (Content-Length, Last-Modified of five ISDC files of 2024)
and on 2026-12-05 (seven TU Graz kinematic orbits of 2026) and fails if
a size lies outside its tolerance or a time differs by more than 60 s.

Usage:
  python3 isdc_listing.py ../data/isdc/L1B_RL04_2024_excerpt.html > expected.csv
  python3 isdc_listing.py --check ../data/isdc/L1B_RL04_2024_excerpt.html
  python3 isdc_listing.py --check ../data/itsg/GRACEFO-1_kinematicOrbit_2026_excerpt.html

Toolbox:  gracefoReading v3.1.0
Created:  2026-12-02
Updated:  2026-12-05 (TU Graz <table> layout)
Author:   Matthias Weigelt with support of Anthropic Claude
          (Claude Opus 5.5, 2026-12-02 10:00; 2026-12-05)
"""
import sys
from datetime import datetime, timezone
from html.parser import HTMLParser
from zoneinfo import ZoneInfo

BERLIN = ZoneInfo("Europe/Berlin")
VIENNA = ZoneInfo("Europe/Vienna")
UNITS = {"": 1, "K": 1024, "M": 1024 ** 2, "G": 1024 ** 3, "T": 1024 ** 4}

# Measured with curl -I on 2026-12-02.
HEADERS = {
    "gracefo_1B_2024-01-01_RL04.ascii.ACX2.tgz": (6125132, "2025-02-06T21:31:21"),
    "gracefo_1B_2024-01-01_RL04.ascii.LRI.tgz": (3641, "2024-01-25T17:38:22"),
    "gracefo_1B_2024-01-01_RL04.ascii.noLRI.tgz": (142435519, "2024-01-25T17:39:54"),
    "gracefo_1B_2024-05-31_RL04.ascii.ACX.tgz": (6161986, "2024-08-01T22:19:41"),
    "gracefo_1B_2024-06-01_RL04.ascii.ACX2.tgz": (6156281, "2024-09-05T17:29:03"),
    # TU Graz, curl -I on 2026-12-05 (summer and winter time, and the
    # change of 2026-10-25 between listing and file day)
    "GRACEFO-1_kinematicOrbit_2026-01-01.txt.gz": (376343, "2026-05-01T08:24:52"),
    "GRACEFO-1_kinematicOrbit_2026-01-02.txt.gz": (372387, "2026-05-01T08:24:53"),
    "GRACEFO-1_kinematicOrbit_2026-04-01.txt.gz": (370399, "2026-07-21T10:25:12"),
    "GRACEFO-1_kinematicOrbit_2026-05-31.txt.gz": (374797, "2026-07-21T10:25:13"),
    "GRACEFO-1_kinematicOrbit_2026-07-20.txt.gz": (376229, "2026-09-13T05:25:36"),
    "GRACEFO-1_kinematicOrbit_2026-09-15.txt.gz": (373341, "2026-10-29T08:50:04"),
    "GRACEFO-1_kinematicOrbit_2026-10-31.txt.gz": (377249, "2026-12-03T12:39:23"),
}


class Index(HTMLParser):
    """Collects (href, text after the link) pairs."""

    def __init__(self):
        super().__init__()
        self.rows = []
        self._href = None
        self._after = False

    def handle_starttag(self, tag, attrs):
        if tag == "a":
            self._href = dict(attrs).get("href")
        elif tag != "td":
            # <pre>: the next row starts with <img>; <table>: date and
            # size follow in further <td> cells, the next row is <tr>
            self._after = False

    def handle_endtag(self, tag):
        if tag == "a" and self._href is not None:
            self.rows.append([self._href, ""])
            self._after = True
            self._href = None

    def handle_data(self, data):
        if self._after and self.rows:
            self.rows[-1][1] += data


def parse(text):
    zone = VIENNA if "ftp.tugraz.at" in text else BERLIN
    p = Index()
    p.feed(text)
    out = []
    for href, after in p.rows:
        if "?" in href:
            continue
        fields = after.split()
        if len(fields) < 3 or len(fields[0]) != 10:
            continue                      # parent link: no date
        local = datetime.strptime(fields[0] + " " + fields[1], "%Y-%m-%d %H:%M")
        utc = local.replace(tzinfo=zone).astimezone(timezone.utc)
        folder = href.endswith("/")
        name = href.rstrip("/").split("/")[-1]
        size = fields[2]
        if folder:
            b, tol = float("nan"), float("nan")
        else:
            unit = size[-1] if size[-1] in "KMGT" else ""
            v = float(size[:-1] if unit else size)
            b = v * UNITS[unit]
            tol = 0.0 if not unit else (0.06 if "." in size else 0.6) * UNITS[unit]
        out.append((name, folder, utc.strftime("%Y-%m-%dT%H:%M"), size, b, tol))
    return out


def main(argv):
    check = argv[1] == "--check"
    rows = parse(open(argv[-1], encoding="utf-8").read())
    if not check:
        print("name,isFolder,modifiedUtc,sizeText,sizeBytes,sizeTolerance")
        for r in rows:
            print(f"{r[0]},{int(r[1])},{r[2]},{r[3]},{r[4]:.1f},{r[5]:.1f}")
        return 0
    bad = 0
    by = {r[0]: r for r in rows}
    for name, (length, lm) in HEADERS.items():
        if name not in by:
            continue                      # a header of the other page
        r = by[name]
        t = datetime.fromisoformat(lm)
        listed = datetime.fromisoformat(r[2])
        dt = (t - listed).total_seconds()
        ok = abs(length - r[4]) <= r[5] and 0 <= dt < 60
        bad += not ok
        print(f"{'ok ' if ok else 'BAD'} {name}: {length} vs {r[3]} "
              f"(|d| {abs(length - r[4]):.0f} <= {r[5]:.0f}), time {dt:.0f} s")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
