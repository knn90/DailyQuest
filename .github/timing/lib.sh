failed=0
timed() {
  local name=$1 dir=$2; shift 2
  local start=$SECONDS code=0
  (cd "$dir" && "$@") > "$RUNNER_TEMP/$name.log" 2>&1 || code=$?
  echo "TIMING | $name | $((SECONDS - start)) s | exit $code" | tee -a "$GITHUB_STEP_SUMMARY"
  grep -E "Test run with|Executed [0-9]+ test|actionable tasks" "$RUNNER_TEMP/$name.log" | tail -3 | sed "s/^/COUNT | $name | /" || true
  echo "COUNT | $name | $(grep -cE "^Test case .* passed|^✔ Test .* passed" "$RUNNER_TEMP/$name.log") passed lines"
  if [ "$code" -ne 0 ]; then
    failed=1
    grep -nE "error:|failed on|✘|FAILED|went wrong|^e: |TEST FAILED" "$RUNNER_TEMP/$name.log" | sort -u -t: -k2 | head -60 || true
    tail -30 "$RUNNER_TEMP/$name.log"
  fi
}
machine() { echo "MACHINE | $1 | $(df -h / | awk 'NR==2{print $4}') disk free | $(sysctl -n hw.ncpu) cores | $(($(sysctl -n hw.memsize) / 1073741824)) GB memory | $(sysctl -n machdep.cpu.brand_string)"; }
