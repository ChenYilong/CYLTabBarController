#!/bin/bash
# Usage: scripts/test-ci-changes.sh
#
# [EN] Tests scripts/ci-changes.sh in a throw-away repository, with a stand-in `gh` that reports the commits in GREEN_SHAS as successful.
#      For the commits in SUMMARY_SHAS, LINTED_SHAS or NAMED_SHAS the stand-in answers with job lists and runs the script's own `jq`
#      filter on them, so `jq` is required. The gate cases also run `python3 -I scripts/ci-workflow-structure.py`, so `python3` is required too.
#      The merge cases come from CYLSearchViewController pull request 24 (a merge hides the green pull request head).
# [CN] 在一次性仓库中测试 scripts/ci-changes.sh，用替身 `gh` 把 GREEN_SHAS 中的提交报告为成功。合并用例来自 CYLSearchViewController PR 24。
#      对 SUMMARY_SHAS、LINTED_SHAS、NAMED_SHAS 中的提交，替身返回 job 列表并用 `jq` 执行脚本本身的过滤表达式，因此需要 `jq`。门禁用例还运行 `python3 -I scripts/ci-workflow-structure.py`，所以也需要 `python3`。
set -u
command -v jq > /dev/null || { echo "error: jq is required: the stand-in gh runs the job filter of ci-changes.sh with it" >&2; exit 2; }
command -v python3 > /dev/null || { echo "error: python3 is required: the gate cases read the workflow with scripts/ci-workflow-structure.py" >&2; exit 2; }
SRC="$(cd "$(dirname "$0")" && pwd)"
# [EN] WORKFLOW is made absolute here, because the test changes directory before it reads the file. [CN] 这里先把 WORKFLOW 转为绝对路径，因为测试在读取该文件之前会切换目录。
WORKFLOW="${WORKFLOW:-$SRC/../.github/workflows/ios.yml}"
WORKFLOW="$(cd "$(dirname "$WORKFLOW")" && pwd)/$(basename "$WORKFLOW")"
T="$(mktemp -d "${TMPDIR:-/tmp}/cyl-ci-test.XXXXXX")"
trap 'rm -rf "$T"' EXIT
# [EN] The stand-in gh writes here when the job filter gives no number: a failed lookup would run CI, which is also the expected answer of some cases. [CN] 过滤表达式没有给出数字时，替身 gh 写入此文件：查询失败会运行 CI，而这也是部分用例的期望值，会让用例空过。
export GH_MARK="$T/gh-mark"
mkdir -p "$T/bin" "$T/repo/scripts" "$T/repo/docs" "$T/repo/Sources"
cat > "$T/bin/gh" <<'EOG'
#!/bin/bash
[[ -n "${GH_FAIL:-}" ]] && exit 1
case "$2" in
  *head_sha=*) c="${2#*head_sha=}"; c="${c%%&*}"; grep -qx "$c" <<<"${GREEN_SHAS:-}" && echo "$c" ;;
  */jobs*) c="${2#*actions/runs/}"; c="${c%%/*}"
    if grep -qx "$c" <<<"${SUMMARY_SHAS:-}"$'\n'"${LINTED_SHAS:-}"; then
      language=skipped; grep -qx "$c" <<<"${LINTED_SHAS:-}" && language=success
      printf '{"jobs":[{"name":"changes (documents only?)","conclusion":"success"},{"name":"lint swift","conclusion":"%s"},{"name":"lint summary","conclusion":"success"}]}' "$language" | jq "$4"
    elif grep -qx "$c" <<<"${NAMED_SHAS:-}"; then
      n="$(jq -n --arg n "$NAMED_JOB" '{jobs: [{name: "changes (documents only?)", conclusion: "success"}, {name: $n, conclusion: "success"}]}' | jq "$4")"
      [[ "$n" =~ ^[0-9]+$ ]] || { echo "$NAMED_JOB: $n" >> "$GH_MARK"; exit 1; }
      echo "$n"
    elif grep -qx "$c" <<<"${SKIPPED_SHAS:-}"; then echo 0; else echo 1; fi ;;
