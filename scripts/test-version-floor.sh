#!/bin/sh
# Tests of scripts/version-floor.sh with local floor files (no network). Run: sh scripts/test-version-floor.sh
set -u
cd "$(dirname "$0")/.." || exit 1
T="$(mktemp -d "${TMPDIR:-/tmp}/cyl-floor.XXXXXX")"; trap 'rm -rf "$T"' EXIT
pass=0; failn=0
spec() { printf 'Pod::Spec.new do |s|\n  s.name = "X"\n  %s\n' "$1" > "$T/$2"; }   # the version is on line 3
expect() { # name, wanted exit (0|1), then the command
  name="$1"; want="$2"; shift 2
  "$@" >/dev/null 2>&1; got=$?
  if [ "$got" = "$want" ]; then pass=$((pass+1)); else failn=$((failn+1)); echo "FAIL: $name (exit $got, wanted $want)"; fi
}
spec 's.version      = "1.101.2"' ok.podspec
spec "  s.version = '1.101.2'" single.podspec
spec 's.version = "1.101.2" # note' junk.podspec
spec 's.homepage = "x"' nover.podspec
printf 'a\nb\n' > "$T/short.podspec"
chk() { VERSION_FLOOR_FILE="$T/$1" sh scripts/version-floor.sh check "$2"; }
expect 'equal passes'                    0 chk ok.podspec 1.101.2
expect 'higher patch passes'             0 chk ok.podspec 1.101.3
expect 'higher minor passes'             0 chk ok.podspec 1.102.0
expect 'higher major passes'             0 chk ok.podspec 2.0.0
expect 'lower patch fails'               1 chk ok.podspec 1.101.1
expect 'lower minor fails (numeric)'     1 chk ok.podspec 1.99.100
expect 'lower major fails (1.0.0)'       1 chk ok.podspec 1.0.0
expect 'single quotes are read'          0 chk single.podspec 1.101.2
expect 'trailing text is not a floor'    1 chk junk.podspec 1.101.2
expect 'no s.version on line 3 fails'    1 chk nover.podspec 9.9.9
expect 'file shorter than 3 lines fails' 1 chk short.podspec 9.9.9
expect 'missing floor file fails'        1 chk nope.podspec 9.9.9
expect 'malformed version fails'         1 chk ok.podspec 1.101
expect 'empty version fails'             1 chk ok.podspec ''
expect 'unreachable URL fails'           1 env VERSION_FLOOR_URL=http://127.0.0.1:9/none sh scripts/version-floor.sh check 9.9.9
out="$(VERSION_FLOOR_FILE="$T/ok.podspec" sh scripts/version-floor.sh floor 2>&1)"
if [ "$out" = "1.101.2" ]; then pass=$((pass+1)); else failn=$((failn+1)); echo "FAIL: floor prints 1.101.2 (got $out)"; fi
echo "version-floor: $pass passed, $failn failed"
[ "$failn" = 0 ]
