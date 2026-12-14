#!/bin/bash
set -euo pipefail

# Raise soft RLIMIT_NOFILE from the RHEL 9 / CRI-O 1024 default to align with
# upstream Fluentd's 65536 recommendation and prevent EMFILE/EBUSY deadlocks
# when file-buffered outputs (e.g., S3, Splunk) accumulate queued chunks.
NOFILE_LIMIT="${FLUENTD_NOFILE_LIMIT:-65536}"

if [[ ! "$NOFILE_LIMIT" =~ ^[1-9][0-9]*$ ]]; then
  echo "entrypoint: invalid FLUENTD_NOFILE_LIMIT='$NOFILE_LIMIT'; keeping existing soft limit" >&2
else
  HARD_LIMIT="$(ulimit -Hn 2>/dev/null || true)"
  if [[ "$HARD_LIMIT" =~ ^[0-9]+$ ]] && (( NOFILE_LIMIT > HARD_LIMIT )); then
    NOFILE_LIMIT="$HARD_LIMIT"
  fi

  SOFT_NOW="$(ulimit -Sn 2>/dev/null || true)"
  if [[ "$SOFT_NOW" =~ ^[0-9]+$ ]] && (( SOFT_NOW < NOFILE_LIMIT )); then
    ulimit -Sn "$NOFILE_LIMIT" 2>/dev/null \
      || echo "entrypoint: failed to raise soft nofile from $SOFT_NOW to $NOFILE_LIMIT" >&2
  fi
fi

exec "$@"
