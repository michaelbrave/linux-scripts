#!/usr/bin/env bash
set -euo pipefail

EFI_MOUNT="/boot/efi"
BOOT_MOUNT="/boot"
EFI_WARN_PCT="${1:-70}"
BOOT_WARN_PCT="${2:-80}"
BOOT_WARN_MB="${3:-1200}"

now="$(date -Is)"
alerts=0
echo "[$now] Boot/EFI health check"

# -------- EFI check --------
if [[ -d "$EFI_MOUNT" ]]; then
  efi_use_pct=$(df -P "$EFI_MOUNT" | awk 'NR==2 {gsub("%","",$5); print $5}')
  efi_used=$(df -h "$EFI_MOUNT" | awk 'NR==2 {print $3}')
  efi_avail=$(df -h "$EFI_MOUNT" | awk 'NR==2 {print $4}')
  efi_size=$(df -h "$EFI_MOUNT" | awk 'NR==2 {print $2}')
  echo "EFI: ${efi_use_pct}% used (used=${efi_used}, avail=${efi_avail}, size=${efi_size})"
  du -h --max-depth=3 "$EFI_MOUNT" 2>/dev/null | sort -h | tail -n 15
  if (( efi_use_pct >= EFI_WARN_PCT )); then
    echo "ALERT: EFI usage ${efi_use_pct}% >= ${EFI_WARN_PCT}%"
    alerts=$((alerts+1))
  else
    echo "OK: EFI usage below ${EFI_WARN_PCT}%"
  fi
else
  echo "EFI mount $EFI_MOUNT not found"
fi

echo

# -------- /boot check --------
if [[ -d "$BOOT_MOUNT" ]]; then
  boot_src=$(findmnt -n -o SOURCE "$BOOT_MOUNT" 2>/dev/null || true)
  root_src=$(findmnt -n -o SOURCE / 2>/dev/null || echo "unknown")
  [[ -z "$boot_src" ]] && boot_src="$root_src"

  boot_total_mb=$(du -sm "$BOOT_MOUNT" 2>/dev/null | awk '{print $1}')
  boot_total_mb=${boot_total_mb:-0}

  vmlinuz_count=$(find "$BOOT_MOUNT" -maxdepth 1 -type f -name 'vmlinuz-*' | wc -l)
  initrd_count=$(find "$BOOT_MOUNT" -maxdepth 1 -type f -name 'initrd.img-*' | wc -l)

  echo "/boot source: ${boot_src}"
  echo "/ source:     ${root_src}"
  echo "/boot dir size: ${boot_total_mb}MB (warn >= ${BOOT_WARN_MB}MB)"
  echo "kernel images: vmlinuz=${vmlinuz_count}, initrd=${initrd_count}"

  if [[ "$boot_src" != "$root_src" && "$boot_src" != "unknown" ]]; then
    boot_use_pct=$(df -P "$BOOT_MOUNT" | awk 'NR==2 {gsub("%","",$5); print $5}')
    boot_used=$(df -h "$BOOT_MOUNT" | awk 'NR==2 {print $3}')
    boot_avail=$(df -h "$BOOT_MOUNT" | awk 'NR==2 {print $4}')
    boot_size=$(df -h "$BOOT_MOUNT" | awk 'NR==2 {print $2}')
    echo "/boot fs usage: ${boot_use_pct}% (used=${boot_used}, avail=${boot_avail}, size=${boot_size})"
    if (( boot_use_pct >= BOOT_WARN_PCT )); then
      echo "ALERT: /boot filesystem usage ${boot_use_pct}% >= ${BOOT_WARN_PCT}%"
      alerts=$((alerts+1))
    else
      echo "OK: /boot filesystem usage below ${BOOT_WARN_PCT}%"
    fi
  else
    echo "/boot is not a separate filesystem; using directory-size threshold instead."
  fi

  if (( boot_total_mb >= BOOT_WARN_MB )); then
    echo "ALERT: /boot directory size ${boot_total_mb}MB >= ${BOOT_WARN_MB}MB"
    alerts=$((alerts+1))
  else
    echo "OK: /boot directory size below ${BOOT_WARN_MB}MB"
  fi

  echo "Largest files in /boot:"
  find "$BOOT_MOUNT" -maxdepth 1 -type f -printf '%s %p\n' | sort -n | tail -n 12 | awk '{printf "  %.1f MB  %s\n", $1/1024/1024, $2}'
else
  echo "/boot not found"
fi

echo
echo "Tip cleanup command: sudo apt autoremove --purge -y"

if (( alerts > 0 )); then
  echo "RESULT: FAIL (${alerts} alert(s))"
  exit 2
fi

echo "RESULT: OK"
exit 0
