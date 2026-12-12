#!/usr/bin/env python3
"""Static gate: structural integrity of every MATLAB source file.

WHY THIS GATE EXISTS
  parseDataSection.m and parseClassicProduct.m carried a help block
  inserted between the two physical lines of their function
  declaration. MATLAB rejected both files with
  MATLAB:m_unbalanced_parens, every test that reached them errored, and
  the repository's CI had never once been green. The existing help
  audit could not see it, because the audit read the block with the
  same "declaration is one line" rule that the writer used to put it
  there. A gate that shares an assumption with the tool it audits
  proves nothing.

  This gate uses no such assumption. It runs in under a second, needs
  no MATLAB and therefore no licence, and fails on the pull request
  long before the self-hosted runner is reached.

CHECKS
  1 split declaration - a comment line inside a ... continuation.
      MATLAB cannot parse the file at all.
  2 duplicate help    - two leading-comment blocks, detected by two
      "Toolbox:" provenance stamps. Symptom of check 1 having been
      repaired by insertion rather than by replacement.
  3 empty help        - a function file with no help block.
  4 network call      - websave, webread, webwrite, urlread, urlwrite,
      matlab.net.http or ftp( anywhere in a .m file, code or comment
      (plan of 2026-11-29, D1: no test touches the network). Since 2.3.0
      one file is exempt, +gracefoReading/+internal/isdcTransport.m: it
      holds the three HTTP operations of downloadL1a/downloadL1b, which
      the tests replace through the 'Transport' option. gunzip, untar
      and unzip of local files are not network calls.
  5 test tiers (ci-admin CI_GUIDE D-27, 3.1.1) - in tests/, a test is in
      the deep tier when its class or its methods block is tagged
      "realdata" or "speed", and in the fast tier otherwise. Every deep
      test names, in a line "% Representative: <class>/<method>" inside
      its body, the fast test that keeps its code path at the same
      tolerance; the named test must exist and be fast. A test tagged
      both "realdata" and "speed" is in two tiers and refused.

USAGE
  python3 tools/sourceIntegrity.py [--root DIR]
  Check 5 fires on a constructed tree first (self-test); a failing
  self-test is a finding.

EXIT STATUS
  0 - every file clean
  1 - at least one finding, one line per finding on stdout

Toolbox:  gracefoReading v1.0.0
Created:  2026-09-06
Author:   Matthias Weigelt with support of Anthropic Claude
          Claude Opus 5, 2026-09-06
"""

import argparse
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mfile import comment_inside_decl, help_span      # noqa: E402

SKIP_DIRS = {'.git', '.github', 'artifacts', 'html', 'docs'}
STAMP = '%   Toolbox:  gracefoReading'
NETWORK = re.compile(r'\b(websave|webread|webwrite|urlread|urlwrite)\b'
                     r'|matlab\.net\.http|\bftp\(')
# The one file allowed to touch the network (2.3.0), '/'-separated,
# relative to the repository root.
NETWORK_ALLOWED = {'+gracefoReading/+internal/isdcTransport.m'}


def source_files(root):
    """Every .m file below `root`, excluding generated and VCS folders.

    INPUT
      root  - str, directory to walk.

    OUTPUT
      out   - list[str], [N], absolute paths, sorted for stable output.
    """
    out = []
    for base, dirs, names in os.walk(root):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        out += [os.path.join(base, n) for n in names if n.endswith('.m')]
    return sorted(out)


def check(path, rel=''):
    """Findings for one source file.

    INPUT
      path     - str, path to an .m file.
      rel      - str, its path relative to the repository root, '/'-
                 separated; decides the network-call exemption.

    OUTPUT
      findings - list[str], [K], human-readable, empty when clean.
    """
    with open(path, encoding='utf-8') as fh:
        lines = fh.read().split('\n')
    if not lines:
        return []
    out = []

    for i in comment_inside_decl(lines):
        out.append(f'line {i + 1}: comment inside a continued declaration '
                   f'- MATLAB cannot parse this file')

    nstamp = sum(1 for ln in lines if ln.startswith(STAMP))
    if nstamp > 1:
        out.append(f'{nstamp} provenance stamps - the file carries more '
                   f'than one help block')

    is_function = lines[0].lstrip().startswith(('function', 'classdef'))
    first, stop = help_span(lines)
    if is_function and stop == first:
        out.append('no help block')

    for i, ln in enumerate(lines if rel not in NETWORK_ALLOWED else []):
        m = NETWORK.search(ln)
        if m:
            out.append(f'line {i + 1}: network call "{m.group(0)}" - '
                       f'only {sorted(NETWORK_ALLOWED)[0]} may (D1, 2.3.0)')

    return out


DEEP_TAGS = {'realdata', 'speed'}
TAGS = re.compile(r"TestTags\s*=\s*\{([^}]*)\}")
REPRESENTATIVE = re.compile(r'%\s*Representative:\s*(\w+)/(\w+)')


