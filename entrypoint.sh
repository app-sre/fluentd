#!/bin/sh
set -eu

# Raise soft RLIMIT_NOFILE from the RHEL 9 / CRI-O 1024 default to align with
# upstream Fluentd's 65536 recommendation and prevent EMFILE/EBUSY deadlocks
# when file-buffered outputs (e.g., S3, Splunk) accumulate queued chunks.
NOFILE_LIMIT="${FLUENTD_NOFILE_LIMIT:-65536}"

case "$NOFILE_LIMIT" in
  ''|*[!0-9]*)
    echo "entrypoint: invalid FLUENTD_NOFILE_LIMIT='$NOFILE_LIMIT'; keeping existing soft limit" >&2
    ;;
  *)
    if [ "$NOFILE_LIMIT" -gt 0 ]; then
      HARD_LIMIT="$(ulimit -Hn 2>/dev/null || echo "")"
      case "$HARD_LIMIT" in
        ''|*[!0-9]*)
          ;;
        *)
          if [ "$NOFILE_LIMIT" -gt "$HARD_LIMIT" ]; then
            NOFILE_LIMIT="$HARD_LIMIT"
          fi
          ;;
      esac
      ulimit -Sn "$NOFILE_LIMIT" 2>/dev/null || true
    fi
    ;;
esac

exec "$@"
