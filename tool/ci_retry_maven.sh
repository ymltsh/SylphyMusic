#!/usr/bin/env bash
# Retry Maven Central rate limits only; compiler/signing failures still fail
# immediately. No repository, dependency version or trust changes.
set -uo pipefail
log="$(mktemp)"
trap 'rm -f -- "$log"' EXIT
for attempt in 1 2 3; do
  "$@" 2>&1 | tee "$log"
  status=$?
  if [[ "$status" -eq 0 ]]; then
    exit 0
  fi
  if [[ "$attempt" -eq 3 ]] ||
      ! grep -Eiq 'repo\.maven\.apache\.org.*(429|Too Many Requests)' "$log"; then
    exit "$status"
  fi
  delay=$((attempt * 30))
  echo "Maven Central rate limited the build; retrying after ${delay}s."
  sleep "$delay"
done
