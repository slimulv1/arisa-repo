# asus_ec_sensor — ROG STRIX Z690-A GAMING WIFI (DDR5)

Bộ tài liệu, patch upstream và bằng chứng đo đạc cho cảm biến ACPI EC + cấu hình
`lm_sensors` của mainboard **ASUS ROG STRIX Z690-A GAMING WIFI** (bản DDR5).
Ngày thực hiện: 2026-12-24; cập nhật gói `1.3-3`: 2026-12-25.

> Thư mục này chứa tài liệu + bằng chứng + patch, **không phải gói pacman** nên không
> được thêm vào `packages.txt` và không tham gia CI build package của repo.
> Bản cài qua pacman là gói local `asus-ec-sensor_ROG-STRIX-Z690-A-GAMING-WIFI/` (thay tên cũ `asus-ec-sensors-ddr5-dkms`): DKMS driver + tự động
> nạp `asus_ec_sensors` và `nct6775` + cấu hình `lm_sensors` cho mainboard này.

## Phần cứng / môi trường (`verified`)

| Mục | Giá trị |
| --- | --- |
| Board vendor | `ASUSTeK COMPUTER INC.` |
| Board name | `ROG STRIX Z690-A GAMING WIFI` |
| BIOS | `4701` |
| CPU | Intel Core i5-13600KF |
| Kernel lúc đo | `7.4.0-2-cachyos` (24/12), `7.4.0-3-cachyos` (25/12), SecureBoot tắt |
| ACPI mutex bảo vệ EC | `\RMTW.ASMX` (giống bản D4 và Z690-E) |
| DKMS local | `asus-ec-sensors-ddr5` 1.3; `dkms status` 25/12: installed cho `6.18.68-1-cachyos-lts`, `7.4.0-3-cachyos` (trước đó có `7.4.0-2-cachyos`, `7.3.10-lqx1-1-arisa`) |
| Gói pacman trên host | `asus-ec-sensor_ROG-STRIX-Z690-A-GAMING-WIFI` `1.3-3`, cài 25/12 từ bản build local rồi **reinstall 11:54 từ release `repository`** sau khi publish (DB `arisa.db.tar.gz.sig` verify tay `Good signature` bằng `arisa.gpg`; asset pkg không có `.sig`); `asus-ec-sensor-z690-limits.service` vendor-enabled (đã verify chạy lúc boot sau reboot 11:34:35); `lm_sensors.service` (global) **disabled** |
| lm_sensors | `1:3.6.2-1.1` (repo `cachyos-extra-v3`) |

## Cảm biến đã kiểm chứng (`verified`)

Dữ liệu gốc: `data/audit.csv` — 89 mẫu, 5 pha (idle → 1 thread → idle → 12 thread → idle),
đo lại 2026-12-25 trên kernel `7.4.0-3-cachyos` bằng DKMS 1.3 (`scripts/audit.sh` tự dò
label của 5 cảm biến EC). Đối chiếu với `nct6775` và `coretemp`.

| Hwmon sensor | EC register | Kết quả đối chiếu (audit 25/12) |
| --- | --- | --- |
| `Chipset` | bank 0 `0x3a` | Trung bình từng pha lệch ≤ 1.1 °C so với `nct6775` PCH; mean abs diff 0.52 °C; max 2 °C; 55/89 mẫu trùng (cả hai làm tròn 1 °C) |
| `CPU Package` | bank 0 `0x36` | Trung bình từng pha lệch ≤ 0.2 °C so với `nct6775` PECI; per-sample r = 0.93, mean abs diff 0.62 °C; 2 mẫu chuyển tải EC cập nhật trễ (lệch tới 18 °C); r = 0.91 với `coretemp` package |
| `Motherboard` | bank 0 `0x3c` | Trùng `nct6775` SYSTIN 89/89 mẫu (36.0 °C suốt lần đo) |
| `T_Sensor` | bank 0 `0x3d` | Trả blank value khi header chưa cắm thermistor → driver trả `-ENODATA`, hiển thị `N/A`; 89/89 mẫu = `-1` |
| `VRM` | bank 0 `0x3e` | 42.0 °C idle → 42.5 °C khi 12 thread, đọc ổn định (42–43 °C) |

File `data/audit-probe-6ch.csv` (89 mẫu, 24/12) là dữ liệu probe 6 kênh trước khi chốt
driver: dùng để loại `0x3b` (xem bảng dưới), không phải layout 5 cảm biến hiện tại.

## Kênh đã loại (có lý do)

| Kênh | Lý do | Độ tin cậy |
| --- | --- | --- |
| `CPU` `0x3b` | Nhiễu thất thường 29–56 °C; r = 0.663 với `coretemp` package (tính từ `data/audit-probe-6ch.csv`); có lúc nhảy 16 °C trong khi package đổi 1 °C | `verified` (dữ liệu audit) |
| `CPU_Opt` fan `0xb0`, `Water_Flow` fan `0xbe` | Đọc giá trị 0 | `verified` |
| `Water_In` bank 1 `0x00` | Blank value | `verified` (probe chẩn đoán) |
| `Water_Out` `0x01`, `Water_Block_In` `0x02` | Tĩnh ~47–49 °C, không đổi theo tải | `verified` (probe chẩn đoán) |

