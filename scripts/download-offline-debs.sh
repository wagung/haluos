#!/usr/bin/env bash
# Mengunduh seluruh paket .deb dependensi HaluBox & KVM untuk Ubuntu 26.04 (resolute)
# dan membuat indeks APT offline (Packages.gz) untuk dibundel ke dalam ISO HaluOS.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG_LIST="${ROOT_DIR}/config/packages.list"
OUT_REPO="${1:-${ROOT_DIR}/work/offline-repo}"

for cmd in apt-get apt-cache dpkg-scanpackages gzip; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "[ERROR] Tool '$cmd' belum terpasang. Install: sudo apt install -y dpkg-dev apt-utils"
    exit 1
  fi
done

mkdir -p "${OUT_REPO}"
PKGS="$(grep -Ev '^\s*(#|$)' "${PKG_LIST}" | tr '\n' ' ')"

echo "[HaluOS] Menghitung pohon dependensi paket..."
ALL_PKGS="$(apt-cache depends --recurse --no-recommends --no-suggests \
  --no-conflicts --no-breaks --no-replaces --no-enhances ${PKGS} \
  | grep -E '^\w' | sort -u)"

echo "[HaluOS] Mengunduh paket .deb ke ${OUT_REPO} (mohon tunggu)..."
cd "${OUT_REPO}"
# shellcheck disable=SC2086
apt-get download ${ALL_PKGS} 2>/dev/null || true

# Salin juga halubox_*.deb ke dalam repo offline
cp -f "${ROOT_DIR}"/packages/halubox_*.deb "${OUT_REPO}/" 2>/dev/null || true

echo "[HaluOS] Membuat indeks APT (Packages.gz)..."
dpkg-scanpackages --multiversion . /dev/null | gzip -9c > "${OUT_REPO}/Packages.gz"
COUNT="$(ls -1 "${OUT_REPO}"/*.deb 2>/dev/null | wc -l)"
echo "[HaluOS] Repositori offline selesai: ${COUNT} file .deb siap dibundel."
