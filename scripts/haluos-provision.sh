#!/usr/bin/env bash
# Script provisioning HaluOS 26.04 LTS — dijalankan di target OS saat instalasi ISO
# atau secara langsung di Ubuntu 26.04 Server untuk mengonversinya menjadi HaluOS.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

HALUOS_SRC="${1:-/cdrom/haluos}"
REPO_DIR="${HALUOS_SRC}/repo"
PKG_LIST="${HALUOS_SRC}/config/packages.list"
ROOTFS_DIR="${HALUOS_SRC}/rootfs"
HALUBOX_DEB="$(ls "${HALUOS_SRC}"/packages/halubox_*.deb 2>/dev/null | head -n 1 || true)"

echo "[HaluOS] Memulai provisioning HaluOS 26.04 LTS (HaluBox KVM Server)..."

# 1. Gunakan repositori APT offline jika tersedia di dalam ISO
TEMP_LIST="/etc/apt/sources.list.d/haluos-offline.list"
if [ -d "${REPO_DIR}" ] && [ -f "${REPO_DIR}/Packages.gz" ]; then
  echo "[HaluOS] Mendaftarkan repositori APT offline: ${REPO_DIR}"
  echo "deb [trusted=yes] file://${REPO_DIR} ./" > "${TEMP_LIST}"
fi

apt-get update -y || true

# 2. Install seluruh dependensi KVM, QEMU x86+ARM, OVMF, TPM 2.0, Libvirt, noVNC, FastAPI
if [ -f "${PKG_LIST}" ]; then
  PKGS="$(grep -Ev '^\s*(#|$)' "${PKG_LIST}" | tr '\n' ' ')"
  echo "[HaluOS] Menginstall paket dependensi sistem..."
  # shellcheck disable=SC2086
  apt-get install -y --no-install-recommends ${PKGS}
else
  apt-get install -y --no-install-recommends \
    qemu-kvm qemu-system-x86 qemu-system-arm qemu-utils \
    libvirt-daemon-system libvirt-clients bridge-utils dnsmasq-base \
    ovmf qemu-efi-aarch64 swtpm swtpm-tools \
    python3 python3-fastapi python3-uvicorn python3-pydantic \
    python3-psutil python3-multipart python3-libvirt python3-websockets \
    novnc openssh-server ufw curl
fi

# 3. Install paket HaluBox (.deb)
if [ -n "${HALUBOX_DEB}" ] && [ -f "${HALUBOX_DEB}" ]; then
  echo "[HaluOS] Menginstall paket HaluBox: ${HALUBOX_DEB}"
  apt-get install -y "${HALUBOX_DEB}"
else
  echo "[HaluOS][WARN] File halubox_*.deb tidak ditemukan di ${HALUOS_SRC}/packages/"
fi

# Hapus source offline sementara agar sistem terinstall tetap bersih
rm -f "${TEMP_LIST}"

# 4. Terapkan Branding HaluOS 26.04 LTS
echo "[HaluOS] Menerapkan branding HaluOS 26.04 LTS..."
cat >/etc/os-release <<'EOF'
PRETTY_NAME="HaluOS 26.04 LTS (HaluBox KVM Server)"
NAME="HaluOS"
VERSION_ID="26.04"
VERSION="26.04 LTS (Resolute)"
VERSION_CODENAME=resolute
ID=haluos
ID_LIKE="ubuntu debian"
HOME_URL="https://planetkode.com"
SUPPORT_URL="https://planetkode.com"
BUG_REPORT_URL="mailto:wagungs@gmail.com"
UBUNTU_CODENAME=resolute
EOF

cat >/etc/haluos-release <<'EOF'
HALUOS_VERSION=26.04
HALUOS_BASE=ubuntu-26.04-server
HALUBOX_INCLUDED=true
HOMEPAGE=https://planetkode.com
CONTACT=wagungs@gmail.com
EOF

