"""Set the toolbox version in its one authority and in every help footer.

    python3 docsrc/bumpVersion.py 3.0.0 [2026-12-04]

Contents.m line 2 ("% Version X.Y.Z  yyyy-MM-dd") is the one version authority
(HANDOVER O-3; ci-actions matlab-release, mode file). version.m reads it at run time and
the doc generators read it through toolboxmeta.py. The help footers
("Toolbox:  gracefoReading vX.Y.Z") are checked against it by auditHelp.py and
sourceIntegrity.py, so this script rewrites them in the same step. It changes nothing
else: CHANGELOG, HANDOVER and html/ (python3 docsrc/generate_docs.py) stay with you.

Created: 2026-12-04
Author:  Matthias Weigelt with support of Anthropic Claude
"""
import datetime
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENTS = os.path.join(ROOT, '+gracefoReading', 'Contents.m')
STAMP = re.compile(r'(Toolbox:\s+gracefoReading v)\d+\.\d+\.\d+')
SKIP = {'.git', 'html', 'doc'}


def main(argv):
    if len(argv) not in (2, 3) or not re.fullmatch(r'\d+\.\d+\.\d+', argv[1]):
        raise SystemExit(__doc__)
    version = argv[1]
    date = argv[2] if len(argv) == 3 else datetime.date.today().isoformat()
    datetime.date.fromisoformat(date)
    with open(CONTENTS, encoding='utf-8') as fh:
        text = fh.read()
    text, n = re.subn(r'^% Version \d+\.\d+\.\d+\s+\d{4}-\d{2}-\d{2}',
                      f'% Version {version}  {date}', text, count=1, flags=re.M)
    if n != 1:
        raise SystemExit(f'{CONTENTS}: no "% Version" line')
    with open(CONTENTS, 'w', encoding='utf-8') as fh:
        fh.write(text)
    changed = 0
    for folder, dirs, files in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in SKIP]
        for name in files:
            if not name.endswith('.m'):
                continue
            path = os.path.join(folder, name)
            with open(path, encoding='utf-8') as fh:
                old = fh.read()
            new = STAMP.sub(lambda m: m.group(1) + version, old)
            if new != old:
                with open(path, 'w', encoding='utf-8') as fh:
                    fh.write(new)
                changed += 1
    print(f'Contents.m: {version}  {date}; footers rewritten in {changed} file(s)')


if __name__ == '__main__':
    main(sys.argv)
