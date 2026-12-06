#!/usr/bin/env bash
# Cek kesehatan lab. Jalankan: vagrant ssh wazuh -c "sudo bash /vagrant/scripts/wazuh-server/verify-lab.sh"
set -uo pipefail

ok()   { echo -e "  [\e[32mOK\e[0m]   $1"; }
fail() { echo -e "  [\e[31mFAIL\e[0m] $1"; }

echo "== Service Wazuh =="
for s in wazuh-manager wazuh-indexer wazuh-dashboard filebeat; do
  systemctl is-active --quiet "$s" && ok "$s jalan" || fail "$s mati (cek: journalctl -u $s)"
done

echo "== Agent terhubung =="
/var/ossec/bin/agent_control -l

echo "== Custom rules =="
grep -c '<rule id="1001' /var/ossec/etc/rules/local_rules.xml | xargs -I{} echo "  {} custom rule terpasang"

echo "== Alert terakhir dari custom rule (5 terakhir) =="
if [ -f /var/ossec/logs/alerts/alerts.json ]; then
  grep '"id":"1001' /var/ossec/logs/alerts/alerts.json | tail -n 5 \
    | jq -r '[.timestamp, .rule.id, .rule.level, .rule.description] | @tsv' 2>/dev/null \
    || echo "  belum ada"
fi
