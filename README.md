<p align="center">
  <img src="assets/halubox-logo.png" alt="HaluOS — Bare-Metal KVM Hypervisor OS" width="320" />
</p>

<h1 align="center">HaluOS 26.04 LTS</h1>
<p align="center">
  <strong>Bare-Metal KVM Hypervisor OS yang Tangguh, Simpel, dan Cepat</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Base-Ubuntu%2026.04%20LTS%20Server-E95420?logo=ubuntu&logoColor=white" alt="Ubuntu 26.04 LTS" />
  <img src="https://img.shields.io/badge/Hypervisor-KVM%20%2F%20QEMU%20%2F%20libvirt-3B82F6" alt="KVM/QEMU" />
  <img src="https://img.shields.io/badge/Web%20UI-HaluBox%20Built--in-6366F1" alt="HaluBox Built-in" />
  <img src="https://img.shields.io/badge/License-MIT-10B981" alt="MIT License" />
</p>

---

## Pengantar

**HaluOS** adalah sistem operasi **bare-metal hypervisor** turunan **Ubuntu 26.04 LTS Server** yang dirancang dari awal untuk satu tujuan: menghadirkan kekuatan virtualisasi **KVM/QEMU** dalam wujud yang **tangguh, simpel, dan cepat**.

Tidak seperti sistem virtualisasi enterprise yang berat dan penuh ratusan menu kompleks, **HaluOS** membuang semua kerumitan yang tidak perlu. Begitu proses instalasi selesai dan mesin menyala, server Anda langsung siap menjadi pusat virtualisasi modern—cukup buka browser ke alamat IP yang tampil di layar konsol, dan seluruh manajemen mesin virtual siap dikendalikan melalui **HaluBox Web Manager**.

### Mengapa HaluOS?

- **Tangguh di Bare-Metal** — Berdiri di atas fondasi stabil **Ubuntu 26.04 LTS Server** dan kernel KVM/libvirt standar industri, siap berjalan 24/7 untuk homelab, server kantor, hingga lingkungan produksi kecil–menengah.
- **Simpel Tanpa Ribet** — Instalasi langsung jadi (*turnkey*). Seluruh dependensi (KVM, QEMU x86 & ARM64, UEFI OVMF, TPM 2.0, noVNC offline, Storage Pool default, hingga Firewall) terkonfigurasi otomatis tanpa perlu utak-atik CLI.
- **Cepat & Ringan** — Footprint sistem yang ramping dengan performa virtualisasi mendekati *native hardware*, nyaman dijalankan baik di server rack maupun Mini PC berdaya rendah.
- **Siap Multi-OS & Multi-Node** — Mendukung preset 1-klik untuk **Linux**, **Windows 10/11** (UEFI + Secure Boot + TPM 2.0 + Hyper-V), **OS X x86/ARM64 (QEMU TCG)**, import file **`.ova`**, **Snapshot**, **Web Console (noVNC & Serial)**, hingga **Cluster Multi-Node & Migrasi VM**.

> **Filosofi HaluOS:** *Pasang ISO → Nyalakan Server → Buka Browser → Jalankan VM.*

---
<p align="center">
  <img src="assets/halubox-logo.png" alt="HaluOS — Ubuntu 26.04 LTS Server with HaluBox" width="320" />
</p>

<h1 align="center">HaluOS 26.04 LTS Server</h1>
<p align="center">
  <strong>Distribusi Server Turunan Ubuntu 26.04 LTS (Resolute) dengan HaluBox — Simple KVM Web-Based Manager Terpasang Bawaan</strong>
</p>

---

**HaluOS** adalah distribusi Linux server turunan **Ubuntu 26.04 LTS Server** yang dirancang khusus sebagai platform virtualisasi siap pakai (*turnkey hypervisor*). Begitu selesai diinstall, seluruh tumpukan **KVM/QEMU**, **libvirt**, **UEFI (OVMF & ARM64 AAVMF)**, **TPM 2.0 (`swtpm`)**, **noVNC offline**, dan **HaluBox Web Manager** langsung aktif di port `8000` lengkap dengan layar konsol IP otomatis layaknya Proxmox VE.

## Apa yang Sudah Termasuk di Dalam HaluOS?

- **Base OS**: Ubuntu 26.04 LTS Server (`resolute`, `amd64`).
- **HaluBox Web Manager** (`packages/halubox_1.1.0-1_all.deb`):
  - Web Console terintegrasi (**noVNC** & **Serial TTY**) tanpa daemon `websockify` terpisah.
  - Manajemen penuh **CPU, Memori, Penyimpanan, Jaringan, Snapshot, Import `.ova`, Upload ISO, Cluster Multi-Node & Migrasi VM**, serta **Login JWT & Manajemen User**.
  - Preset 1-klik untuk **Linux**, **Windows 10/11** (UEFI + Secure Boot + TPM 2.0 + Hyper-V), dan **OS X x86_64 / ARM64** (QEMU TCG tanpa KVM).