esac
exit 0
EOG
chmod +x "$T/bin/gh"
cp "$SRC/ci-changes.sh" "$SRC/ci-docs-only.sh" "$T/repo/scripts/"
cd "$T/repo" || exit 1
git init -q . && git config user.name t && git config user.email t@example.com && git config commit.gpgsign false && git config core.hooksPath /dev/null
commit() { local message="$1"; git add -A && git commit -q -m "$message" && git rev-parse HEAD; }
fail=0
decide() { # name expected env...
    local name="$1" want="code=$2" got; shift 2
    got="$(env PATH="$T/bin:$PATH" GITHUB_REPOSITORY=x/y GITHUB_EVENT_NAME=push "$@" bash scripts/ci-changes.sh ios.yml 2> /dev/null)"
    if [[ "$got" = "$want" ]]; then echo "ok   $name: $got"; else echo "FAIL $name: $got, want $want"; fail=1; fi
}
echo a > Sources/A.swift; echo r > README.md; TB="$(commit base)"
echo b >> README.md; D1="$(commit docs)"
echo b >> Sources/A.swift; C1="$(commit code)"
decide "documents after a green commit" false HEAD_SHA="$D1" BEFORE="$TB" GREEN_SHAS="$TB"
decide "code after a green commit" true HEAD_SHA="$C1" BEFORE="$D1" GREEN_SHAS="$D1"
decide "documents after an untested code commit" true HEAD_SHA="$C1" GREEN_SHAS="$TB"
git checkout -q -b docs-pr "$C1"; echo c >> README.md; P="$(commit docs-pr)"
decide "documents-only pull request, base without a green run" false HEAD_SHA="$P" BASE_SHA="$C1" GREEN_SHAS="" GITHUB_EVENT_NAME=pull_request
git checkout -q -b pr2 "$TB"; echo q >> Sources/A.swift; PRH="$(commit pr-code)"
git checkout -q -b base2 "$TB"; git merge -q --no-ff -m merge-same pr2; MSAME="$(git rev-parse HEAD)"
decide "a merge with the same files as its green pull request head" false HEAD_SHA="$MSAME" BEFORE="$TB" GREEN_SHAS="$PRH
$TB"
git checkout -q -b base3 "$TB"; echo q >> README.md; commit base-docs > /dev/null; git merge -q --no-ff -m merge-docs pr2; MDOCS="$(git rev-parse HEAD)"
echo q > docs/a.md; PR3="$(commit docs-on-merge)"
decide "documents on top of a merge without a run, green second parent" false HEAD_SHA="$PR3" BEFORE="$MDOCS" GREEN_SHAS="$PRH
$TB"
git checkout -q -b base4 "$TB"; echo q > Sources/B.swift; commit base-code > /dev/null; git merge -q --no-ff -m merge-code pr2; MCODE="$(git rev-parse HEAD)"
decide "a merge that adds base code to the green pull request head" true HEAD_SHA="$MCODE" GREEN_SHAS="$PRH
$TB"
# [EN] A documents-only pull request on untested code skips every job and its run still ends in success. That run tested nothing, so it must
#      not serve as a reference after the merge. [CN] 全部任务跳过的运行也以成功结束，但什么都没测，不能当参照。
git checkout -q -b red "$TB"; echo red >> Sources/A.swift; RED="$(commit untested-code)"
git checkout -q -b docs-on-red; echo s >> README.md; SK="$(commit skipped-docs)"
git checkout -q red; git merge -q --no-ff -m merge-skipped docs-on-red; MSK="$(git rev-parse HEAD)"
decide "a skip-only run is not a reference (merge of a docs PR onto untested code)" true HEAD_SHA="$MSK" BEFORE="$RED" GREEN_SHAS="$SK
$TB" SKIPPED_SHAS="$SK"
# [EN] The summary job `lint summary` of lint.yml also succeeds when every language job was skipped; it tests nothing. These two cases run the
#      script's own jq filter. [CN] lint.yml 的汇总 job `lint summary` 在语言 job 全部跳过时同样成功，但什么都没测。这两个用例执行脚本本身的 jq 过滤。
decide "a run where only the lint summary job succeeded is not a reference" true HEAD_SHA="$D1" BEFORE="$TB" GREEN_SHAS="$TB" SUMMARY_SHAS="$TB"
decide "a run with a language job beside the summary job is a reference" false HEAD_SHA="$D1" BEFORE="$TB" GREEN_SHAS="$TB" LINTED_SHAS="$TB"
# [EN] Both lists at once: the stand-in must still tell the two commits apart. [CN] 两个列表同时给出时替身仍须区分两个提交。
decide "a summary-only commit stays no reference when another commit linted" true HEAD_SHA="$D1" BEFORE="$TB" GREEN_SHAS="$TB" SUMMARY_SHAS="$TB" LINTED_SHAS="$D1"
# [EN] Only that exact name is left out: a job named `lint`, or `SwiftPM lint` (the job `lint` of ios.yml), counts as any other.
# [CN] 只排除这个确切名称：名为 `lint` 或 `SwiftPM lint`（ios.yml 的 `lint` job）的 job 与其他 job 一样计入。
# [EN] Names that only look like the gate (not the same start) are ordinary jobs. [CN] 只是看起来像门禁的名称（开头不同）是普通 job。
for job in "lint" "SwiftPM lint" "Merge queue check" "Re-check Merge conflicts"; do
    decide "a run whose only success is the job '$job' is a reference" false HEAD_SHA="$D1" BEFORE="$TB" GREEN_SHAS="$TB" NAMED_SHAS="$TB" NAMED_JOB="$job"
