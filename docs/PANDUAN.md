# Panduan Lengkap Mini SOC Lab

Dokumen ini pendamping README utama. Isinya alur kerja harian dan troubleshooting.

## Alur belajar yang disarankan

1. **Hari 1:** Bangun lab (`vagrant up`), pastikan agent Windows muncul di dashboard.
2. **Hari 2:** Skenario 01 (brute force). Pahami Event 4625 vs 4624.
3. **Hari 3:** Skenario 02 (encoded PowerShell) + baca cara kerja Sysmon Event 1.
4. **Hari 4:** Skenario 03 (persistence). Latih baca beberapa rule sekaligus.
5. **Hari 5:** Skenario 04 (FIM) + aktifkan VirusTotal.
6. **Hari 6:** Skenario 05 (Atomic Red Team), bikin tabel detection coverage.
7. **Hari 7:** Aktifkan Telegram, tulis 5 laporan insiden, upload ke GitHub.

## Perintah harian

| Tujuan | Perintah (dari laptop) |
|---|---|
| Nyalakan semua VM | `vagrant up` |
| Nyalakan tanpa Kali | `vagrant up wazuh windows` |
| Matikan (hemat RAM) | `vagrant halt` |
| Hapus total | `vagrant destroy -f` |
| SSH ke Wazuh | `vagrant ssh wazuh` |
| SSH ke Kali | `vagrant ssh kali` |
| Cek kesehatan lab | `vagrant ssh wazuh -c "sudo bash /vagrant/scripts/wazuh-server/verify-lab.sh"` |
| Deploy ulang rule | `vagrant provision wazuh` |

## Akses dashboard

- Dari laptop: `https://localhost:8443` atau `https://192.168.56.10`
- User: `admin`
- Password: lihat `output/credentials.txt` (dibuat otomatis saat instalasi)

## Uji rule tanpa serangan

```bash
vagrant ssh wazuh
sudo /var/ossec/bin/wazuh-logtest
# tempel satu baris log, lihat rule mana yang cocok
```

## Troubleshooting

| Gejala | Solusi |
|---|---|
| Agent Windows "Never connected" | Cek firewall; port 1514/1515 TCP dari Windows ke 192.168.56.10. Restart service di Windows: `Restart-Service WazuhSvc` |
| Dashboard tidak kebuka | Instalasi butuh 10-20 menit. Cek: `vagrant ssh wazuh -c "sudo systemctl status wazuh-dashboard"` |
| `vagrant up windows` lama | Box Windows besar (~several GB), download sekali di awal |
| RAM laptop tidak cukup | Jalankan bertahap: `vagrant up wazuh`, lalu `vagrant up windows`, Kali belakangan |
| Rule tidak trigger | Jalankan `verify-lab.sh`, cek agent aktif dan Sysmon jalan di Windows |
| Alert tidak masuk Telegram | Cek `/var/ossec/logs/integrations.log` |
| Install Wazuh gagal di tahap dashboard, log berisi `No space left on device` | Disk root box terlalu kecil. Versi script sekarang otomatis `lvextend` ke 62 GB. Jalankan ulang: `vagrant provision wazuh` |
| `vagrant up windows` "Timed out while waiting for the machine to boot" | First boot Windows (sysprep "Getting ready") bisa > 15 menit di laptop. `boot_timeout` sudah 2400 detik. Kalau tetap timeout, tunggu sampai bisa `vagrant winrm windows -c hostname`, lalu `vagrant provision windows` |
| Skenario Windows error "-File parameter does not exist" | Synced folder `C:\vagrant` tidak termount karena up sempat timeout. `.\lab.ps1 attack` sekarang otomatis membuat link ke `\\vboxsvr\vagrant` |
| Custom rule valid tapi tidak pernah muncul | Cek apakah event "direbut" rule bawaan (lihat rule id yang muncul untuk event itu). Uji regex terhadap data asli: `vagrant ssh wazuh -c "sudo python3 /vagrant/scripts/wazuh-server/test-rules-offline.py"` |
| Laptop sangat lambat / proses dihentikan karena RAM | Tutup aplikasi berat dulu. Jalankan Kali hanya untuk skenario 01: `vagrant up kali`, jalankan skenario, lalu `vagrant halt kali` |

## Kebersihan setelah skenario

Skenario 03 dan 05 membuat artefak (user, scheduled task). Selalu jalankan cleanup-nya supaya lab bersih untuk sesi berikutnya.