- **Dependensi Virtualisasi Lengkap**: `qemu-kvm`, `qemu-system-x86`, `qemu-system-arm`, `libvirt-daemon-system`, `libvirt-clients`, `qemu-utils`, `ovmf`, `qemu-efi-aarch64`, `swtpm`, `swtpm-tools`, `novnc`, `python3-fastapi`, `python3-uvicorn`, `python3-libvirt`, `ufw`, `openssh-server`.
- **Auto-Setup Firstboot**: Otomatis membuat Storage Pool `default` (`/var/lib/libvirt/images`), pool `iso-images` (`/var/lib/libvirt/iso`), NAT network `default`, aturan firewall UFW (`22/tcp` & `8000/tcp`), serta utilitas CLI **`haluos-status`**.
- **TTY Console Banner Dinamis**: Layar login server otomatis menampilkan alamat `http://<IP-SERVER>:8000`.
- **2 Mode Instalasi GRUB**:
  1. **Interactive** — Pilih partisi disk, jaringan, dan akun sendiri via Subiquity, lalu HaluBox + dependensi terpasang otomatis.
  2. **Unattended (Automated)** — Instalasi server otomatis tanpa interaksi (user/pass default: `haluos` / `haluos`).

## Struktur Proyek

```text
haluos/
├── build-haluos-iso.sh              # Script utama pembuat Hybrid BIOS+UEFI ISO
├── haluos-convert.sh                # Konversi langsung Ubuntu 26.04 Server -> HaluOS
├── test-vm.sh                       # Uji boot ISO hasil build di QEMU/KVM
├── config/
│   ├── haluos.conf                  # Pengaturan versi, ISO sumber, hostname, port
│   └── packages.list                # Daftar lengkap paket dependensi KVM & HaluBox
├── packages/
│   └── halubox_1.1.0-1_all.deb      # Paket Debian HaluBox siap bundel
├── autoinstall/
│   ├── user-data                    # Subiquity autoinstall (otomatis)
│   ├── user-data-interactive        # Subiquity interaktif + auto-install HaluBox
│   └── meta-data
├── grub/
│   └── grub.cfg                     # Menu boot GRUB khusus HaluOS 26.04
├── scripts/
│   ├── haluos-provision.sh          # Provisioning OS, branding, libvirt, HaluBox, UFW
│   └── download-offline-debs.sh     # Pembuat repo APT offline di dalam ISO
└── rootfs/
    ├── etc/systemd/system/haluos-banner.service
    ├── etc/update-motd.d/99-haluos
    └── usr/local/bin/
        ├── haluos-banner            # Pembaruan banner /etc/issue dengan IP aktif
        └── haluos-status            # Utilitas CLI cek status KVM & HaluBox
```

## Cara Membangun ISO HaluOS 26.04 LTS (di Ubuntu 26.04 / 24.04)

### 1. Install Dependensi Builder
```bash
sudo apt update
sudo apt install -y xorriso p7zip-full dpkg-dev curl squashfs-tools
```

### 2. Bangun ISO HaluOS
```bash
cd haluos
# Opsi A: Otomatis unduh Ubuntu 26.04 Server ISO + bundel repo APT offline
sudo bash build-haluos-iso.sh

# Opsi B: Gunakan file ISO Ubuntu 26.04 Server yang sudah Anda miliki
sudo bash build-haluos-iso.sh --iso /path/ke/ubuntu-26.04-live-server-amd64.iso

# Opsi C: Tanpa bundel repo offline (ISO lebih kecil, paket diunduh saat instalasi)
sudo bash build-haluos-iso.sh --no-offline
```

Hasil ISO akan tersimpan di:
```text
dist/haluos-26.04-server-amd64.iso
dist/haluos-26.04-server-amd64.iso.sha256
```

### 3. Uji ISO Hasil Build di QEMU/KVM
```bash
bash test-vm.sh
# Akses HaluBox Web UI guest dari host: http://127.0.0.1:8080
```

## Cara Alternatif: Konversi Ubuntu 26.04 Server yang Sudah Terpasang

Jika Anda sudah memiliki VPS atau server fisik Ubuntu 26.04 LTS Server, jalankan langsung:
```bash
cd haluos
sudo bash haluos-convert.sh
haluos-status
```

## Pengembang & Kontak

- **Website**: [https://planetkode.com](https://planetkode.com)
- **Email**: wagungs@gmail.com
- **Lisensi**: [MIT License](LICENSE)
