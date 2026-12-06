#!/usr/bin/env bash
# Install Wazuh all-in-one (indexer + manager + dashboard) di Ubuntu.
# Dipanggil otomatis oleh Vagrant. Aman dijalankan ulang (idempotent).
set -euo pipefail

WAZUH_VERSION="${WAZUH_VERSION:-4.14}"
OUT_DIR="/vagrant/output"
mkdir -p "$OUT_DIR"

if systemctl is-active --quiet wazuh-manager; then
  echo "[*] Wazuh manager sudah jalan, skip instalasi."
  exit 0
fi

# Box bento hanya memakai ~50% volume group untuk root. Database vulnerability
# detection Wazuh butuh banyak ruang (instalasi pertama gagal "No space left on
# device"), jadi perbesar root ke seluruh ruang VG yang tersisa.
if command -v lvextend >/dev/null && [ -e /dev/mapper/ubuntu--vg-ubuntu--lv ]; then
  if [ "$(vgs --noheadings -o vg_free --units g --nosuffix ubuntu-vg | tr -d ' ' | cut -d. -f1)" -gt 1 ]; then
    echo "[*] Perbesar root filesystem ke seluruh volume group..."
    lvextend -r -l +100%FREE /dev/mapper/ubuntu--vg-ubuntu--lv
  fi
fi
df -h /

echo "[*] Update paket dasar..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y curl tar jq python3

cd /root
echo "[*] Download installer Wazuh ${WAZUH_VERSION}..."
curl -sSfLO "https://packages.wazuh.com/${WAZUH_VERSION}/wazuh-install.sh"
chmod +x wazuh-install.sh
rm -f wazuh-install-files.tar

echo "[*] Instalasi all-in-one (butuh 10-20 menit)..."
# -a : all-in-one, -i : abaikan cek spesifikasi minimum (lab kecil)
# -o : timpa sisa instalasi sebelumnya yang gagal
bash ./wazuh-install.sh -a -i -o | tee "$OUT_DIR/wazuh-install.log"
apt-get clean

echo "[*] Simpan kredensial ke output/credentials.txt (bisa dibaca dari laptop)..."
tar -O -xf wazuh-install-files.tar wazuh-install-files/wazuh-passwords.txt > "$OUT_DIR/credentials.txt"
chmod 600 "$OUT_DIR/credentials.txt" || true

# Matikan auto update repo supaya versi lab tetap stabil
sed -i "s/^deb /#deb /" /etc/apt/sources.list.d/wazuh.list 2>/dev/null || true

echo "[+] Wazuh terpasang. Dashboard: https://192.168.56.10 (atau https://localhost:8443)"
grep -A1 "'admin'" "$OUT_DIR/credentials.txt" || true
