#!/usr/bin/env bash
# Mengonversi server Ubuntu 26.04 LTS yang sudah berjalan secara langsung menjadi HaluOS
# (menginstall HaluBox + seluruh dependensi KVM/QEMU/OVMF/TPM 2.0 + branding HaluOS).
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
  echo "Jalankan script ini dengan sudo: sudo bash haluos-convert.sh"
  exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bash "${ROOT_DIR}/scripts/haluos-provision.sh" "${ROOT_DIR}"

echo ""
echo "=================================================================="
echo " Server Ubuntu Anda telah dikonversi menjadi HaluOS 26.04 LTS!"
echo " Jalankan 'haluos-status' untuk melihat alamat Web GUI HaluBox."
echo "=================================================================="
