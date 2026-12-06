# Mini SOC Lab

Lab SOC (Security Operations Center) kecil yang bisa jalan di laptop. Satu perintah membangun tiga VM: server SIEM Wazuh, endpoint Windows yang dimonitor, dan Kali sebagai penyerang. Dilengkapi 5 skenario serangan, custom detection rules, integrasi notifikasi, dan template laporan insiden.

Dibuat sebagai project portofolio keamanan siber.

```
                    Mini SOC Lab (jaringan terisolasi 192.168.56.0/24)

   +-------------------+        serangan         +-------------------+
   |   Kali Attacker   |  --------------------->  |  Windows Endpoint |
   |  192.168.56.30    |                          |  192.168.56.20    |
   |  hydra, nxc, nmap |                          |  Sysmon + Agent   |
   +-------------------+                          +---------+---------+
                                                            |
                                                   kirim log (1514/tcp)
                                                            |
                                                            v
                                               +-------------------------+
                                               |      Wazuh Server        |
                                               |      192.168.56.10       |
                                               |  Manager+Indexer+Dashboard|
                                               |  custom rules, FIM, VT    |
                                               +-------------------------+
                                                   dashboard: :8443 (laptop)
```

## Yang kamu butuhkan

- **RAM:** idealnya 16 GB (minimal 8 GB kalau Kali dijalankan belakangan)
- **Disk:** ~40 GB kosong
- **Software:** [VirtualBox](https://www.virtualbox.org/) + [Vagrant](https://developer.hashicorp.com/vagrant/install)
- Windows 11 Home tidak perlu Hyper-V. VirtualBox sudah cukup.

> Catatan RAM: default di-set Wazuh 4,5 GB, Windows 3 GB, Kali 1,5 GB (total ~9 GB). Bisa diubah lewat env `WAZUH_RAM`, `WIN_RAM`, `KALI_RAM`. Kalau laptop 8 GB, lihat bagian "Mode hemat RAM" di bawah.
>
> Catatan disk: VM Wazuh memakai ~20 GB (database vulnerability detection). Script install otomatis memperbesar root filesystem box ke 62 GB penuh.

## Cara pakai paling cepat (Windows, satu perintah)

```powershell
.\lab.ps1            # preflight -> bangun 3 VM -> jalankan 5 skenario -> output/evidence/coverage.md
.\lab.ps1 status     # cek kesehatan Wazuh + agent
.\lab.ps1 creds      # password dashboard
```

## Cara pakai manual (3 langkah)

```bash
# 1. clone project
git clone <repo-kamu> mini-soc-lab && cd mini-soc-lab

# 2. bangun semua VM (sekali, 20-40 menit tergantung internet)
vagrant up

# 3. buka dashboard dari browser laptop
#    https://localhost:8443   (user: admin, password: lihat output/credentials.txt)
```

Setelah itu, cek agent Windows sudah "Active" di menu **Agents**.

### Mode hemat RAM (laptop 8 GB)

```bash
# jalankan bertahap, matikan yang tidak dipakai
vagrant up wazuh
vagrant up windows
vagrant halt windows          # matikan dulu kalau mau jalankan Kali
WAZUH_RAM=4096 WIN_RAM=3072 KALI_RAM=2048 vagrant up
```

## Isi lab

| Folder | Isi |
|---|---|
| `Vagrantfile` | definisi 3 VM + jaringan |
| `scripts/wazuh-server/` | install Wazuh, konfigurasi agent terpusat, deploy rule, verifikasi |
| `scripts/windows/` | setup endpoint: Sysmon, agent, logging, user korban, Atomic Red Team |
| `scripts/kali/` | install tools serangan + wordlist |
| `rules/local_rules.xml` | 11 custom detection rule + 1 rule tuning false positive (range 100100-100140) |
| `integrations/telegram/` | notifikasi alert ke Telegram |
| `integrations/virustotal/` | cek hash file (FIM) ke VirusTotal |
| `scenarios/` | 5 skenario serangan, tiap folder ada `run` + `README` |
| `docs/` | panduan, template laporan insiden, laporan insiden dari hasil uji nyata |
| `lab.ps1` | orkestrator satu perintah (preflight, up, attack, evidence, status) |
| `output/evidence/` | bukti deteksi otomatis: `coverage.md`, contoh alert JSON per rule |

## 5 Skenario Serangan

| No | Skenario | Teknik MITRE | Dijalankan dari |
|---|---|---|---|
| 01 | [Brute Force SMB](scenarios/01-brute-force-smb/) | T1110 | Kali |
| 02 | [Encoded PowerShell](scenarios/02-encoded-powershell/) | T1059.001, T1027 | Windows |
| 03 | [Persistence (akun + schtask)](scenarios/03-persistence-akun-dan-schtask/) | T1136, T1098, T1053.005 | Windows |
| 04 | [File Integrity Monitoring](scenarios/04-file-integrity-monitoring/) | T1565.001 | Windows |
| 05 | [Atomic Red Team](scenarios/05-atomic-red-team/) | beragam | Windows |

Contoh menjalankan skenario 01:

```bash
vagrant ssh kali -c "bash /vagrant/scenarios/01-brute-force-smb/run.sh"
```

Lalu buka Wazuh > **Threat Hunting** untuk lihat alert-nya.

## Hasil uji deteksi (2026-12-06)

Dijalankan dengan `.\lab.ps1 attack`, bukti di [`output/evidence/coverage.md`](output/evidence/coverage.md).

| No | Skenario | Rule custom yang terpicu | Status |
|---|---|---|---|
| 01 | Brute Force SMB | 100130 (brute force), 100131 (login sukses = akun dibobol) | ✅ Terdeteksi |
| 02 | Encoded PowerShell | 100100 (+ bawaan 92057) | ✅ Terdeteksi |
| 03 | Persistence akun + schtask | 100101, 100102, 100103, 100105 (+ bawaan 60109, 60154, 60228) | ✅ Terdeteksi |
| 04 | File Integrity Monitoring | 100120 (modified, added, deleted) | ✅ Terdeteksi |
| 05 | Atomic Red Team (4 test) | 100100, 100103, 100104, 100107 (+ Defender 62123) | ✅ Terdeteksi |

Laporan insiden lengkap: [INC-01](docs/laporan/INC-2026-01-brute-force-smb.md), [INC-02](docs/laporan/INC-2026-02-encoded-powershell.md), [INC-03](docs/laporan/INC-2026-03-persistence-akun-schtask.md), [INC-04](docs/laporan/INC-2026-04-fim-folder-rahasia.md), [INC-05](docs/laporan/INC-2026-05-atomic-red-team.md).

### Yang dipelajari saat membangun lab ini

1. **Custom rule yang valid belum tentu pernah terpicu.** Rule proses awalnya menempel ke grup `sysmon_event1`. Ruleset bawaan Wazuh punya puluhan child rule di grup itu dan dievaluasi lebih dulu, jadi event "direbut" rule bawaan (mis. 92057) dan custom rule diam. Solusi: rule dipindah ke parent 67027 (Security Event 4688), yang tidak punya child bawaan. Hasilnya deteksi berlapis: Sysmon lewat rule bawaan, 4688 lewat custom rule.
2. **Regex harus diuji dengan data asli SIEM.** Decoder eventchannel menyimpan path ber-quote sebagai `\"C:\...\net.exe\"`, sehingga regex `net.exe\s+user` gagal. Dibuat [`test-rules-offline.py`](scripts/wazuh-server/test-rules-offline.py) untuk menguji semua regex terhadap command line nyata di `alerts.json`.
3. **Tuning false positive.** Rule bawaan 92213 (level 15) terpicu puluhan kali untuk file `__PSScriptPolicyTest_*.ps1` yang dibuat PowerShell sendiri. Rule 100140 menurunkannya ke level 0 hanya jika path **dan** proses pembuatnya cocok.
4. **FIM realtime bisa menggabungkan event cepat.** File yang dibuat lalu dihapus dalam milidetik tidak tercatat; butuh Sysmon Event 11/23 untuk visibilitas per operasi.
5. **IP statis tidak otomatis & korelasi "rule stealing" lagi.** Box Windows kadang ambil DHCP (mis. .102) bukan IP statis .20, dan profil jaringannya Public sehingga firewall memblok SMB dari Kali. `setup-endpoint.ps1` kini memaksa IP statis + profil Private. Selain itu login SMB sukses ditangkap rule bawaan 92652 bukan 60106, jadi rule korelasi 100131 diubah ke `if_group authentication_success`.
6. **Kapasitas.** Instalasi pertama gagal "No space left on device": box Ubuntu hanya memakai 31 dari 62 GB disk, sementara database vulnerability detection Wazuh butuh ~13 GB. Script install kini otomatis memperbesar LVM.

## Notifikasi (opsional)

**Telegram** (alert level >= 10 masuk HP):

```bash
vagrant ssh wazuh -c "sudo bash /vagrant/integrations/telegram/enable-telegram.sh <BOT_TOKEN> <CHAT_ID>"
```

**VirusTotal** (cek file baru di folder FIM):

```bash
vagrant ssh wazuh -c "sudo bash /vagrant/integrations/virustotal/enable-virustotal.sh <API_KEY>"
```

## Custom Rules

Edit `rules/local_rules.xml`, lalu deploy:

```bash
vagrant provision wazuh
```

Script deploy otomatis validasi rule dan rollback kalau ada yang salah, jadi manager tidak akan mati gara-gara typo. Detail tiap rule ada di komentar file itu.

## Dokumentasi & laporan

- [docs/PANDUAN.md](docs/PANDUAN.md) - alur belajar 7 hari, perintah harian, troubleshooting
- [docs/templates/](docs/templates/) - template laporan insiden
- [docs/laporan/](docs/laporan/) - 5 laporan insiden (INC-01 s.d. INC-05) dari hasil uji nyata

Tiap skenario sebaiknya ditutup dengan satu laporan insiden. Itu bagian paling bernilai untuk portofolio.

## Peringatan

Lab ini berisi tools dan teknik serangan **khusus untuk lingkungan terisolasi sendiri**. Jaringan `192.168.56.0/24` adalah host-only, tidak menyentuh jaringan lain. Jangan jalankan skenario ke sistem yang bukan milik lab ini. Password lemah dan konfigurasi longgar di lab sengaja dibuat untuk pembelajaran, bukan untuk produksi.

## Lisensi

MIT. Pakai bebas untuk belajar.
