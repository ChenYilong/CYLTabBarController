#!/bin/sh
# Tests of scripts/check-ios-public-api.sh, compare step only (no Xcode). Run: sh scripts/test-check-ios-public-api.sh
# [EN] The names file is made from the real list, so every listed name counts as declared; each case then changes a
#      throwaway copy.
# [CN] 名称文件由真实清单生成，即清单中的名称都视为已声明；每个用例再修改一个临时副本。
set -u
cd "$(dirname "$0")/.." || exit 1
T="$(mktemp -d "${TMPDIR:-/tmp}/cyl-api.XXXXXX")"; trap 'rm -rf "$T"' EXIT
pass=0; failn=0
expect() { # name, wanted exit, then the command
  name="$1"; want="$2"; shift 2
  "$@" > "$T/out" 2>&1; got=$?
  if [ "$got" = "$want" ]; then pass=$((pass+1)); else failn=$((failn+1)); echo "FAIL: $name (exit $got, wanted $want)"; cat "$T/out"; fi
}
python3 -I - scripts/ios-public-api.json scripts/ios-public-api-allowlist.txt "$T" <<'PY' || exit 1
import json, sys
listed, allow, out = sys.argv[1:]
data = json.load(open(listed, encoding='utf-8'))
skip = {tuple('' if f == '-' else f for f in line.split('#')[0].split())
        for line in open(allow, encoding='utf-8') if line.strip() and not line.startswith('#')}
with open(out + '/names', 'w', encoding='utf-8') as names:
    for row in data['symbols']:
        kind, owner, name = row['kind'], (row.get('owner') or '').split('(')[0], row['name']
        if kind not in ('method', 'property'):
            owner, name = '', name.rstrip('()')
        if kind != 'category' and (kind, owner, name) not in skip:
            names.write('%s\t%s\t%s\n' % (kind, owner or 'AnyOwner' if kind in ('method', 'property') else '', name))


def copy(name, *rows):
    with open('%s/%s.json' % (out, name), 'w', encoding='utf-8') as handle:
        json.dump({'symbols': data['symbols'] + [dict(zip(('kind', 'owner', 'name'), r)) for r in rows]}, handle)


copy('invented', ('method', 'CYLTabBarController', '-cyl_inventedName'))
copy('category', ('category', 'CYLTabBarController', 'CYLInventedCategory'))
copy('member', ('method', 'CYLInventedChild', '-cyl_inherited'))
copy('sdk', ('property', 'UITabBar', 'cyl_onView'))
copy('sign', ('method', 'CYLInventedParent', '+cyl_inherited'))
copy('swiftonly', ('property', 'CYLInventedOwner', 'cyl_swiftOnly'))
PY
check() { sh scripts/check-ios-public-api.sh --names "$T/names" "$@"; }
printf 'method\tCYLInventedParent\t-cyl_inherited\n' >> "$T/names"
expect 'the list as it is passes'              0 check
expect 'an invented name fails'                1 check --list "$T/invented.json"
if grep -q -- 'method CYLTabBarController -cyl_inventedName' "$T/out"; then pass=$((pass+1)); else failn=$((failn+1)); echo "FAIL: the missing name is printed"; fi
{ cat scripts/ios-public-api-allowlist.txt; echo 'method CYLTabBarController -cyl_inventedName # test'; } > "$T/allow"
expect 'an allowlisted name passes'            0 check --list "$T/invented.json" --allow "$T/allow"
echo 'method CYLTabBarController -cyl_inventedName' > "$T/noreason"
expect 'an allowlist line needs a reason'      2 check --allow "$T/noreason"
expect 'category rows are not checked'         0 check --list "$T/category.json"
expect 'a member of no parent fails'           1 check --list "$T/member.json"
printf 'inherits\tCYLInventedChild\tCYLInventedParent\n' >> "$T/names"
expect 'a member of the parent passes'         0 check --list "$T/member.json"
expect '"+" is not satisfied by "-"'           1 check --list "$T/sign.json"
printf 'property\tUIView\tcyl_onView\n' >> "$T/names"
expect 'a member of an SDK superclass passes'  0 check --list "$T/sdk.json"
printf 'swift\tCYLInventedOwner\tcyl_swiftOnly\n' >> "$T/names"
expect 'a Swift-only name passes'              0 check --list "$T/swiftonly.json"
if grep -q -- 'Swift only, not visible to Objective-C: property CYLInventedOwner cyl_swiftOnly' "$T/out"; then pass=$((pass+1)); else failn=$((failn+1)); echo "FAIL: the Swift-only name is printed"; fi
expect 'help'                                  0 check --help
expect 'unknown option'                        2 check --nope
expect 'no build output is an error'           2 sh scripts/check-ios-public-api.sh --derived-data "$T/none" --out "$T/out.d"
echo "check-ios-public-api: $pass passed, $failn failed"
[ "$failn" = 0 ]