done
# [EN] The gate `Merge conflicts` (ios.yml, rule 25 of ci-cd.md) succeeds when the base merges, also when every other job was skipped; it
#      tests no code, so it never makes a run a reference. The name is matched as a prefix, so a copy named `Merge conflicts (<workflow>)` in another workflow counts as the gate too.
# [CN] 门禁 `Merge conflicts`（ios.yml，ci-cd.md 规则 25）在基准分支能合并时就成功，其他 job 全部跳过时也一样；它不测试代码，所以不能让运行成为参照。
#      按前缀匹配名称，因此其他 workflow 中名为 `Merge conflicts (<workflow>)` 的副本同样算门禁。
# [EN] The name is read from ios.yml (job `conflict-gate`), not typed here: renaming the job without the prefix in ci-changes.sh turns these cases red.
#      WORKFLOW=<file> tests a copy; the name is read by scripts/ci-workflow-structure.py (any indent, quotes stripped). [CN] 名称从 ios.yml（job `conflict-gate`）读取而不是在此手写：改了 job 名称而没有改 ci-changes.sh 中的前缀，这些用例会变红。
#      WORKFLOW=<文件> 用于测试副本。
GATE_NAME="$(python3 -I "$SRC/ci-workflow-structure.py" < "$WORKFLOW" 2> "$T/structure.err" | jq -r .gate_name 2> /dev/null)"
if [[ -z "$GATE_NAME" ]]; then echo "FAIL the job conflict-gate has no name in $WORKFLOW: $(cat "$T/structure.err")"; fail=1; fi
for job in "$GATE_NAME" "$GATE_NAME (android.yml)"; do
    decide "a run whose only success is the gate '$job' is not a reference" true HEAD_SHA="$D1" BEFORE="$TB" GREEN_SHAS="$TB" NAMED_SHAS="$TB" NAMED_JOB="$job"
done
if [[ -s "$GH_MARK" ]]; then echo "FAIL the job filter gave no number: $(cat "$GH_MARK")"; fail=1; else echo "ok   the job filter gave a number for every job list"; fi
# [EN] Each alone: stop at the first green commit, and an identical tree. [CN] 单独覆盖：停在第一个绿色提交；文件树相同。
git checkout -q -b rv "$TB"; echo x >> Sources/A.swift; X="$(commit x)"; git revert --no-edit "$X" > /dev/null; echo z >> README.md; Z="$(commit docs-after-revert)"
decide "an older green commit with the same code behind a newer green one with other code" false HEAD_SHA="$Z" GREEN_SHAS="$X
$TB"
git commit -q --allow-empty -m empty; E="$(git rev-parse HEAD)"
decide "the same files as a green commit (empty commit)" false HEAD_SHA="$E" BEFORE="$Z" GREEN_SHAS="$Z"
reason="$(env PATH="$T/bin:$PATH" GITHUB_REPOSITORY=x/y GITHUB_EVENT_NAME=push GH_FAIL=1 HEAD_SHA="$D1" bash scripts/ci-changes.sh ios.yml 2>&1)"
case "$reason" in *"lookups failed: unknown"*code=true*) echo "ok   a failed lookup is reported as unknown and runs CI" ;; *) echo "FAIL failed lookup: $reason"; fail=1 ;; esac
exit "$fail"
