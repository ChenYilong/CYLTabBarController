#!/usr/bin/env python3
"""[EN] Fails when a docs/*.check.js, or the React Native or Flutter tests, are run by no workflow. Run: python3 scripts/check-ci-runs-doc-checks.py
[CN] 某个 docs/*.check.js，或 React Native、Flutter 的测试没有任何工作流运行时失败。"""
import glob
import os
import re
import sys

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
workflows, each = "", []
for path in sorted(glob.glob(".github/workflows/*.yml")):
    with open(path, encoding="utf-8") as file:
        # [EN] A commented line runs nothing. [CN] 注释行不会运行任何内容。
        each.append("".join(line for line in file if not line.lstrip().startswith("#")))
workflows = "".join(each)
# [EN] The wrapper tests: one workflow names the package folder and runs the command. [CN] 封装层测试：同一工作流写明包目录并运行命令。
SUITES = {"CrossPlatform/flutter_cyltabbar": r"^\s*flutter test\s*$", "CrossPlatform/react-native-cyltabbar": r"^\s*node node_modules/jest/bin/jest\.js\s*$"}
checks = sorted(path.replace("\\", "/") for path in glob.glob("docs/*.check.js"))
missing = [path for path in checks if not re.search(r"\bnode " + re.escape(path) + r"(\s|$)", workflows)]
for path in missing:
    print("no workflow runs: node " + path)
suites = [folder for folder, command in SUITES.items()
          if not any(re.search("working-directory: " + re.escape(folder) + r"\s*$", text, re.M) and re.search(command, text, re.M) for text in each)]
for folder in suites:
    print("no workflow runs the tests of " + folder)
print("%d document check(s), %d not run in CI" % (len(checks), len(missing)))
sys.exit(1 if missing or suites or not checks else 0)
