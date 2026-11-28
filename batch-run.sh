#!/usr/bin/env bash
# batch-run.sh — run steps sequentially, log everything, print little.
# Usage: batch-run.sh 'step1' 'step2' ... 
#   A step starting with "check:" is an assertion (e.g. 'check: test -f dist/app.js').
# Output: on success -> last step's tail only; on failure -> failing step + its tail.
set -u
LOG_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/batch-run/$(date +%Y%m%d-%H%M%S)-$$"
mkdir -p "$LOG_DIR"
TAIL_OK="${BATCH_TAIL_OK:-15}"
TAIL_FAIL="${BATCH_TAIL_FAIL:-40}"
n=0; total=$#
for step in "$@"; do
  n=$((n+1))
  log="$LOG_DIR/step$n.log"
  label="$step"
  [[ "$step" == check:* ]] && step="${step#check:}"
  bash -c "$step" >"$log" 2>&1
  rc=$?
  if [ $rc -ne 0 ]; then
    echo "FAIL step $n/$total (exit $rc): $label"
    echo "--- last $TAIL_FAIL lines ---"
    tail -n "$TAIL_FAIL" "$log"
    echo "--- logs: $LOG_DIR ---"
    echo "remaining steps not run: $((total-n))"
    exit $rc
  fi
done
echo "OK $total/$total steps"
echo "--- last step output (tail $TAIL_OK) ---"
tail -n "$TAIL_OK" "$LOG_DIR/step$total.log"
echo "--- logs: $LOG_DIR ---"
