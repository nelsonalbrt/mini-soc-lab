#!/usr/bin/env bash
# Aktifkan integrasi bawaan Wazuh dengan VirusTotal untuk alert FIM.
# File baru/berubah di folder yang dipantau FIM akan dicek hash-nya ke VirusTotal.
# Pemakaian:
#   vagrant ssh wazuh -c "sudo bash /vagrant/integrations/virustotal/enable-virustotal.sh <VT_API_KEY>"
# Catatan: API key gratis dibatasi 4 request/menit.
set -euo pipefail

KEY="${1:?Isi API key VirusTotal (gratis, daftar di virustotal.com)}"
DIR="$(cd "$(dirname "$0")" && pwd)"

BLOCK="$(mktemp)"
cat > "$BLOCK" <<EOF
<integration>
    <name>virustotal</name>
    <api_key>${KEY}</api_key>
    <group>syscheck</group>
    <alert_format>json</alert_format>
  </integration>
EOF

cp /var/ossec/etc/ossec.conf /var/ossec/etc/ossec.conf.bak.virustotal
python3 "$DIR/../add-integration-block.py" virustotal "$BLOCK"
rm -f "$BLOCK"

systemctl restart wazuh-manager
echo "[+] VirusTotal aktif. Uji dengan menaruh file EICAR di C:\\Users\\Public\\Downloads"
