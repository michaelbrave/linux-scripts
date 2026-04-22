#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo bash $0"
  exit 1
fi

echo "[1/6] Enable unattended-upgrades kernel/dependency cleanup policy"
cat >/etc/apt/apt.conf.d/52-efi-safeguards <<'EOF'
Unattended-Upgrade::Remove-Unused-Kernel-Packages "true";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Remove-New-Unused-Dependencies "true";
APT::Periodic::AutocleanInterval "7";
APT::Periodic::Unattended-Upgrade "1";
EOF

echo "[2/6] Ensure unattended-upgrades is installed"
apt-get update -y
DEBIAN_FRONTEND=noninteractive apt-get install -y unattended-upgrades

echo "[3/6] Configure snap to keep fewer old revisions"
if command -v snap >/dev/null 2>&1; then
  snap set system refresh.retain=2 || true
fi

echo "[4/6] Autoremove unused kernels and dependencies"
DEBIAN_FRONTEND=noninteractive apt-get autoremove --purge -y
apt-get autoclean -y

echo "[5/6] Show current EFI and boot usage"
df -hT / /boot /boot/efi || true
du -h --max-depth=3 /boot/efi 2>/dev/null | sort -h | tail -n 30 || true

echo "[6/6] List EFI files (for manual review if growth appears)"
find /boot/efi/EFI -maxdepth 4 -type f -printf '%p %k KB\n' 2>/dev/null | sort -k2 -n || true

echo "Done. Reboot recommended after kernel cleanup if kernel packages changed."
