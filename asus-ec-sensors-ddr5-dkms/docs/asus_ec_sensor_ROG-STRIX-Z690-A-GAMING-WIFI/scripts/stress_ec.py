#!/usr/bin/env python3
import glob, os, threading, time, errno

h = None
for d in glob.glob('/sys/class/hwmon/hwmon*'):
    try:
        if open(os.path.join(d, 'name')).read().strip() == 'asusec':
            h = d
            break
    except OSError:
        pass
assert h, "asusec hwmon not found"

labels = {}
for f in sorted(glob.glob(os.path.join(h, 'temp*_label'))):
    idx = int(os.path.basename(f).split('temp')[1].split('_')[0])
    labels[idx] = open(f).read().strip()
print("hwmon:", h, "labels:", labels)
valid_idx = [i for i, l in labels.items() if l != 'T_Sensor']
ts_idx = [i for i, l in labels.items() if l == 'T_Sensor']
assert len(valid_idx) == 4 and len(ts_idx) == 1

N_THREADS = 12
N_ITER = 350
counts = {'ok': 0, 'range_bad': 0, 'open_err': 0, 'ts_ok_na': 0, 'ts_unexpected': 0}
lock = threading.Lock()
max_read_ms = [0.0]
min_v = [10**9]
max_v = [0]

def worker():
    ok = bad = err = tsna = tsbad = 0
    lo = 10**9; hi = 0; mx = 0.0
    for _ in range(N_ITER):
        for i in valid_idx:
            t0 = time.perf_counter()
            try:
                v = int(open(f"{h}/temp{i}_input").read().strip())
                dt = (time.perf_counter() - t0) * 1000
                if dt > mx: mx = dt
                if 10000 <= v <= 115000:
                    ok += 1
                    if v < lo: lo = v
                    if v > hi: hi = v
                else:
                    bad += 1
            except Exception:
                err += 1
        for i in ts_idx:
            try:
                v = open(f"{h}/temp{i}_input").read().strip()
                tsbad += 1
            except OSError as e:
                if e.errno == errno.ENODATA:
                    tsna += 1
                else:
                    tsbad += 1
    with lock:
        counts['ok'] += ok; counts['range_bad'] += bad; counts['open_err'] += err
        counts['ts_ok_na'] += tsna; counts['ts_unexpected'] += tsbad
        if mx > max_read_ms[0]: max_read_ms[0] = mx
        if lo < min_v[0]: min_v[0] = lo
        if hi > max_v[0]: max_v[0] = hi

t0 = time.time()
ths = [threading.Thread(target=worker) for _ in range(N_THREADS)]
for t in ths: t.start()
for t in ths: t.join()
el = time.time() - t0
total_valid = N_THREADS * N_ITER * len(valid_idx)
print(f"threads={N_THREADS} iter={N_ITER} elapsed={el:.2f}s")
print(f"valid reads requested={total_valid} ok={counts['ok']} range_bad={counts['range_bad']} open_err={counts['open_err']}")
print(f"value range during test: {min_v[0]/1000:.1f} .. {max_v[0]/1000:.1f} C, max single read latency={max_read_ms[0]:.1f} ms")
print(f"T_Sensor reads ENODATA={counts['ts_ok_na']} unexpected={counts['ts_unexpected']}")
if counts['ok'] == total_valid and counts['range_bad'] == 0 and counts['open_err'] == 0 and counts['ts_unexpected'] == 0:
    print("STRESS RESULT: PASS")
else:
    print("STRESS RESULT: FAIL")
