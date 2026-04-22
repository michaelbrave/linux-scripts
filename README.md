# boot-efi-safeguards

Ubuntu boot/EFI safeguard scripts to prevent EFI partition exhaustion and detect `/boot` growth early.

## Included scripts

- `scripts/apply-efi-safeguards-root.sh`
  - Root-only hardening helper:
    - enables unattended kernel/dependency cleanup policy
    - ensures unattended-upgrades installed
    - sets snap retention lower (`refresh.retain=2`)
    - runs autoremove/autoclean

- `scripts/boot-efi-health-check.sh`
  - Checks both `/boot/efi` and `/boot` health.
  - Exit code `0` on healthy, `2` on threshold alert.

- `scripts/boot-efi-cron-wrapper.sh`
  - Cron-friendly wrapper around `boot-efi-health-check.sh`.
  - Appends logs to `~/boot-efi-health.log`.
  - Sends desktop popup notification (`notify-send`) only on alert/failure.

- `scripts/efi-health-check.sh`
  - Simpler legacy EFI-only health check.

## Recommended cron

```cron
17 9 * * 1 /home/mike/boot-efi-cron-wrapper.sh 70 80 1200
```

Threshold args: `EFI_WARN_PCT BOOT_WARN_PCT BOOT_WARN_MB`

## Manual run

```bash
/home/mike/boot-efi-health-check.sh 70 80 1200
```

## Notes

- Desktop popup depends on active user session DBus.
- For root hardening step:

```bash
sudo -S -p '' bash /home/mike/apply-efi-safeguards-root.sh
```
