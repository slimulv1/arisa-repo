#!/bin/bash
# Sample asusec (5 sensors) + nct6798 + coretemp through 5 phases of CPU load.
# Output: CSV to $OUT (default ./audit.csv). Read-only on sysfs.
AC=""; CT=""; NC=""
for h in /sys/class/hwmon/hwmon*; do
  case "$(cat $h/name 2>/dev/null)" in
    asusec) AC=$h;; coretemp) CT=$h;; nct6798) NC=$h;;
  esac
done
echo "AC=$AC CT=$CT NC=$NC" >&2
[ -n "$AC" ] && [ -n "$CT" ] && [ -n "$NC" ] || { echo "hwmon asusec/coretemp/nct6798 not found" >&2; exit 1; }

ec_idx() {
  local want=$1 f name
  for f in "$AC"/temp*_label; do
    name=$(cat "$f" 2>/dev/null) || continue
    if [ "$name" = "$want" ]; then f=$(basename "$f" _label); echo "${f#temp}"; return; fi
  done
  echo ""
}
EC_CHIP=$(ec_idx Chipset); EC_PKG=$(ec_idx "CPU Package"); EC_MB=$(ec_idx Motherboard)
EC_TS=$(ec_idx T_Sensor); EC_VRM=$(ec_idx VRM)
if [ -z "$EC_CHIP" ] || [ -z "$EC_PKG" ] || [ -z "$EC_MB" ] || [ -z "$EC_TS" ] || [ -z "$EC_VRM" ]; then
  echo "missing expected asusec labels in $AC" >&2; exit 1
fi

OUT=${OUT:-./audit.csv}
echo "phase,ec_chipset,ec_cpu_pkg,ec_mb,ec_ts,ec_vrm,core_pkg,core_max,nc_systin,nc_cputin,nc_peci,nc_pch,fan7" > "$OUT"
ec_temp() { cat "$AC/temp${1}_input" 2>/dev/null || echo -1; }
sample() {
  local ph=$1 cp cm=0 f v
  cp=$(cat "$CT/temp1_input" 2>/dev/null)
  for f in "$CT"/temp*_input; do
    v=$(cat "$f" 2>/dev/null); [ -n "$v" ] && [ "$v" -gt "$cm" ] && cm=$v
  done
  echo "$ph,$(ec_temp "$EC_CHIP"),$(ec_temp "$EC_PKG"),$(ec_temp "$EC_MB"),$(ec_temp "$EC_TS"),$(ec_temp "$EC_VRM"),$cp,$cm,$(cat "$NC/temp1_input"),$(cat "$NC/temp2_input"),$(cat "$NC/temp8_input"),$(cat "$NC/temp11_input"),$(cat "$NC/fan7_input")" >> "$OUT"
}
run_phase() { local ph=$1 n=$2 i; for i in $(seq 1 "$n"); do sample "$ph"; sleep 1; done; }
run_phase A_idle 15
( timeout 20 taskset -c 0 bash -c 'while :; do :; done' & )
run_phase B_1thr 20
run_phase C_idle 15
( for c in $(seq 1 12); do (timeout 25 bash -c 'while :; do :; done' &); done )
run_phase D_12thr 24
run_phase E_idle 15
