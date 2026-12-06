#!/usr/bin/env bash
# Pasang rules/local_rules.xml ke Wazuh manager.
# Kalau rule rusak, otomatis rollback supaya manager tidak mati.
# Jalankan ulang setelah edit rule:  vagrant provision wazuh
#                              atau:  vagrant ssh wazuh -c "sudo bash /vagrant/scripts/wazuh-server/deploy-rules.sh"
set -euo pipefail

SRC="/vagrant/rules/local_rules.xml"
DST="/var/ossec/etc/rules/local_rules.xml"
BAK="${DST}.bak.$(date +%Y%m%d%H%M%S)"

[ -f "$SRC" ] || { echo "[-] $SRC tidak ditemukan"; exit 1; }

cp "$DST" "$BAK"
cp "$SRC" "$DST"
chown wazuh:wazuh "$DST"
chmod 660 "$DST"

echo "[*] Validasi konfigurasi analysisd..."
if /var/ossec/bin/wazuh-analysisd -t; then
  systemctl restart wazuh-manager
  echo "[+] Custom rules aktif. Backup lama: $BAK"
else
  echo "[-] Rule tidak valid, rollback ke versi sebelumnya."
  cp "$BAK" "$DST"
  exit 1
fi
