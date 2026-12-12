"""Toolbox metadata for the doc generators and the audit.

Contents.m is the one version authority (ci-actions matlab-release, mode
file; HANDOVER O-3): its line "% Version X.Y.Z  yyyy-MM-dd" gives version
and date. functionSpecs.json keeps the rest of the toolbox block (name,
title, licence, summary) and the page order, and carries no version.

Created: 2026-12-04
Author:  Matthias Weigelt with support of Anthropic Claude
"""
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONTENTS = os.path.join(ROOT, '+gracefoReading', 'Contents.m')
VERSION_LINE = re.compile(r'^%\s*Version\s+(\d+\.\d+\.\d+)\s+(\d{4}-\d{2}-\d{2})\s*$', re.M)


def contents_version():
    """(version, date) from Contents.m; raise if the line is missing."""
    with open(CONTENTS, encoding='utf-8') as fh:
        m = VERSION_LINE.search(fh.read())
    if not m:
        raise SystemExit(f'{CONTENTS}: no line "% Version X.Y.Z  yyyy-MM-dd"')
    return m.group(1), m.group(2)


def load_spec():
    """functionSpecs.json with toolbox version and date filled from Contents.m."""
    with open(os.path.join(ROOT, 'docs', 'src', 'functionSpecs.json'), encoding='utf-8') as fh:
        spec = json.load(fh)
    tb = spec['toolbox']
    if 'version' in tb or 'date' in tb:
        raise SystemExit('functionSpecs.json must not carry version/date: '
                         'Contents.m is the one authority (HANDOVER O-3)')
    tb['version'], tb['date'] = contents_version()
    return spec
