#!/usr/bin/env bash
set -euo pipefail

ESP="/boot/efi"
WARN_PCT="${1:-70}"

if [[ ! -d "$ESP" ]]; then
  echo "ERROR: $ESP not found"
  exit 1
fi

use_pct=$(df -P "$ESP" | awk 'NR==2 {gsub("%","",$5); print $5}')
avail=$(df -h "$ESP" | awk 'NR==2 {print $4}')
used=$(df -h "$ESP" | awk 'NR==2 {print $3}')
size=$(df -h "$ESP" | awk 'NR==2 {print $2}')

echo "[$(date -Is)] EFI usage: ${use_pct}% (used=${used}, avail=${avail}, size=${size})"

du -h --max-depth=3 "$ESP" 2>/dev/null | sort -h | tail -n 20

if (( use_pct >= WARN_PCT )); then
  echo "ALERT: EFI partition usage is ${use_pct}% (threshold ${WARN_PCT}%)."
  echo "Run: sudo find $ESP/EFI -type f -printf '%p %k KB\\n' | sort -k2 -n"
  exit 2
fi

echo "OK: EFI usage below threshold ${WARN_PCT}%"
