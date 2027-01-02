# Arisa


**Every package, sealed with a charm.**

100% tự động bằng GitHub Actions + GitHub Releases — zero-cost, không cần VPS. Viết một dòng trong `packages.txt`, còn lại Arisa lo: sync AUR → build → ký → publish → bạn `pacman -Syu` là có gói mới.

<div align="center">

[![Arch Linux](https://img.shields.io/badge/Arch_Linux-1793D1?style=for-the-badge&logo=archlinux&logoColor=white)](https://archlinux.org)
[![pacman install](https://img.shields.io/badge/pacman-arisa-a78bfa?style=for-the-badge&logo=archlinux&logoColor=white)](https://wiki.archlinux.org/title/Unofficial_user_repositories)
[![GitHub Actions](https://img.shields.io/badge/GitHub_Actions-2088FF?style=for-the-badge&logo=githubactions&logoColor=white)](https://github.com/features/actions)

[![Build packages](https://img.shields.io/github/actions/workflow/status/slimulv1/arisa-repo/build-packages.yml?branch=main&label=Build%20packages&style=flat-square)](https://github.com/slimulv1/arisa-repo/actions/workflows/build-packages.yml)
[![Build kernel](https://img.shields.io/github/actions/workflow/status/slimulv1/arisa-repo/build-kernel.yml?branch=main&label=Build%20kernel&style=flat-square)](https://github.com/slimulv1/arisa-repo/actions/workflows/build-kernel.yml)
[![Sync AUR](https://img.shields.io/github/actions/workflow/status/slimulv1/arisa-repo/sync-aur.yml?branch=main&label=Sync%20AUR&style=flat-square)](https://github.com/slimulv1/arisa-repo/actions/workflows/sync-aur.yml)
[![Build Docker image](https://img.shields.io/github/actions/workflow/status/slimulv1/arisa-repo/update-image.yml?branch=main&label=Build%20Docker%20image&style=flat-square)](https://github.com/slimulv1/arisa-repo/actions/workflows/update-image.yml)

[![License](https://img.shields.io/github/license/slimulv1/arisa-repo?style=flat)](LICENSE)
[![Last commit](https://img.shields.io/github/last-commit/slimulv1/arisa-repo?style=flat)](https://github.com/slimulv1/arisa-repo/commits/main)
[![Commit activity](https://img.shields.io/github/commit-activity/m/slimulv1/arisa-repo?style=flat)](https://github.com/slimulv1/arisa-repo/commits/main)
[![Last publish](https://img.shields.io/github/release-date/slimulv1/arisa-repo?style=flat)](https://github.com/slimulv1/arisa-repo/releases)

</div>

---

## Quick Start

**Yêu cầu:** Arch / CachyOS / EndeavourOS, CPU hỗ trợ **x86-64-v3** (Intel Haswell trở lên, AMD Excavator trở lên). Kiểm tra:

```bash
grep -o 'x86-64-v[0-9]' /proc/cpuinfo | sort -u
```

**Bước 1 — Thêm repository** vào đầu `/etc/pacman.conf`:

```ini
[arisa]
SigLevel = Optional DatabaseRequired
Server = https://github.com/slimulv1/arisa-repo/releases/download/repository
```

**Bước 2 — Import khóa ký database (một lần):**

```bash
curl -LO https://github.com/slimulv1/arisa-repo/releases/download/repository/arisa.gpg
sudo pacman-key --add arisa.gpg
sudo pacman-key --lsign-key BD8284BAEE6197CF2EC59839A3C506C20357176E
```

Chưa import khóa → `pacman -Sy` báo `arisa: missing required signature`.

**Bước 3 — Đồng bộ và cài:**

```bash
sudo pacman -Sy
sudo pacman -S arisa-meta        # toàn bộ đội hình
sudo pacman -S <tên-gói>         # hoặc gói riêng lẻ
```

## Sử dụng hàng ngày

| Việc                    | Lệnh                          | Ghi chú                                        |
| ----------------------- | ----------------------------- | ---------------------------------------------- |
| Tìm gói                 | `pacman -Ss arisa` / `pacman -Sl arisa` |                                        |
| Cập nhật                | `pacman -Syu`                 | Kho publish ~19:00 UTC = 02:00 sáng hôm sau giờ VN; kernel 02:00 UTC = 09:00 giờ VN |
| Gỡ cài                  | `pacman -Rns <tên-gói>`       |                                                |
| Ngừng dùng              | Xóa block `[arisa]`, rồi `pacman -Sy` |                                        |

## Xác minh chữ ký GPG

DB kho được ký bằng key riêng (xem [Bảo mật](#bảo-mật)). Xác minh một lần:

```bash
curl -LO https://github.com/slimulv1/arisa-repo/releases/download/repository/arisa.gpg
sudo pacman-key --add arisa.gpg
sudo pacman-key --lsign-key BD8284BAEE6197CF2EC59839A3C506C20357176E
```

Database kho **bắt buộc** có chữ ký hợp lệ (`DatabaseRequired`): `pacman -Sy` verify `arisa.db` bằng key đã import ở Bước 2; thiếu khóa hoặc `.db.sig` không khớp → từ chối sync. Package cá nhân chưa ký (`Optional`), nên cài đặt vẫn chạy mà không cần `pacman-key` ký lại từng gói.

## Nguyên lý hoạt động

Mọi thứ điều khiển bởi một file duy nhất — **`packages.txt`** (single source of truth):

| Dòng trong `packages.txt` | Ý nghĩa                          | Nguồn                              |
| -------------------------- | -------------------------------- | ---------------------------------- |
| `tên-gói`                  | Gói AUR (mirror)                 | CachyOS-PKGBUILDS → fallback AUR    |
| `local: tên-gói`           | PKGBUILD tự maintain (không sync) | Thư mục tương ứng trong repo       |

Chuỗi vận hành **hoàn toàn tự động**: sửa `packages.txt` → sync → PR → auto-merge → build → publish lên GitHub Release (`tag: repository`).

## Thêm package

### Cách 1 — Gói AUR (không cần viết PKGBUILD)

```bash
echo "my-new-aur-pkg" >> packages.txt
git add packages.txt && git commit -m "add: my-new-aur-pkg" && git push
```

CI tự xử lý phần còn lại: `sync-aur.yml` (mỗi giờ) tìm nguồn → PR `aur-sync` → auto-merge → build → publish. Package có thể cài sau **30–60 phút**.

Lưu ý:

- Tên phải khớp chính xác `pkgbase` trên AUR (phân biệt hoa thường, giữ hậu tố `-git`/`-bin`).
- Không tìm thấy nguồn → PR body báo 🔴 **Failed**.
- Xóa gói: bỏ dòng trong `packages.txt` → CI tự dọn.

### Cách 2 — Package local (tự maintain PKGBUILD)

```bash
mkdir -p my-tool && cd my-tool
# viết PKGBUILD (tham khảo các gói local hiện có làm mẫu)
makepkg --printsrcinfo > .SRCINFO
echo "local: my-tool" >> ../packages.txt
```

Quy tắc vàng:

- Tên thư mục = dòng trong `packages.txt`, **không kèm version**.
- Build được trong container CachyOS x86-64-v3 (nghi ngờ → test bằng `makepkg` cục bộ).
- Makedepends lạ → thêm vào `docker/build-image/Dockerfile` (`update-image.yml` tự rebuild image).
- Sửa PKGBUILD nhớ in lại `.SRCINFO` — giữ hash-cache ổn định.
- Kernel `linux-arisa` là case đặc biệt: build riêng ở `build-kernel.yml`, dùng ccache, tự bump version `linux-lqx` qua PR. `Linux-Yuki-Nagato` (CachyOS, rebrand từ `linux-nanoka`) thì build trong matrix thường của `build-packages.yml` bằng hash-cache — nâng cấp sau nếu cần ccache/auto-bump riêng.

## Kiến trúc CI/CD

```
packages.txt
    │
    ├─ sync-aur.yml (mỗi giờ :07)     → PR aur-sync → auto-merge
    │
    ├─ build-packages.yml (19:00 UTC) → matrix build AUR + local → publish
    │
    ├─ build-kernel.yml  (02:00 UTC)  → linux-arisa (ccache, auto-bump) → publish
    │
    └─ update-image.yml  (03:00 UTC)  → rebuild image build → smoke-test → promote → pin digest
```

**`build-packages.yml` / `build-kernel.yml`**

- Chạy trong image `ghcr.io/slimulv1/arisa-build` — preinstall toàn bộ toolchain, tối ưu **x86-64-v3**; workflow **pin theo digest bất biến** (không dùng `:latest`).
- **Hash-cache**: hash toàn bộ thư mục source (PKGBUILD + `.SRCINFO` + `.install` + patch) → manifest `pkg-hashes.txt`; source không đổi thì tải binary cũ từ release, không rebuild lại.
  - 🟢 source đổi → build mới
  - 🟡 source giữ nguyên → tải từ release (cache)
  - 🔴 build lỗi → fallback giữ bản cũ trong repo
- **Kernel**: ccache 5 GB (lần đầu ~3 h, các lần sau ~18 phút); tự so sánh version upstream `linux-lqx`, bump PKGBUILD → PR → auto-merge → rebuild; không bump được → mở issue 🚨.
- **Publish atomic**: upload packages trước, upload DB (`arisa.db`/`.files` + `.tar.gz`) **cuối cùng**; cache được dọn giữ 3 pacman + 2 kernel mới nhất (< 10 GB).

**`update-image.yml`**

- Rebuild image khi sửa `Dockerfile` / `makepkg.conf` / `rust.conf` (push main) + lịch hàng ngày.
- Bản build mới phải qua **smoke-test** (paru/makepkg hoạt động, config bake đúng, `pacman -Syu` sạch) trước khi promote thành `:latest`.
- Tự mở PR pin digest mới vào 3 workflow tiêu thụ → auto-merge.
- Base `cachyos/cachyos-v3` pin theo digest; digest mới xuất hiện upstream → tự mở PR bump → rebuild trên base mới.

## Bảo mật

- **Chữ ký GPG**: `SigLevel = Optional DatabaseRequired` — DB (`arisa.db`/`arisa.files`) ký bằng key riêng; publish upload kèm `arisa.db.sig`/`arisa.files.sig` + `.tar.gz.sig` + public key `arisa.gpg` (fingerprint `BD8284BAEE6197CF2EC59839A3C506C20357176E`). Người dùng phải import/lsign key thì `pacman -Sy` mới nhận DB; package chưa ký vẫn cài được (`Optional`). Không có secret `GPG_PRIVATE_KEY` → DB publish không ký (người dùng `DatabaseRequired` sẽ báo `missing required signature`). Chính sách 2 lớp: TLS HTTPS + GPG.
- **Actions pin theo commit SHA** (kèm comment `# vX`); Dependabot tự mở PR khi upstream tag dịch chuyển — runner không bao giờ chạy code bị đổi ngoài ý muốn.
- **Nguồn build được pin**: `makepkg.conf`/`rust.conf` từ CachyOS `docker-makepkg` @ commit cố định, **bake vào image lúc build** (không tải runtime mỗi job); image tiêu thụ **pin theo digest bất biến** — `:latest` chỉ được promote sau khi smoke-test đạt.
- **Auto-merge có guard**: PR `aur-sync` chỉ được tự merge khi chỉ đụng thư mục package (hoặc `packages.txt`) — `.github/`, `docker/`, README... nằm ngoài phạm vi.
- **Token**: workflow dùng `GITHUB_TOKEN` với permission tối thiểu; riêng job `pin-digest` (đẩy file `.github/workflows/`) dùng **`ARISA_BOT_TOKEN`** (PAT fine-grained: Contents / Workflows / Pull requests write — GITHUB_TOKEN không thể đẩy file workflow). Secrets repo: `ARISA_BOT_TOKEN`, `GPG_PRIVATE_KEY`.

## Danh sách package

**Local — tự maintain (11):**

| Package               | Mô tả                                                        |
| --------------------- | ------------------------------------------------------------ |
| `linux-arisa`         | Kernel Liquorix (giữ 100% patch/config upstream `linux-lqx`, PDS scheduler, ZEN patches, localversion `-arisa`; gói `-headers`/`-docs`) |
| `Linux-Yuki-Nagato`   | Kernel CachyOS machine-fit cho máy chính (i5-13600KF/RX 7700 XT/I225-V, x86-64-v3, EEVDF+LTO thin; không còn subpackage nvidia-open/r8125; asus_ec_sensors board Z690-A DDR5 vá in-tree + tích hợp sensors config/service, thay gói `asus-ec-sensor_…` độc lập) |
| `arisa-meta`          | Meta-package: cài toàn bộ đội hình                          |
| `asus-ec-sensor_ROG-STRIX-Z690-A-GAMING-WIFI` | ASUS ROG STRIX Z690-A GAMING WIFI (DDR5): DKMS EC hwmon + nct6775 auto-load/labels |
| `ttf-ms-win11-base`   | Font Windows 11 (Segoe UI, Consolas, Cascadia)               |
| `zalo-for-linux-bin`  | Zalo client (Unofficial AppImage + ZaDark)                   |
| `anifetch-cli`        | CLI fetch anime-inspired                                     |
| `ttf-vietnamese-tcvn3`| Font tiếng Việt TCVN 6909 (`Vn*.ttf`, đóng băng)             |
| `ttf-vietnamese-vni`  | Font tiếng Việt VNI (`VNI-*.ttf`, đóng băng)                 |
| `catppuccin-fcitx5-git` | Theme Catppuccin cho fcitx5 (`*rounded`, đóng băng)        |
| `qpwgraph`            | Nối/điều phối luồng audio PipeWire (đóng băng)               |

**AUR — mirror tự động (20):**

`amethyst-mod-manager`, `betterlockscreen`, `bibata-cursor-theme`, `brave-origin-bin`, `code-marketplace`, `cozette-otb`, `discord-ptb`, `evdi-dkms`, `fcitx5-lotus-git`, `hw-probe`, `libdockapp`, `light`, `localsend`, `python-libloot`, `python-pynput`, `python-pywal16`, `python-pywalfox`, `spoofdpi`, `visual-studio-code-bin`, `yamis-icon-theme-git`

## Fork cho riêng mình

1. **Fork repo**, sửa `packages.txt` theo ý muốn.
2. (Tùy chọn) Tùy biến image build: `docker/build-image/Dockerfile`, `makepkg.conf`, `rust.conf` — `update-image.yml` tự rebuild lên GHCR của bạn.
3. **Settings → Actions → General**: bật *Read and write permissions* + *Allow GitHub Actions to create and approve pull requests*.
4. **Settings → General → Pull Requests**: bật *Allow auto-merge*.
5. Tạo secret **`ARISA_BOT_TOKEN`** (fine-grained PAT: Contents / Workflows / Pull requests write) — bắt buộc cho job pin digest.
6. Chạy workflow **Build and Publish Arch Repository** (workflow_dispatch) lần đầu — release `repository` tự tạo kèm `pkg-hashes.txt` bootstrap.

## Nguồn gốc

Repo này được **fork từ** [my-arch-repo](https://github.com/nhktmdzhg/my-arch-repo) của [Nguyễn Hoàng Kỳ](https://github.com/nhktmdzhg) — ý tưởng gốc về kho binary Arch Linux xây dựng hoàn toàn trên GitHub Actions + GitHub Releases (MIT License).

---

## Built with 🖤 by Arisa. May the stars of Gensokyo guide your coding journey! 🌟

<p align="center">
	<img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/footers/gray0_ctp_on_line.svg?sanitize=true" />
</p>

<p align="center">
	<a href="https://github.com/slimulv1/arisa-repo/blob/main/LICENSE"><img src="https://img.shields.io/static/v1.svg?style=for-the-badge&label=License&message=MIT&logoColor=d9e0ee&colorA=363a4f&colorB=04aeec"/></a>
</p>

