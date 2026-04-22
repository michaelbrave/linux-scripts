#!/usr/bin/env bash
set -euo pipefail

LOGFILE="/home/mike/boot-efi-health.log"
CHECK="/home/mike/boot-efi-health-check.sh"
EFI_WARN="${1:-70}"
BOOT_WARN="${2:-80}"
BOOT_MB="${3:-1200}"

stamp="$(date -Is)"
{
  echo "===== run $stamp ====="
  if "$CHECK" "$EFI_WARN" "$BOOT_WARN" "$BOOT_MB"; then
    echo "Wrapper result: OK"
    exit 0
  else
    rc=$?
    echo "Wrapper result: FAIL (exit=$rc)"

    # Desktop notification (works when user session bus exists)
    uid="$(id -u)"
    export DISPLAY="${DISPLAY:-:0}"
    export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${uid}/bus"

    summary="Boot/EFI ALERT on $(hostname)"
    body="Threshold exceeded. Check: $LOGFILE"

    if command -v notify-send >/dev/null 2>&1 && [[ -S "/run/user/${uid}/bus" ]]; then
      notify-send -u critical "$summary" "$body" || true
    fi

    exit "$rc"
  fi
} >> "$LOGFILE" 2>&1