`unknown`: hành vi của các kênh water/CPU fan nếu cắm thêm phần cứng vào header; giá trị
blank thô cụ thể (một trong các giá trị blank của driver) của `T_Sensor`/`Water_In`.

## So sánh bản D4 và bản DDR5 trong `asus-ec-sensors` (2026-12-25)

| Mục | D4 (`ROG STRIX Z690-A GAMING WIFI D4`) | DDR5 (`ROG STRIX Z690-A GAMING WIFI`) |
| --- | --- | --- |
| Có trong upstream | `torvalds/linux` master (`a79543c1`, 2026-12-24) và `zeule/asus-ec-sensors` (`ef7c284`, 2026-12-22) | Không (`unknown` đến khi patch được merge) |
| `board_info` | `.sensors = SENSOR_TEMP_T_SENSOR \| SENSOR_TEMP_VRM`; `.mutex_path = ASUS_HW_ACCESS_MUTEX_RMTW_ASMX`; `.family = family_intel_600_series` (`torvalds` `drivers/hwmon/asus-ec-sensors.c:890-894`) | Local + patch: thêm `SENSOR_TEMP_CHIPSET \| SENSOR_TEMP_CPU_PACKAGE \| SENSOR_TEMP_MB` (5 cảm biến), cùng mutex/family |
| DMI match | `"ROG STRIX Z690-A GAMING WIFI D4"` (`:1068-1069`) | Chỉ có trong patch/local; upstream không có chuỗi DDR5 |
| Lịch sử | PR `zeule/asus-ec-sensors#22` (2022-06-02, commit `c173a497`), tác giả báo đã dò mọi register nhưng chỉ tìm được T_Sensor + VRM như HWiNFO/AIDA64 | Chưa có PR/issue nào (tìm GitHub API đến 2026-12-25) |

- `sensors_family_intel_600` có thêm `CPU_Opt` fan (`0x00/0xb0`), `Water_Flow` (`0x00/0xbe`),
  `Water_In` (bank `0x01/0x00`), `Water_Out` (`0x01/0x01`), `Water_Block_In` (`0x01/0x02`)
  (`torvalds` `:446-460`) nhưng **không** board Z690 nào chọn các kênh này; D4 chỉ chọn 2
  cảm biến. Trên host DDR5, đo trực tiếp: `CPU_Opt`/`Water_Flow` = 0, `Water_In` blank,
  `Water_Out`/`Water_Block_In` tĩnh ~47–49 °C → quyết định không bật (`verified`).
- Vì vậy bản DDR5 hiện khai báo **5 cảm biến EC** (Chipset, CPU Package, Motherboard,
  T_Sensor, VRM) — nhiều hơn D4 3 cảm biến, và là toàn bộ cảm biến EC đọc được trên bo này
  (`verified` theo audit + probe). Kênh D4 không có gì thêm để khôi phục.
- Ghi chú D4: `Documentation/hwmon/asus_ec_sensors.rst:64` chỉ liệt kê D4.

## Cấu hình `lm_sensors` cho `nct6798` (gói 1.3-3)

File nguồn `asus-z690-sensors.conf` cài thành `/etc/sensors.d/asus-z690.conf`.
Dùng wildcard `chip "nct6798-*"` (đã kiểm chứng cú pháp bằng `sensors -c`, xem
`evidence/nct6798-config-test.txt`; `nct6798-*` khớp `nct6798-isa-0290` và không mất
config nếu địa chỉ ISA đổi).

### Kênh voltage có tên

| Feature | Label | Đo thực tế / quy đổi | Min–Max đặt vào chip | Mức tin cậy |
| --- | --- | --- | --- | --- |
| `in0` | `Vcore` | 0.70–1.06 V, đổi theo tải CPU | giữ mặc định (0–1.744 V, alarm hiện 0) | `inferred` (đổi theo tải + bảng ASUS NCT6798 công khai) |
| `in1` | `+5V` | raw 0.992 V × 5 = 4.96 V (`compute in1 @*5, @/5`) | 4.5–5.5 V | `inferred` (giá trị khớp rail +5V; bảng ASUS NCT6798 công khai dùng ×5) |
| `in2` | `AVCC` | 3.408 V | 2.97–3.63 V | `inferred` (block NCT mặc định của lm-sensors) |
| `in3` | `+3.3V` | 3.264 V | 2.97–3.63 V | `inferred` (block NCT mặc định) |
| `in4` | `+12V` | raw 1.000 V × 12 = 12.00 V (`compute in4 @*12, @/12`) | 10.8–13.2 V | `inferred` (giá trị khớp rail +12V; bảng ASUS NCT6798 công khai dùng ×12) |
| `in7` | `3VSB` | 3.408 V | 2.97–3.63 V | `inferred` (block NCT mặc định) |
| `in8` | `Vbat` | 3.200 V | 2.7–3.63 V | `inferred` (block NCT mặc định) |

