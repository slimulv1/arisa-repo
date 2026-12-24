# asus_ec_sensor — ROG STRIX Z690-A GAMING WIFI (DDR5)

Bộ tài liệu, patch upstream và bằng chứng đo đạc cho cảm biến ACPI EC của mainboard
**ASUS ROG STRIX Z690-A GAMING WIFI** (bản DDR5). Ngày thực hiện: 2026-12-24.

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
| Kernel lúc đo | `7.4.0-2-cachyos` (clang 23.1.7), SecureBoot tắt |
| ACPI mutex bảo vệ EC | `\RMTW.ASMX` (giống bản D4 và Z690-E) |
| DKMS local | `asus-ec-sensors-ddr5` 1.3, build được cho 7.4.0-2-cachyos, 6.18.68-1-cachyos-lts, 7.3.10-lqx1-1-arisa |

## Cảm biến đã kiểm chứng (`verified`)

Dữ liệu gốc: `data/audit.csv` — 89 mẫu, 5 pha (idle → 1 thread → idle → 12 thread → idle),
đối chiếu với `nct6775` và `coretemp`.

| Hwmon sensor | EC register | Kết quả đối chiếu |
| --- | --- | --- |
| `Chipset` | bank 0 `0x3a` | Bám `nct6775` PCH: trung bình từng pha lệch ≤ 0.2 °C; mean abs diff 0.40 °C; max 2 °C (cả hai làm tròn 1 °C) |
| `CPU Package` | bank 0 `0x36` | r = 0.99 với `nct6775` PECI; r = 0.96 với `coretemp` package |
| `Motherboard` | bank 0 `0x3c` | Khớp `nct6775` SYSTIN: mean abs diff 0.18 °C; 73/89 mẫu giống hệt; max 1 °C |
| `T_Sensor` | bank 0 `0x3d` | Trả blank value khi header chưa cắm thermistor → driver trả `-ENODATA`, hiển thị `N/A` |
| `VRM` | bank 0 `0x3e` | Tăng/giảm theo tải (46 → 48 °C), đọc ổn định trong stress test |

## Kênh đã loại (có lý do)

| Kênh | Lý do | Độ tin cậy |
| --- | --- | --- |
| `CPU` `0x3b` | Nhiễu thất thường 29–56 °C; r = 0.66 với coretemp package; có lúc nhảy 16 °C trong khi package đổi 1 °C | `verified` (dữ liệu audit) |
| `CPU_Opt` fan `0xb0`, `Water_Flow` fan `0xbe` | Đọc giá trị 0 | `verified` |
| `Water_In` bank 1 `0x00` | Blank value | `verified` (probe chẩn đoán) |
| `Water_Out` `0x01`, `Water_Block_In` `0x02` | Tĩnh ~47–49 °C, không đổi theo tải | `verified` (probe chẩn đoán) |

`unknown`: hành vi của các kênh water/CPU fan nếu cắm thêm phần cứng vào header; giá trị
blank thô cụ thể (một trong các giá trị blank của driver) của `T_Sensor`/`Water_In`.

## Stress test DKMS 1.3 (`verified`)

- 12 thread × 350 vòng: **16.800** lượt đọc hợp lệ, 0 lỗi / 0 giá trị ngoài range.
- 4.200 lượt đọc `T_Sensor`: tất cả `ENODATA` (đúng kỳ vọng khi header trống).
- Latency đọc tối đa: 23.3 ms.
- 5 chu kỳ `rmmod` / `modprobe`: OK.
- `dmesg`: `board has 5 EC sensors that span 5 registers`; không có cảnh báo mutex / race / EC
  (chỉ có cảnh báo unsigned module taint do SecureBoot tắt).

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

## Danh sách file

| File | Nội dung |
| --- | --- |
| `asus_ec_sensor_ROG-STRIX-Z690-A-GAMING-WIFI.patch` | Patch upstream (có placeholder tác giả/SOB) |
| `data/audit.csv` | Dữ liệu 89 mẫu đối chiếu cảm biến |
| `scripts/audit.sh` | Script lấy mẫu 5 pha |
| `scripts/stress_ec.py` | Stress test đồng thời 12 thread |
| `dkms-1.3/` | Source DKMS local 1.3 |
| `evidence/sensors.txt` | Output `sensors` của `asusec`. |
| `evidence/checkpatch.txt` | Output `checkpatch --strict` |

## Ghi chú trung thực

- Runtime được đo trên DKMS 1.3 (cùng board_info / bộ cảm biến / mutex với patch upstream);
  bản patch master mới chỉ được compile + checkpatch sạch, chưa nạp thử để tránh thay module đang chạy.
- Nhãn: `verified` = có file/log/số đo trong repo này; `inferred` = suy luận từ code upstream;
  `unknown` = chưa kiểm chứng được.
