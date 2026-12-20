#!/usr/bin/env bash
# ==============================================================================
# HaluOS 26.04 LTS Server ISO Builder (Turunan Ubuntu 26.04 LTS + HaluBox)
# Menghasilkan Hybrid BIOS+UEFI Bootable ISO: haluos-26.04-server-amd64.iso
# ==============================================================================
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${ROOT_DIR}/config/haluos.conf"

SOURCE_ISO=""
OFFLINE_BUNDLE="${BUNDLE_OFFLINE_DEPS:-1}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --iso) SOURCE_ISO="$2"; shift 2 ;;
    --no-offline) OFFLINE_BUNDLE="0"; shift ;;
    --offline) OFFLINE_BUNDLE="1"; shift ;;
    -h|--help)
      echo "Penggunaan: sudo bash $0 [--iso /path/to/ubuntu-26.04-live-server-amd64.iso] [--no-offline]"
      exit 0
      ;;
    *) echo "Opsi tidak dikenal: $1"; exit 1 ;;
  esac
done

if [ "$EUID" -ne 0 ]; then
  echo "[ERROR] Jalankan script ini sebagai root: sudo bash build-haluos-iso.sh"
  exit 1
fi

for cmd in xorriso 7z curl dpkg-scanpackages; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "[ERROR] Tool '$cmd' belum terpasang. Install dependensi builder terlebih dahulu:"
    echo "  sudo apt update && sudo apt install -y xorriso p7zip-full dpkg-dev curl squashfs-tools"
    exit 1
  fi
done

WORK_DIR="${ROOT_DIR}/work"
ISO_EXTRACT="${WORK_DIR}/iso-root"
BOOT_IMG_DIR="${WORK_DIR}/boot-imgs"
OUT_DIR="${ROOT_DIR}/dist"
mkdir -p "${WORK_DIR}" "${OUT_DIR}"

# 1. Siapkan ISO sumber Ubuntu 26.04 LTS Server
if [ -z "${SOURCE_ISO}" ]; then
  SOURCE_ISO="${WORK_DIR}/${UBUNTU_ISO_NAME}"
  if [ ! -f "${SOURCE_ISO}" ]; then
    echo "[1/6] Mengunduh Ubuntu 26.04 LTS Server ISO..."
    echo "      URL: ${UBUNTU_ISO_URL}"
    curl -fL --progress-bar "${UBUNTU_ISO_URL}" -o "${SOURCE_ISO}"
  else
    echo "[1/6] Menggunakan ISO lokal: ${SOURCE_ISO}"
  fi
else
  echo "[1/6] Menggunakan ISO sumber: ${SOURCE_ISO}"
fi

# 2. Pastikan paket HaluBox .deb tersedia
HALUBOX_PATH="${ROOT_DIR}/${HALUBOX_DEB}"
if [ ! -f "${HALUBOX_PATH}" ]; then
  echo "[ERROR] Paket HaluBox tidak ditemukan di: ${HALUBOX_PATH}"
  echo "        Salin halubox_1.1.0-1_all.deb ke folder haluos/packages/ terlebih dahulu."
  exit 1
fi

# 3. Ekstrak ISO sumber & ambil image boot MBR + EFI
echo "[2/6] Mengekstrak Ubuntu 26.04 Server ISO..."
rm -rf "${ISO_EXTRACT}" "${BOOT_IMG_DIR}"
mkdir -p "${ISO_EXTRACT}" "${BOOT_IMG_DIR}"
7z x "${SOURCE_ISO}" -o"${ISO_EXTRACT}" >/dev/null

# Ekstrak MBR boot code & EFI partition image dari ISO asli
dd if="${SOURCE_ISO}" bs=1 count=446 of="${BOOT_IMG_DIR}/mbr.img" status=none
if [ -d "${ISO_EXTRACT}/[BOOT]" ]; then
  cp -f "${ISO_EXTRACT}/[BOOT]/2-Boot-NoEmul.img" "${BOOT_IMG_DIR}/efi.img" 2>/dev/null || true
  rm -rf "${ISO_EXTRACT}/[BOOT]"
fi