# 5. Salin utilitas HaluOS (TTY banner, MOTD, CLI haluos-status)
if [ -d "${ROOTFS_DIR}" ]; then
  cp -a "${ROOTFS_DIR}/." /
  chmod 0755 /usr/local/bin/haluos-banner /usr/local/bin/haluos-status /etc/update-motd.d/99-haluos
fi

# 6. Inisialisasi direktori Storage Pool standar & konfigurasi libvirt
mkdir -p /var/lib/libvirt/images /var/lib/libvirt/iso /var/lib/halubox
chmod 0750 /var/lib/halubox

# Aktifkan layanan sistem (aman jika dijalankan di dalam chroot maupun host live)
systemctl enable libvirtd.socket libvirtd.service halubox.service haluos-banner.service ssh.service 2>/dev/null || true

# Buat default storage pool jika libvirtd sedang aktif (bukan di dalam chroot)
if systemctl is-active --quiet libvirtd 2>/dev/null; then
  if ! virsh pool-info default >/dev/null 2>&1; then
    virsh pool-define-as default dir --target /var/lib/libvirt/images || true
    virsh pool-start default || true
    virsh pool-autostart default || true
  fi
  if ! virsh pool-info iso-images >/dev/null 2>&1; then
    virsh pool-define-as iso-images dir --target /var/lib/libvirt/iso || true
    virsh pool-start iso-images || true
    virsh pool-autostart iso-images || true
  fi
  virsh net-start default >/dev/null 2>&1 || true
  virsh net-autostart default >/dev/null 2>&1 || true
fi

# 7. Tambahkan user non-root pertama (uid 1000) ke grup libvirt & kvm
FIRST_USER="$(awk -F: '$3==1000 {print $1}' /etc/passwd || true)"
if [ -n "${FIRST_USER}" ]; then
  usermod -aG libvirt,kvm "${FIRST_USER}" || true
fi

# 8. Konfigurasi Firewall UFW (SSH + HaluBox Web UI port 8000)
if command -v ufw >/dev/null 2>&1; then
  ufw allow 22/tcp comment "SSH" >/dev/null 2>&1 || true
  ufw allow 8000/tcp comment "HaluBox Web Manager" >/dev/null 2>&1 || true
fi

# 9. Buat script firstboot sekali jalan untuk memastikan pool default libvirt & banner aktif saat boot pertama
cat >/usr/local/bin/haluos-firstboot <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
mkdir -p /var/lib/libvirt/images /var/lib/libvirt/iso
systemctl start libvirtd.service || true
if ! virsh pool-info default >/dev/null 2>&1; then
  virsh pool-define-as default dir --target /var/lib/libvirt/images || true
  virsh pool-start default || true
  virsh pool-autostart default || true
fi
if ! virsh pool-info iso-images >/dev/null 2>&1; then
  virsh pool-define-as iso-images dir --target /var/lib/libvirt/iso || true
  virsh pool-start iso-images || true
  virsh pool-autostart iso-images || true
fi
virsh net-start default >/dev/null 2>&1 || true
virsh net-autostart default >/dev/null 2>&1 || true
/usr/local/bin/haluos-banner || true
systemctl restart halubox.service || true
systemctl disable haluos-firstboot.service || true
rm -f /etc/systemd/system/haluos-firstboot.service /usr/local/bin/haluos-firstboot
EOF
chmod 0755 /usr/local/bin/haluos-firstboot

cat >/etc/systemd/system/haluos-firstboot.service <<'EOF'
[Unit]
Description=HaluOS First Boot Libvirt & HaluBox Initialization
After=network-online.target libvirtd.service
Wants=network-online.target libvirtd.service

[Service]
Type=oneshot
ExecStart=/usr/local/bin/haluos-firstboot

[Install]
WantedBy=multi-user.target
EOF
systemctl enable haluos-firstboot.service 2>/dev/null || true

/usr/local/bin/haluos-banner || true
echo "[HaluOS] Provisioning selesai! HaluBox siap di port 8000 setelah reboot."
