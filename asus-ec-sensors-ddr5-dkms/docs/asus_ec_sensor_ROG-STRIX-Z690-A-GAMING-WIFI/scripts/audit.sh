#!/bin/bash
AC=""; CT=""; NC=""
for h in /sys/class/hwmon/hwmon*; do
  case "$(cat $h/name 2>/dev/null)" in
    asusec) AC=$h;; coretemp) CT=$h;; nct6798) NC=$h;;
  esac
done
echo "AC=$AC CT=$CT NC=$NC" >&2
OUT=/tmp/opencode/audit.csv
echo "phase,ec_chip,ec_cpu,ec_pkg,ec_mb,ec_ts,ec_vrm,core_pkg,core_max,nc_systin,nc_cputin,nc_peci,nc_pch,fan7" > "$OUT"
sample() {
  local ph=$1
  local cp=$(cat $CT/temp1_input 2>/dev/null)
  local cm=0
  for f in $CT/temp*_input; do v=$(cat $f 2>/dev/null); [ -n "$v" ] && [ "$v" -gt "$cm" ] && cm=$v; done
  local ts; ts=$(cat $AC/temp5_input 2>/dev/null || echo -1)
  echo "$ph,$(cat $AC/temp1_input),$(cat $AC/temp2_input),$(cat $AC/temp3_input),$(cat $AC/temp4_input),$ts,$(cat $AC/temp6_input),$cp,$cm,$(cat $NC/temp1_input),$(cat $NC/temp2_input),$(cat $NC/temp8_input),$(cat $NC/temp11_input),$(cat $NC/fan7_input)" >> "$OUT"
}
run_phase() { local ph=$1 n=$2; for i in $(seq 1 $n); do sample $ph; sleep 1; done; }
run_phase A_idle 15
( timeout 20 taskset -c 0 bash -c 'while :; do :; done' & )
run_phase B_1thr 20
run_phase C_idle 15
( for c in $(seq 1 12); do (timeout 25 bash -c 'while :; do :; done' &); done )
run_phase D_12thr 24
run_phase E_idle 15
