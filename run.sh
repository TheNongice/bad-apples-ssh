#!/usr/bin/env bash

set -euo pipefail
export TERM="${TERM:-xterm-256color}"

case "${SSH_ORIGINAL_COMMAND:-}" in
  "")
    # Normal interactive SSH session with no remote command
    ;;
  *)
    # Blocks scp, sftp, rsync, and any other remote command
    echo "scp and remote commands are not allowed." >&2
    exit 1
    ;;
esac

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
speed="${1:-1.0}"
dir="$SCRIPT_DIR/frames-ascii"

total_frames=6572
target_us=$(awk "BEGIN {printf \"%.0f\", (219000000 / $speed)}")
frame_us=$(( target_us / total_frames ))

printf '\033[?25l\033[2J'
trap 'printf "\033[?25h\033[0m\033[2J\033[H"' EXIT

now_us() {
  local t=$EPOCHREALTIME
  local sec=${t%.*}
  local frac=${t#*.}
  printf '%s' "$(( 10#$sec * 1000000 + 10#${frac:0:6} ))"
}

start_us=$(now_us)
frame=0

while IFS= read -r -d '' file; do
  if [ -f "$file" ]; then
    target_frame_us=$(( start_us + (frame + 1) * frame_us ))

    printf '\033[H'
    cat "$file" 2>/dev/null || true

    current_us=$(now_us)
    diff_us=$(( target_frame_us - current_us ))

    if (( diff_us > 0 )); then
      printf -v sleep_sec '%d.%06d' $(( diff_us / 1000000 )) $(( diff_us % 1000000 ))
      sleep "$sleep_sec" 2>/dev/null || true
    fi

    ((++frame))
  fi
done < <(find "$dir" -maxdepth 1 -type f -print0 2>/dev/null | sort -z -V)
