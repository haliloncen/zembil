#!/bin/zsh
# The tests, the same way on every Mac and on GitHub: built once, then every test target as a process of its own, many at
# a time. Inside a process one test after the other: they share its main thread, and at once they only keep each other
# waiting. A new folder Tests/<Name>Tests is found by itself.
#
# Usage: scripts/test.sh [options] [target ...]      (no target: all of them)
#   --mac         the owner's Mac before a release: also the tests that measure speed, and vim, less and htop in the real
#                 engine against the recorded bytes (docs/ci.md). They measure this Mac, so GitHub never runs them.
#   --slow        on the efficiency cores at background priority: a stand-in for GitHub's small machine
#   --no-build    run what was built last
#   --jobs N      targets at a time (default: one per CPU, at least 4; 4 with --slow)
# Never run here: AccountKitTests.RealKeychainTests, which writes test items into the login keychain
# (swift test --filter RealKeychainTests).
set -euo pipefail
cd "${0:A:h:h}"
mac=0 slow=0 build=1 jobs=0 targets=()
while (( $# )); do
  case $1 in
    --mac) mac=1; shift ;;
    --slow) slow=1; shift ;;
    --no-build) build=0; shift ;;
    --jobs) jobs=$2; shift 2 ;;
    -h|--help) sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "test.sh: unknown option $1" >&2; exit 2 ;;
    *) targets+=("$1"); shift ;;
  esac
done
if (( ! jobs )); then jobs=$(sysctl -n hw.ncpu); if (( slow || jobs < 4 )); then jobs=4; fi; fi
if (( build )); then swift build --build-tests --force-resolved-versions; fi
# The long ones first, so that none of them is left for the end.
long=(SmartCardKitTests SettingsKitTests SmartBenchTests AccountViewKitTests EngineKitTests NotchKitTests SplitKitTests TerminalPreviewTests UpdateKitTests ZembilMenuKitTests)
if (( ! ${#targets} )); then
  all=(Tests/*Tests(/:t))
  targets=(${long:*all} ${all:|long})
fi
skip='^(AccountKitTests\.RealKeychainTests/'
if (( mac )); then export ZEMBIL_SPEED=1; else skip+='|SmartBenchTests\.(FolderBenchTests|HoverBenchTests|SmartViewTests)/'; fi
skip+=')'
logs=$(mktemp -d "${TMPDIR:-/tmp}/zembil-tests.XXXXXX")
export logs skip slow
one() {
  local before=() code=0 start=$SECONDS
  (( slow )) && before=(taskpolicy -b)
  $before swift test --skip-build --ignore-lock --no-parallel --test-product "$1" --skip "$skip" > "$logs/$1.log" 2>&1 || code=$?
  # A target that ran no test did not pass.
  local summary=$(grep -aE '^. Test run with [1-9][0-9]* tests? in ' "$logs/$1.log" | tail -1 || true)
  [[ $code != 0 || -n $summary ]] || code=70
  printf '%s %4d s  %s: %s\n' "$([[ $code == 0 ]] && echo ok || echo FAILED)" $((SECONDS - start)) "$1" "${summary:-no test ran}"
  [[ $code == 0 ]] || touch "$logs/$1.failed"
}
SECONDS=0 running=0
for t in $targets; do
  while (( ${#jobstates} >= jobs )); do sleep 0.2; done
  one "$t" &
done
wait
failed=($logs/*.failed(N:t:r))
for t in $failed; do
  echo "\n== $t"
  grep -aE -A4 'recorded an issue|error:|Fatal|signal' "$logs/$t.log" | head -80 || true
  tail -3 "$logs/$t.log"
done
echo "\n${#targets} targets, ${#failed} failed, $SECONDS s (logs: $logs)"
(( ! ${#failed} ))
