#!/usr/bin/env bash
# Konfigurasi terpusat untuk semua agent (agent.conf di grup "default").
# Agent Windows otomatis menarik konfigurasi ini: Sysmon, PowerShell log, dan FIM.
set -euo pipefail

AGENT_CONF="/var/ossec/etc/shared/default/agent.conf"

cat > "$AGENT_CONF" <<'EOF'
<agent_config os="Windows">
  <!-- Log Sysmon: proses, koneksi jaringan, pembuatan file, dll -->
  <localfile>
    <location>Microsoft-Windows-Sysmon/Operational</location>
    <log_format>eventchannel</log_format>
  </localfile>

  <!-- PowerShell Script Block Logging (Event ID 4104) -->
  <localfile>
    <location>Microsoft-Windows-PowerShell/Operational</location>
    <log_format>eventchannel</log_format>
  </localfile>

  <!-- Windows Defender -->
  <localfile>
    <location>Microsoft-Windows-Windows Defender/Operational</location>
    <log_format>eventchannel</log_format>
  </localfile>

  <!-- File Integrity Monitoring realtime untuk folder rahasia lab -->
  <syscheck>
    <directories check_all="yes" realtime="yes" report_changes="yes">C:\LabSecrets</directories>
    <directories check_all="yes" realtime="yes">C:\Users\Public\Downloads</directories>
  </syscheck>
</agent_config>
EOF

chown wazuh:wazuh "$AGENT_CONF"
chmod 660 "$AGENT_CONF"

/var/ossec/bin/verify-agent-conf
echo "[+] agent.conf terpusat sudah dipasang."