Nguồn tham khảo công khai cho cách gán kênh ASUS NCT6798D: block NCT trong
`/etc/sensors3.conf` (không có `nct6798-*`, chỉ tới `nct6796-*`/`nct6799-*`), bảng
`ASUS_AM5_NCT6798_LABELS` / `ASUS_NCT6798_HWMON_SCALING` của `level1techs/siomon`, và
LibreHardwareMonitor (`TUF_GAMING_X570_PLUS_WIFI`) — **không** có config chính thức riêng
cho đúng bo Z690-A này nên các nhãn trên vẫn là `inferred`, không phải `verified`.

### Kênh bị `ignore`

- `temp3–temp7`, `temp9`, `temp10`, `temp12`: AUXTIN / PECI calibration / PCH max rác
  hoặc 0 (raw label từ kernel: `AUXTIN0–4`, `PECI Agent 0 Calibration`,
  `PCH_CHIP_CPU_MAX_TEMP`, `PCH_CPU_TEMP`), `temp5` có lúc nhảy 113–128 °C → ignore.
- `intrusion1`: luôn báo alarm = 1 trên host này → ignore.
- `in5`, `in9–in14`: **chưa xác định được rail** trên bo này nên ignore, không gán nhãn
  đoán (raw đo được: `in5` 0.95–1.16 V đổi theo tải, `in9` 1.04 V, `in10` 1.14 V,
  `in11` 0.94–1.15 V đổi theo tải, `in12` 1.06 V, `in13` 0.57 V, `in14` 0.90 V).
  Sysfs vẫn đọc được raw nếu sau này xác minh được.
- `in6`: 0 V (kênh không dùng) → ignore.

Nguồn gần nhất cho mapping: LibreHardwareMonitor `c1b6a530f7f29ed8a9028639184ef9ddc02e038f`
(2026-12-24) **không** có override SuperIO nào cho `ROG_STRIX_Z690_A_GAMING_WIFI_D4` —
`Model.cs:86` nhận diện board D4 nhưng `SuperIOHardware.cs` không có `case` cho nó, nên cả D4
lẫn DDR5 rơi vào nhánh ASUS `default:` (`SuperIOHardware.cs:5706-5736`);
`Lpc/Nct677X.cs` không tham chiếu `Model.*` nên không có nhãn riêng theo board. Các board
ASUS NCT6798D khác (Maximus Z690, Z790 Dark Hero, ProArt B760 D4) dùng pattern khác nhau ở
`in5`/`in11`/`in12`/`pwm5`/`pwm6`, nên không đủ căn cứ gán nhãn cho Z690-A (`unknown`).

### Kênh đã giữ nguyên tên / nhãn

- `temp1` (`SYSTIN`) → `Motherboard`; `temp2` (`CPUTIN`) → `CPU_SuperIO`;
  `temp8` (`PECI Agent 0`) → `CPU_PECI`; `temp11` (`PCH_CHIP_TEMP`) → `Chipset_PCH`
  (`verified` nhãn raw kernel đọc `/sys/class/hwmon/.../tempX_label`).
- `fan7` → `AIO_Pump` (~3.1k RPM; `inferred` từ tốc độ + header AIO_PUMP).
  `fan1–fan6` chưa xác minh header nào → giữ tên mặc định. `fan3`, `fan5` = 0 RPM.

### Áp giới hạn và tự động hoá

- `set ..._min/max` chỉ được ghi vào chip khi chạy `sensors -s`; gói không bật service
  global `lm_sensors.service` (service này áp mọi `set` của mọi cấu hình sensors) mà
  dùng **unit riêng phạm vi hẹp** `/usr/lib/systemd/system/asus-ec-sensor-z690-limits.service`:
  `Type=oneshot`, `ExecStart=-/usr/bin/sensors -c /etc/sensors.d/asus-z690.conf -s`,
  `ConditionPathExists=/etc/sensors.d/asus-z690.conf`, `After=systemd-modules-load.service`.
  Unit được vendor-enable bằng symlink (package-owned)
  `/usr/lib/systemd/system/multi-user.target.wants/asus-ec-sensor-z690-limits.service →
  ../asus-ec-sensor-z690-limits.service` — không cần `systemctl enable` lúc cài, hoạt động
  cả khi cài offline/chroot và pacman tự gỡ symlink khi gỡ gói.
