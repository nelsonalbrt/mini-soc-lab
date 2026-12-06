#!/usr/bin/env bash
# Aktifkan notifikasi alert Wazuh ke Telegram.
# Pemakaian (dari laptop):
#   vagrant ssh wazuh -c "sudo bash /vagrant/integrations/telegram/enable-telegram.sh <BOT_TOKEN> <CHAT_ID> [LEVEL_MIN]"
set -euo pipefail

TOKEN="${1:?Isi BOT_TOKEN dari @BotFather}"
CHAT_ID="${2:?Isi CHAT_ID (cek lewat https://api.telegram.org/bot<TOKEN>/getUpdates)}"
LEVEL="${3:-10}"
DIR="$(cd "$(dirname "$0")" && pwd)"

install -o root -g wazuh -m 750 "$DIR/custom-telegram" /var/ossec/integrations/custom-telegram

BLOCK="$(mktemp)"
cat > "$BLOCK" <<EOF
<integration>
    <name>custom-telegram</name>
    <hook_url>https://api.telegram.org/bot${TOKEN}/sendMessage</hook_url>
    <api_key>${CHAT_ID}</api_key>
    <level>${LEVEL}</level>
    <alert_format>json</alert_format>
  </integration>
EOF

cp /var/ossec/etc/ossec.conf /var/ossec/etc/ossec.conf.bak.telegram
python3 "$DIR/../add-integration-block.py" custom-telegram "$BLOCK"
rm -f "$BLOCK"

systemctl restart wazuh-manager
echo "[+] Telegram aktif untuk alert level >= ${LEVEL}. Log: /var/ossec/logs/integrations.log"
