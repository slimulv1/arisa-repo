#!/bin/bash
# Best-effort apply of the nct6798 lm_sensors settings for ASUS ROG STRIX
# Z690-A GAMING WIFI (DDR5). Called from ALPM hook 75-asus-ec-sensor.hook.
# Safe to run repeatedly and always exits 0 so pacman never fails.

set -u
CONF=/etc/sensors.d/asus-z690.conf

log() { printf 'asus-ec-sensor: %s\n' "$*" >&2; }

# Never touch the host kernel/sysfs when installing in a chroot (pacstrap/Calamares).
if command -v systemd-detect-virt >/dev/null 2>&1 && \
   systemd-detect-virt --quiet --chroot 2>/dev/null; then
  log 'chroot detected; skipped modprobe and sensors -s'
  exit 0
fi

command -v modprobe >/dev/null 2>&1 || { log 'modprobe not found; skipped'; exit 0; }

modprobe -q asus_ec_sensors 2>/dev/null || \
  log "warning: could not load asus_ec_sensors for kernel $(uname -r) (DKMS build missing?)"
modprobe -q nct6775 2>/dev/null || log 'warning: could not load nct6775'

[ -r "$CONF" ] || { log "config $CONF missing; skipped"; exit 0; }
command -v sensors >/dev/null 2>&1 || { log 'sensors not found; skipped'; exit 0; }

# Only write limits when the nct6798 hwmon device is present.
for h in /sys/class/hwmon/hwmon*; do
  [ -r "$h/name" ] || continue
  case "$(cat "$h/name" 2>/dev/null)" in
    nct6798*)
      if sensors -c "$CONF" -s >/dev/null; then
        log 'nct6798 limits applied'
      else
        log "warning: 'sensors -c $CONF -s' failed"
      fi
      exit 0
      ;;
  esac
done

log 'nct6798 hwmon not present; limits not applied'
exit 0
