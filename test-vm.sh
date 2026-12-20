#!/usr/bin/env bash
# Uji boot ISO HaluOS 26.04 LTS di dalam QEMU/KVM secara cepat
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ISO_FILE="${1:-${ROOT_DIR}/dist/haluos-26.04-server-amd64.iso}"
DISK_IMG="${ROOT_DIR}/work/test-haluos-disk.qcow2"

if [ ! -f "${ISO_FILE}" ]; then
  echo "[ERROR] ISO tidak ditemukan: ${ISO_FILE}"
  echo "        Jalankan 'sudo bash build-haluos-iso.sh' terlebih dahulu."
  exit 1
fi

mkdir -p "${ROOT_DIR}/work"
if [ ! -f "${DISK_IMG}" ]; then
  qemu-img create -f qcow2 "${DISK_IMG}" 25G
fi

ACCEL_ARGS=("-accel" "tcg")
if [ -e /dev/kvm ]; then
  ACCEL_ARGS=("-enable-kvm" "-cpu" "host")
fi

echo "Menjalankan HaluOS test VM..."
echo "  SSH forward     : localhost:2222 -> guest:22"
echo "  HaluBox forward : http://127.0.0.1:8080 -> guest:8000"

exec qemu-system-x86_64 \
  "${ACCEL_ARGS[@]}" \
  -m 4096 \
  -smp 2 \
  -drive file="${DISK_IMG}",format=qcow2,if=virtio \
  -cdrom "${ISO_FILE}" \
  -boot d \
  -netdev user,id=net0,hostfwd=tcp::2222-:22,hostfwd=tcp::8080-:8000 \
  -device virtio-net-pci,netdev=net0