# 4. Masukkan paket HaluBox, script provisioning, branding, dan (opsional) repo offline
echo "[3/6] Membundel HaluBox, branding HaluOS, dan konfigurasi Subiquity..."
HALUOS_IN_ISO="${ISO_EXTRACT}/haluos"
mkdir -p "${HALUOS_IN_ISO}/packages" "${HALUOS_IN_ISO}/config" "${HALUOS_IN_ISO}/scripts" "${HALUOS_IN_ISO}/rootfs"
cp -f "${HALUBOX_PATH}" "${HALUOS_IN_ISO}/packages/"
cp -f "${ROOT_DIR}/config/packages.list" "${HALUOS_IN_ISO}/config/"
cp -f "${ROOT_DIR}/scripts/haluos-provision.sh" "${HALUOS_IN_ISO}/scripts/"
cp -a "${ROOT_DIR}/rootfs/." "${HALUOS_IN_ISO}/rootfs/"
chmod +x "${HALUOS_IN_ISO}/scripts/haluos-provision.sh"

if [ "${OFFLINE_BUNDLE}" = "1" ]; then
  echo "[4/6] Menyiapkan repositori APT offline di dalam ISO..."
  bash "${ROOT_DIR}/scripts/download-offline-debs.sh" "${HALUOS_IN_ISO}/repo"
else
  echo "[4/6] Melewati bundle APT offline (--no-offline aktif, paket akan diunduh saat install)."
fi

# 5. Pasang konfigurasi Subiquity autoinstall (mode Interaktif & Unattended) + GRUB HaluOS
mkdir -p "${ISO_EXTRACT}/nocloud" "${ISO_EXTRACT}/nocloud-interactive"
cp -f "${ROOT_DIR}/autoinstall/user-data" "${ISO_EXTRACT}/nocloud/user-data"
cp -f "${ROOT_DIR}/autoinstall/meta-data" "${ISO_EXTRACT}/nocloud/meta-data"
cp -f "${ROOT_DIR}/autoinstall/user-data-interactive" "${ISO_EXTRACT}/nocloud-interactive/user-data"
cp -f "${ROOT_DIR}/autoinstall/meta-data" "${ISO_EXTRACT}/nocloud-interactive/meta-data"

# Perbarui identitas disk & menu GRUB
mkdir -p "${ISO_EXTRACT}/.disk"
echo "${OS_PRETTY_NAME} - amd64 ($(date +%Y%m%d))" > "${ISO_EXTRACT}/.disk/info"
cp -f "${ROOT_DIR}/grub/grub.cfg" "${ISO_EXTRACT}/boot/grub/grub.cfg"

# Perbarui md5sum.txt
echo "[5/6] Memperbarui checksum internal ISO..."
(
  cd "${ISO_EXTRACT}"
  find . -type f ! -name md5sum.txt ! -path './boot/grub/i386-pc/*' -print0 \
    | xargs -0 md5sum > md5sum.txt
)

# 6. Bangun Hybrid BIOS + UEFI ISO dengan xorriso
OUT_ISO="${OUT_DIR}/${OUTPUT_ISO_NAME}"
echo "[6/6] Membangun Hybrid ISO: ${OUT_ISO}..."

XORRISO_ARGS=(
  -as mkisofs
  -r
  -V "${VOLUME_ID}"
  -o "${OUT_ISO}"
  --grub2-mbr "${BOOT_IMG_DIR}/mbr.img"
  -partition_offset 16
  --mbr-force-bootable
  -append_partition 2 28732ac11ff8d211ba4b00a0c93ec93b "${BOOT_IMG_DIR}/efi.img"
  -appended_part_as_gpt
  -iso_mbr_part_type a2a0d0ebe5b9334487c068b6b72699c7
  -c '/boot.catalog'
  -b '/boot/grub/i386-pc/eltorito.img'
  -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info
  -eltorito-alt-boot
  -e '--interval:appended_partition_2:::'
  -no-emul-boot
  "${ISO_EXTRACT}"
)

if [ ! -f "${BOOT_IMG_DIR}/efi.img" ]; then
  echo "[WARN] efi.img tidak ditemukan dari [BOOT], menggunakan mode standar El Torito..."
  xorriso -as mkisofs -r -V "${VOLUME_ID}" -o "${OUT_ISO}" \
    -b boot/grub/i386-pc/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table \
    "${ISO_EXTRACT}"
else
  xorriso "${XORRISO_ARGS[@]}"
fi

(
  cd "${OUT_DIR}"
  sha256sum "${OUTPUT_ISO_NAME}" > "${OUTPUT_ISO_NAME}.sha256"
)

echo ""
echo "=================================================================="
echo " HaluOS 26.04 LTS Server ISO berhasil dibangun!"
echo " File ISO : ${OUT_ISO}"
echo " SHA256   : $(cat "${OUT_ISO}.sha256")"
echo " Uji ISO  : bash test-vm.sh"
echo "=================================================================="
