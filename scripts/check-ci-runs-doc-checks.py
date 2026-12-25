#!/usr/bin/env python3
"""[EN] Fails when a docs/*.check.js is run by no workflow. Run: python3 scripts/check-ci-runs-doc-checks.py
[CN] 某个 docs/*.check.js 没有任何工作流运行时失败。"""
import glob
import os
import re
import sys

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
workflows = ""
for path in sorted(glob.glob(".github/workflows/*.yml")):
    with open(path, encoding="utf-8") as file:
        # [EN] A commented line runs nothing. [CN] 注释行不会运行任何内容。
        workflows += "".join(line for line in file if not line.lstrip().startswith("#"))
checks = sorted(path.replace("\\", "/") for path in glob.glob("docs/*.check.js"))
missing = [path for path in checks if not re.search(r"\bnode " + re.escape(path) + r"(\s|$)", workflows)]
for path in missing:
    print("no workflow runs: node " + path)
print("%d document check(s), %d not run in CI" % (len(checks), len(missing)))
sys.exit(1 if missing or not checks else 0)
