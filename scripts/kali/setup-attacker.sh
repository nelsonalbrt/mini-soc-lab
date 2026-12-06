#!/usr/bin/env bash
# Setup VM penyerang Kali. Dipanggil otomatis oleh Vagrant.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

WIN_IP="${WIN_IP:-192.168.56.20}"
WAZUH_IP="${WAZUH_IP:-192.168.56.10}"

echo "[*] Install tools serangan..."
apt-get update -y
apt-get install -y hydra netexec nmap smbclient curl jq

echo "[*] Siapkan wordlist kecil untuk demo brute force..."
mkdir -p /opt/soclab
cat > /opt/soclab/users.txt <<'EOF'
administrator
admin
guest
labuser
EOF

# Password benar (Summer2026!) sengaja ditaruh di urutan akhir
# supaya terlihat pola: banyak gagal (4625) lalu sukses (4624)
{
  for p in password 123456 qwerty letmein admin123 Welcome1 P@ssw0rd Passw0rd! \
           Telkom2026 Bandung123 iloveyou monkey dragon sunshine Winter2026! ; do
    echo "$p"
  done
  echo "Summer2026!"
} > /opt/soclab/passwords.txt

# Salin script skenario supaya bisa dipanggil langsung
ln -sf /vagrant/scenarios /opt/soclab/scenarios

cat > /etc/profile.d/soclab.sh <<EOF
export WIN_IP=${WIN_IP}
export WAZUH_IP=${WAZUH_IP}
EOF

echo "[+] Kali siap. Target Windows: ${WIN_IP}"