- Cơ chế tự động (`verified`, xem `evidence/auto-setup-verify.txt`):
  - `/usr/lib/asus-ec-sensor/apply-settings.sh`: helper `modprobe -q asus_ec_sensors` +
    `nct6775`, bỏ qua khi phát hiện chroot (`systemd-detect-virt --quiet --chroot`),
    kiểm tra `/etc/sensors.d/asus-z690.conf`, tìm hwmon `nct6798*` rồi chạy
    `sensors -c /etc/sensors.d/asus-z690.conf -s`; in 1 dòng qua stderr và **luôn
    exit 0** để không làm fail transaction pacman.
  - `.INSTALL` chỉ in thông điệp (không gọi `systemctl`, không thao tác root); `pre_remove`
    nhắc module đang nạp sẽ tồn tại tới reboot.
  - ALPM hook `/usr/share/libalpm/hooks/75-asus-ec-sensor.hook` (PostTransaction,
    `Depends = dkms`, `Depends = lm_sensors`; trigger `Install`/`Upgrade` cho
    `etc/sensors.d/asus-z690.conf`, `usr/lib/modules-load.d/{asus-ec-sensors,nct6775}.conf`,
    `usr/src/asus-ec-sensors-ddr5-*/dkms.conf`, `usr/lib/modules/*/build/include/`):
    chạy **sau** `70-dkms-install.hook` theo thứ tự tên hook. Trên lần cài đầu, `.INSTALL`
    chạy trước khi DKMS build; hook này nạp module + áp dụng ngay sau khi build xong.
    Target `.../build/include/` bắt trường hợp cài kernel headers sau này (kích hoạt lại
    DKMS + hook 75).
- Đã verify trên host 25/12 (root, kernel `7.4.0-3-cachyos`):
  - `sudo sensors -c asus-z690-sensors.conf -s` exit 0; giới hạn được quy đổi ngược qua
    `compute` và ghi đúng vào sysfs: `in1` 904–1104 mV (4.52–5.52 V), `in4` 904–1104 mV
    (10.85–13.25 V), `in2/in3/in7` 2976–3632 mV, `in8` 2704–3632 mV
    (`evidence/nct6798-sysfs-limits.txt`). Ngay sau `-s`, `inX_alarm` vẫn = 1 (bit alarm
    latch của chip); sau lần đọc kế tiếp (~2 s) cả 6 kênh `alarm = 0` và `sensors` không
    còn `ALARM` — `evidence/nct6798-after-sensors-s.txt` có 0 dòng ALARM (`verified`).
  - Nâng cấp `pacman -U --noconfirm` bản build local **1.3-3** lúc 11:26 (từ bản trung gian
    1.3-2): log 3699–3719: `70-dkms-upgrade.hook` (PreTransaction) chạy
    `dkms remove --no-depmod` cho cả 2 kernel; scriptlet chỉ in 4 dòng thông điệp (không
    thao tác root); `70-dkms-install.hook` cài lại module (`dkms install --no-depmod` +
    `depmod` 11:26:50–56); `75-asus-ec-sensor.hook` chạy 11:26:58 sau đó và in
    `asus-ec-sensor: nct6798 limits applied`; `90-mkinitcpio-install.hook` rebuild
    initramfs 2 kernel. Sau giao dịch: `lm_sensors.service` = disabled (đã dọn symlink
    `/etc` của bản thử nghiệm 1.3-2), `asus-ec-sensor-z690-limits.service` = enabled
    (vendor symlink trong `/usr/lib/systemd/system/multi-user.target.wants/`),
    `pacman -Q` = `1.3-3`.
  - `systemd-analyze verify` unit rc=0; `systemctl start asus-ec-sensor-z690-limits.service`
    lúc 11:27:25: `sensors -c /etc/sensors.d/asus-z690.conf -s` exit 0, unit
    `active (exited)`; đọc lại sysfs limits đúng như trên, cả 6 `inX_alarm = 0`,
    `sensors` 0 dòng ALARM. Chạy tay `/usr/lib/asus-ec-sensor/apply-settings.sh` (root) →
    in `nct6798 limits applied`, exit 0.
  - **Reboot thật 25/12 11:33→11:34** (`systemd-run --on-active=25 ... systemctl reboot`;
    boot lại lúc `11:34:35`): unit tự chạy lúc boot, `ActiveEnterTimestamp=11:34:49`,
    `ExecMainStatus=0`, `Result=success`; sysfs limits đúng như trước reboot, cả 6
    `inX_alarm = 0`, `sensors` 0 dòng ALARM (`evidence/post-reboot-verify.txt`).
    Đáng chú ý: index hwmon đổi sau reboot (`nct6798` từ `hwmon2` → `hwmon3`, `asusec`
    `hwmon2`) mà config wildcard `nct6798-*` và unit `sensors -c` vẫn hoạt động —
    chứng minh không phụ thuộc index. `journalctl -b -u <unit>` trống (unit không in
    output khi thành công; có thông báo journal rotate); trạng thái lấy từ `systemctl`
    (`ActiveEnterTimestamp`, `ExecMainStatus=0`). Module `asus_ec_sensors` + `nct6775`
    được `modules-load.d` nạp trước khi unit chạy.