def test_methods(path):
    """The test methods of one class file, with their tags.

    INPUT
      path  - str, a tests/*.m file.

    OUTPUT
      out   - dict[str, (set[str], list[str])], method name to (tags of
              its class and its methods block, the lines of its body).
              Empty for a file that is not a classdef test.
    """
    with open(path, encoding='utf-8') as fh:
        lines = fh.read().split('\n')
    if not lines or not lines[0].lstrip().startswith('classdef'):
        return {}
    m = TAGS.search(lines[0])
    class_tags = set(re.findall(r"'(\w+)'", m.group(1))) if m else set()
    out, tags, current = {}, None, None
    for ln in lines[1:]:
        stripped = ln.strip()
        if re.match(r'methods\b', stripped):
            current = None
            if re.search(r'\bTest\b', stripped):
                t = TAGS.search(stripped)
                tags = class_tags | (set(re.findall(r"'(\w+)'", t.group(1)))
                                     if t else set())
            else:
                tags = None
            continue
        f = re.match(r'function\s+(?:\[[^\]]*\]\s*=\s*|\w+\s*=\s*)?(\w+)', stripped)
        if f and tags is not None and ln.startswith(' ' * 8) \
                and not ln.startswith(' ' * 9):
            current = f.group(1)
            out[current] = (tags, [])
            continue
        if current is not None:
            out[current][1].append(ln)
    return out


def tier_findings(tests_dir):
    """Check 5: every deep test names an existing fast representative.

    INPUT
      tests_dir - str, the tests folder.

    OUTPUT
      out       - list[(str, str)], (file name, finding).
    """
    suites = {}
    for name in sorted(os.listdir(tests_dir)):
        if name.endswith('.m'):
            suites[name[:-2]] = test_methods(os.path.join(tests_dir, name))
    out = []
    for cls, methods in suites.items():
        for meth, (tags, body) in methods.items():
            deep = tags & DEEP_TAGS
            if len(deep) > 1:
                out.append((cls + '.m', f'{meth}: tagged {sorted(deep)} - '
                            f'a test is in exactly one tier (D-27)'))
            if not deep:
                continue
            reps = [REPRESENTATIVE.search(ln) for ln in body]
            reps = [r for r in reps if r]
            if not reps:
                out.append((cls + '.m', f'{meth}: a {sorted(deep)[0]} test '
                            f'names no "% Representative: <class>/<method>" (D-27)'))
                continue
            for r in reps:
                rc, rm = r.group(1), r.group(2)
                target = suites.get(rc, {}).get(rm)
                if target is None:
                    out.append((cls + '.m', f'{meth}: its representative '
                                f'{rc}/{rm} does not exist'))
                elif target[0] & DEEP_TAGS:
                    out.append((cls + '.m', f'{meth}: its representative '
                                f'{rc}/{rm} is not in the fast tier'))
    return out


def tier_selftest():
    """Check 5 must fire on each defect and stay silent on a clean tree.

    OUTPUT
      ok - bool, True when every constructed case behaves.
    """
    import tempfile
    fast = ("classdef tFast < matlab.unittest.TestCase\n"
            "    methods (Test)\n        function testA(tc)\n"
            "        end\n    end\nend\n")
    deep = ("classdef (TestTags = {'realdata'}) tDeep < matlab.unittest.TestCase\n"
            "    methods (Test)\n        function testFull(tc)\n"
            "            %s\n        end\n    end\nend\n")
    cases = {
        'clean': ('% Representative: tFast/testA', 0),
        'missing': ('x = 1;', 1),
        'unknown': ('% Representative: tFast/testNope', 1),
        'deep representative': ('% Representative: tDeep/testFull', 1),
    }
    ok = True
    for label, (line, want) in cases.items():
        with tempfile.TemporaryDirectory() as d:
            with open(os.path.join(d, 'tFast.m'), 'w', encoding='utf-8') as fh:
                fh.write(fast)
            with open(os.path.join(d, 'tDeep.m'), 'w', encoding='utf-8') as fh:
                fh.write(deep % line)
            got = len(tier_findings(d))
        if got != want:
            print(f'sourceIntegrity: check 5 self-test "{label}": '
                  f'{got} finding(s), expected {want}')
            ok = False
    with tempfile.TemporaryDirectory() as d:
        with open(os.path.join(d, 'tTwo.m'), 'w', encoding='utf-8') as fh:
            fh.write("classdef (TestTags = {'realdata'}) tTwo < matlab.unittest.TestCase\n"
                     "    methods (Test, TestTags = {'speed'})\n"
                     "        function testB(tc)\n        end\n    end\nend\n")
        if not any('exactly one tier' in f for _, f in tier_findings(d)):
            print('sourceIntegrity: check 5 self-test "two tiers": not refused')
            ok = False
    return ok


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--root', default=os.path.dirname(
        os.path.dirname(os.path.abspath(__file__))),
        help='repository root; derived from __file__ by default')
    args = ap.parse_args(argv)

    files = source_files(args.root)
    nbad = 0
    for path in files:
        rel = os.path.relpath(path, args.root)
        for finding in check(path, rel.replace(os.sep, '/')):
            print(f'{rel}: {finding}')
            nbad += 1

    if not tier_selftest():
        nbad += 1
    for name, finding in tier_findings(os.path.join(args.root, 'tests')):
        print(f'tests/{name}: {finding}')
        nbad += 1

    print(f'sourceIntegrity: {len(files)} files, {nbad} finding(s)')
    return 1 if nbad else 0


if __name__ == '__main__':
    sys.exit(main())