- `pwm1–pwm7`: `sensors` trên host (lm_sensors `1:3.6.2-1.1`, CachyOS `v3`) chia giá trị
  PWM raw cho 2 thay vì 2.55, nên `pwm7` raw 255 hiện `128%` (127.5 trong `sensors -u`)
  và `pwm1` raw 52 hiện `26.000` (`verified`: so `cat /sys/.../pwmN` với `sensors -u`).
  Nguyên nhân là **bug upstream** trong tag `V3-6-2` (`lm-sensors/lm-sensors@5c3ba50`,
  2024-01-13): `lib/sysfs.c:142` khai báo `int get_type_scaling()` nên `return 2.55` bị
  cắt thành `2`; `V3-6-2` chưa có fix, fix đổi sang `double` ở commit `62a95531`
  (2025-06-07, chỉ có trên master; PR regression test #589 mở 2026-12-16). Arch
  `1:3.6.2-1` build 2025-05-14 (trước fix); PKGBUILD Arch không patch scaling, và
  CachyOS không có PKGBUILD riêng cho `lm_sensors` → bản `1:3.6.2-1.1` được suy ra là
  rebuild từ Arch (`inferred`, chưa xem source build thực tế). Không thêm `compute` bù
  trong config vì sẽ sai khi lm_sensors lên bản đã sửa; giá trị raw trong sysfs (0–255)
  vẫn đúng.

## Stress test DKMS 1.3 (`verified`)

- `scripts/stress_ec.py` chạy lại 2026-12-25, kernel `7.4.0-3-cachyos`: 12 thread × 350
  vòng → **16.800** lượt đọc hợp lệ, 0 lỗi / 0 giá trị ngoài range (36.0–63.0 °C).
- 4.200 lượt đọc `T_Sensor`: tất cả `ENODATA` (đúng kỳ vọng khi header trống).
- Latency đọc tối đa: 23.6 ms (lần trước trên 7.4.0-2: 23.3 ms).
- 5 chu kỳ `rmmod` / `modprobe` đã chạy 2026-12-24 (không chạy lại 25/12 vì cần root): OK.
- `dmesg`: `board has 5 EC sensors that span 5 registers` (ghi nhận 24/12); không có cảnh báo
  mutex / race / EC (chỉ cảnh báo unsigned module taint do SecureBoot tắt).

Script tái hiện: `scripts/audit.sh`, `scripts/stress_ec.py`.

## Patch upstream (`verified` phần kiểm tra tĩnh/build)

File: `asus_ec_sensor_ROG-STRIX-Z690-A-GAMING-WIFI.patch`

- Base: `torvalds/linux` master fetch ngày 2026-12-24
  (`drivers/hwmon/asus-ec-sensors.c` sha256 `288020bb62eb2ec16dbaa7a8b303b2ea9beb904f095c19b76f7505e77559543f`).
- Thay đổi: 16 dòng thêm trong 2 file:
  - `sensors_family_intel_600`: thêm `Chipset` (`0x3a`), `CPU Package` (`0x36`), `Motherboard` (`0x3c`).
  - `board_info_strix_z690_a_gaming_wifi`: 5 cảm biến trên + `ASUS_HW_ACCESS_MUTEX_RMTW_ASMX` + `family_intel_600_series`.
  - `dmi_table`: `DMI_EXACT_MATCH_ASUS_BOARD_NAME("ROG STRIX Z690-A GAMING WIFI", ...)` đặt trước bản D4.
  - `Documentation/hwmon/asus_ec_sensors.rst`: thêm board vào danh sách.
- `checkpatch.pl --strict`: 0 errors, 0 warnings, 0 checks (xem `evidence/checkpatch.txt`).
- Compile thử với `W=1`, clang 23.1.7, kernel headers `7.4.0-2-cachyos`: thành công,
  module có alias `rn*ROGSTRIXZ690-AGAMINGWIFI*`.
- Thứ tự địa chỉ register không phải vấn đề: upstream dùng designated initializer theo enum;
  bảng `intel_200`/`intel_700` của upstream cũng không sort theo địa chỉ. `scripts/check.sh`
  của `zeule/asus-ec-sensors` báo lỗi thứ tự **đã có sẵn trên master gốc**
  (MAXIMUS VI trước IX; DMI ProArt Z690 trước Pro WS, MAXIMUS XI trước X); patch không thêm cặp lệch mới.
- Chưa có patch/PR nào cho bản DDR5 này trên upstream/lore/zeule (tính đến 2026-12-24).

Trước khi gửi lên `linux-hwmon@vger.kernel.org` (Cc Guenter Roeck, Eugene Shalygin):
1. Thay `Your Name <your.email@example.com>` trong `From` + `Signed-off-by` bằng tên/email thật.
2. Rebase lên `hwmon-next` nếu master đã thay đổi.
3. Nếu mở PR trên `zeule/asus-ec-sensors`, đính kèm DSDT binary dump theo CONTRIBUTING.

## Thư mục local DKMS 1.3

`dkms-1.3/` chứa source đã dùng để đo (`asus-ec-sensors.c`, `dkms.conf`, `Makefile`):

- Dựa trên driver v7.4, có thêm compat `devm_kzalloc`/`devm_kcalloc` để build được cả kernel cũ
  (6.18 lts, 7.3 arisa) lẫn 7.4 — **phần compat này không đưa vào patch mainline**.
- Bảng `intel_600` local có thêm entry `ec_sensor_temp_cpu` (`0x3b`) nhưng `board_info` không chọn,
  nên đã bỏ khỏi patch upstream.

## Cài đặt qua pacman / tự động hoá

Gói `asus-ec-sensor_ROG-STRIX-Z690-A-GAMING-WIFI` 1.3-3 cài:

- `/usr/src/asus-ec-sensors-ddr5-1.3/{asus-ec-sensors.c,dkms.conf,Makefile}` → trigger
  `/usr/share/libalpm/hooks/70-dkms-install.hook:1-14` (PostTransaction) chạy
  `/usr/share/libalpm/scripts/dkms install` để build/install module cho các kernel có headers.
- `/usr/lib/modules-load.d/asus-ec-sensors.conf` (`asus_ec_sensors`) và
  `/usr/lib/modules-load.d/nct6775.conf` (`nct6775`).
- `/etc/sensors.d/asus-z690.conf` (trong `backup`, bản 1.3-3).
- `/usr/lib/asus-ec-sensor/apply-settings.sh`: helper `modprobe` + `sensors -c ... -s`
  (chroot guard, luôn exit 0).
- `/usr/share/libalpm/hooks/75-asus-ec-sensor.hook`: PostTransaction hook áp dụng settings
  sau DKMS (chạy sau `70-dkms-install.hook`, `Depends = dkms lm_sensors`).
- `/usr/lib/systemd/system/asus-ec-sensor-z690-limits.service` + vendor symlink
  `/usr/lib/systemd/system/multi-user.target.wants/asus-ec-sensor-z690-limits.service`:
  áp limits mỗi lần boot bằng `sensors -c /etc/sensors.d/asus-z690.conf -s`.
- `.INSTALL`: chỉ in thông điệp nhắc (không gọi `systemctl`), `pre_remove` nhắc module
  còn nạp tới reboot.

Kết quả tự động hoá đã kiểm chứng (`verified`, `evidence/auto-setup-verify.txt`):
nâng cấp bản build local 1.3-3 lúc 11:26 → `70-dkms-install.hook` (11:26:50–56) →
`75-asus-ec-sensor.hook` (11:26:58) in `nct6798 limits applied`; `is-enabled` của unit
riêng = enabled (vendor symlink); `systemctl start` (11:27:25) → `sensors -c ... -s`
exit 0, limits trong sysfs đúng, 6/6 `inX_alarm = 0`, 0 dòng ALARM.
Chưa test trên máy hoàn toàn sạch (chưa có `/var/lib/dkms/...`): khi đó hook 70 build
module rồi hook 75 mới `modprobe` được; cơ chế thứ tự đã được chứng minh bằng log
(75 chạy sau 70) nhưng lần cài đầu hoàn toàn mới là `inferred`.
`unknown`: chưa test chroot/offline thực tế; chưa test cài trên máy hoàn toàn sạch.
(Boot-time unit đã được xác nhận bằng reboot thật 11:34:35, xem mục trên. Reinstall 1.3-3 từ
release `repository` đã được xác nhận 25/12 11:54 — xem `evidence/repo-install-verify.txt`.)

Lưu ý đã kiểm chứng (`verified`):

- `/usr/lib/modules-load.d/nct6775.conf` có thể bị file cùng tên trong `/etc/modules-load.d/`
  che (thứ tự ưu tiên `/etc` > `/usr/lib`, `man modules-load.d`). Trước khi cài, host có
  `/etc/modules-load.d/nct6775.conf` chưa thuộc gói, nội dung giống nhau.
- Pacman sẽ **từ chối transaction** nếu `/usr/src/asus-ec-sensors-ddr5-1.3/*` đã tồn tại
  nhưng không thuộc package nào (`exists in filesystem`) — đã xác nhận bằng fakeroot
  (mô phỏng) **và** trên host thật 25/12 sau khi dời file thủ công.
- Nếu `/etc/sensors.d/asus-z690.conf` đã tồn tại chưa thuộc gói, pacman cài bản mới thành
  `.pacnew` và giữ file cũ (`man pacman`, mô phỏng fakeroot 25/12 xác nhận). Trên host
  25/12 đã dời file cũ đi trước nên file mới được cài thẳng (không `.pacnew`).
- Hook DKMS luôn trả 0 kể cả khi thiếu kernel headers (`/usr/share/libalpm/scripts/dkms:135-141,300`
  chỉ in `==> ERROR: Missing ... kernel headers`), nên headers là `optdepends`; sau khi cài
  cần kiểm tra `dkms status`. Host 25/12 có headers cho `7.4.0-3-cachyos` và `6.18.68-1-cachyos-lts`.
- Nếu `/var/lib/dkms/asus-ec-sensors-ddr5/1.3` đã ở trạng thái installed từ bản thủ công
  (source không đổi), hook có thể không rebuild; khi cần ép rebuild:
  `sudo dkms install --force asus-ec-sensors-ddr5/1.3` (`inferred`).
- **Đã cài thật trên host 25/12 (root)** bằng bản build local
  `asus-ec-sensor_ROG-STRIX-Z690-A-GAMING-WIFI-1.3-3-x86_64.pkg.tar.zst`
  (`makepkg --nodeps` trong `/tmp/opencode/build-asus`, chưa ký → `%VALIDATION% none`):
  - nâng cấp `1.3-2` (bản thử nghiệm trước) → `1.3-3` bằng `pacman -U --noconfirm` exit 0;
    `70-dkms-upgrade.hook` (PreTransaction) chạy `dkms remove --no-depmod` cho cả 2 kernel;
    `70-dkms-install.hook` chạy `dkms install --no-depmod` cho `6.18.68-1-cachyos-lts`,
    `7.4.0-3-cachyos` rồi `depmod`; `75-asus-ec-sensor.hook` chạy sau và in
    `nct6798 limits applied`; `90-mkinitcpio-install.hook` build lại initramfs (limine) cho cả 2 kernel.
  - scriptlet `.INSTALL` in 4 dòng thông điệp (không gọi `systemctl`); log 3704–3707.
  - `pacman -Ql` đủ file; `/etc/sensors.d/asus-z690.conf` khớp sha256 repo
    (`70e63bc1…`) và có trong `%BACKUP%`;
    `/usr/lib/modules-load.d/{asus-ec-sensors,nct6775}.conf` đúng nội dung; unit riêng +
    vendor symlink có mặt; `dkms status` installed cho cả 2 kernel; `pacman -Q` = `1.3-3`.
  - `lm_sensors.service` global đã disable (gỡ symlink `/etc` do bản thử nghiệm 1.3-2 tạo);
    `asus-ec-sensor-z690-limits.service` enabled; đã `systemctl start` thử thành công
    (xem mục trên).
  - Sau khi publish, cài lại bản từ repo (cùng version → pacman reinstall): đã làm 25/12 11:54,
    `pacman -Sy` → `pacman -S --noconfirm asus-ec-sensor_ROG-STRIX-Z690-A-GAMING-WIFI` exit 0;
    asset sha256 `47b04a4f…85a7` khớp `pkg-hashes-from-release.txt`; log `reinstalled ... (1.3-3)`
    → `70-dkms-install.hook` → `75-asus-ec-sensor.hook` 11:54:20 in `nct6798 limits applied`;
    `pacman -Qkk` 25 file 0 altered; limits/alarms đúng; `sensors` 0 dòng ALARM
    (`evidence/repo-install-verify.txt`). Lưu ý: asset pkg **không có `.sig`**; chỉ DB có chữ ký
    và `[arisa] SigLevel = Optional DatabaseOptional` + key arisa chưa import vào `pacman-key`
    nên pacman không enforce chữ ký DB (mình verify tay bằng `gpg` = `Good signature`).

Trình tự dọn dẹp host đã thực hiện 25/12 (root):

```bash
# 1) Dời source thủ công (đang chặn file conflict)
sudo mv /usr/src/asus-ec-sensors-ddr5-1.3 /usr/src/asus-ec-sensors-ddr5-1.3.manual.bak
# 2) Dời file sensors.d cũ chưa thuộc gói (tránh .pacnew)
sudo mv /etc/sensors.d/asus-z690.conf /etc/sensors.d/asus-z690.conf.manual.bak
# 3) Dời file modules-load trong /etc đang che /usr/lib
sudo mv /etc/modules-load.d/nct6775.conf /etc/modules-load.d/nct6775.conf.manual.bak
# 4) Cài thử bản build local 1.3-3 (từ bản thử nghiệm 1.3-2)
sudo pacman -U --noconfirm /tmp/opencode/build-asus/asus-ec-sensor_ROG-STRIX-Z690-A-GAMING-WIFI-1.3-3-x86_64.pkg.tar.zst
# 5) Áp limit thủ công (hook đã tự áp; lệnh này để kiểm tra lại)
sudo /usr/lib/asus-ec-sensor/apply-settings.sh
# 6) Sau khi publish: cài lại bản từ repo (đã làm 25/12 11:54; DB sig verify tay Good, pkg unsigned)
sudo pacman -Sy --noconfirm
sudo pacman -S --noconfirm asus-ec-sensor_ROG-STRIX-Z690-A-GAMING-WIFI
```

Các file `.manual.bak` còn lại trong `/usr/src`, `/etc/sensors.d`, `/etc/modules-load.d`
có thể xoá sau khi xác nhận mọi thứ OK. `lm_sensors.service` global **disabled**;
`asus-ec-sensor-z690-limits.service` **enabled** (vendor symlink) và đã start thử
thành công 25/12 (`evidence/auto-setup-verify.txt`).

## Danh sách file

| File | Nội dung |
| --- | --- |
| `asus_ec_sensor_ROG-STRIX-Z690-A-GAMING-WIFI.patch` | Patch upstream (có placeholder tác giả/SOB) |
| `data/audit.csv` | Dữ liệu 89 mẫu (5 pha) cho layout 5 cảm biến hiện tại (25/12) |
| `data/audit-probe-6ch.csv` | Dữ liệu probe 6 kênh cũ (24/12), bằng chứng loại `0x3b` |
| `scripts/audit.sh` | Script lấy mẫu 5 pha, tự dò label 5 cảm biến EC |
| `scripts/stress_ec.py` | Stress test đồng thời 12 thread |
| `dkms-1.3/` | Source DKMS local 1.3 |
| `evidence/sensors.txt` | Output `sensors` của `asusec` (24/12) |
| `evidence/nct6798-config-test.txt` | Output `sensors -c asus-z690-sensors.conf` (25/12, parse + nhãn + compute) |
| `evidence/nct6798-after-sensors-s.txt` | Output `sensors` sau khi chạy `sensors -s` (25/12, limit + không còn ALARM) |
| `evidence/nct6798-sysfs-limits.txt` | Giới hạn/alarm trong sysfs sau `sensors -s` (25/12) |
| `evidence/auto-setup-verify.txt` | Log nâng cấp 1.3-3 + hook 75 + unit riêng enabled/start (25/12) |
| `evidence/post-reboot-verify.txt` | Kiểm chứng sau reboot thật 11:34:35: unit chạy lúc boot, limits đúng, 0 ALARM |
| `evidence/repo-install-verify.txt` | Kiểm chứng reinstall 1.3-3 từ release `repository` 25/12 11:54: DB sig Good, sha256 khớp manifest, hook 75 chạy, state OK |

File trong gói (ngoài thư mục `docs/`): `asus-ec-sensor-apply.sh` →
`/usr/lib/asus-ec-sensor/apply-settings.sh`; `75-asus-ec-sensor.hook` →
`/usr/share/libalpm/hooks/75-asus-ec-sensor.hook`; `asus-ec-sensor-z690-limits.service` →
`/usr/lib/systemd/system/` (+ vendor symlink trong `multi-user.target.wants/`);
`asus-ec-sensor.install` (scriptlet chỉ thông báo); `asus-z690-sensors.conf` →
`/etc/sensors.d/asus-z690.conf`.
| `evidence/checkpatch.txt` | Output `checkpatch --strict` |

## Ghi chú trung thực

- Runtime được đo trên DKMS 1.3 (cùng board_info / bộ cảm biến / mutex với patch upstream);
  bản patch master mới chỉ được compile + checkpatch sạch, chưa nạp thử để tránh thay module đang chạy.
- Đã kiểm chứng thật trên host 25/12 với quyền root: `sensors -s` ghi limit + alarm tắt,
  `pacman -U` bản build local 1.3-3 (upgrade từ bản thử nghiệm 1.3-2), scriptlet
  `.INSTALL`, hook DKMS + hook 75 + initramfs, helper `apply-settings.sh`, unit riêng
  `asus-ec-sensor-z690-limits.service` (vendor-enabled, `systemd-analyze verify` rc=0,
  `systemctl start` exit 0; reboot thật 11:34:35 xác nhận unit tự chạy lúc boot
  (`ExecMainStatus=0`) và limits còn đúng), và reinstall 1.3-3 từ release `repository`
  11:54 (`evidence/repo-install-verify.txt`). **Chưa** kiểm chứng: lần cài đầu trên máy
  hoàn toàn chưa có DKMS (`inferred` từ thứ tự log 70→75); chroot/offline thực tế (helper
  có guard `systemd-detect-virt --chroot`, chưa chạy thử trong chroot).
- Chữ ký repo: asset pkg **không có `.sig`**; chỉ DB có `arisa.db.tar.gz.sig`/`arisa.files.tar.gz.sig`.
  `[arisa]` trong `/etc/pacman.conf` đặt `SigLevel = Optional DatabaseOptional` và key
  `arisa-repo <arisa@localhost>` (fingerprint `BD82 84BA EE61 97CF 2EC5 9839 A3C5 06C2 0357 176E`)
  chưa có trong `pacman-key`, nên **pacman không enforce chữ ký DB**; mình verify tay DB
  sig bằng `gpg` + `arisa.gpg` = `Good signature` (25/12).
- Mapping NCT6798D cho đúng bo Z690-A (`in5`, `in9–in14`, `fan1–fan7`/`pwm1–pwm7` ngoài
  `fan7` AIO_Pump) vẫn `unknown`: không có nguồn công khai nào cho model này.
- `systemctl preset-all` với preset mặc định `disable *` có thể tắt vendor-enabled unit
  (rủi ro tồn dư; admin cần override preset nếu muốn khoá); chưa test thực tế.
- Nhãn: `verified` = có file/log/số đo trong repo này; `inferred` = suy luận từ code/nguồn ngoài
  hoặc giá trị đo; `unknown` = chưa kiểm chứng được.
