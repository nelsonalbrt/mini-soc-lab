# Detection Coverage - Mini SOC Lab

Dibuat otomatis: 2026-12-06T12:57:20Z dari `alerts.json` Wazuh (alert sejak `2026-12-06T12:08`).

| Skenario | Rule | Deskripsi | Level | Jumlah alert | Pertama | Terakhir |
|---|---|---|---|---|---|---|
| 01 Brute Force SMB (T1110) | 60122 | Logon Failure - Unknown user or bad password | 5 | 39 | 2026-12-06T12:51:32.157+0000 | 2026-12-06T12:55:35.074+0000 |
| 01 Brute Force SMB (T1110) | 100130 | SOC-LAB: Brute force - 8+ logon gagal dari IP 192.168.56.30 dalam 2 menit | 12 | 4 | 2026-12-06T12:51:32.371+0000 | 2026-12-06T12:55:29.661+0000 |
| 01 Brute Force SMB (T1110) | 100131 | SOC-LAB: Login SUKSES setelah brute force dari IP 192.168.56.30 - akun kemungkinan dibobol | 14 | 1 | 2026-12-06T12:55:29.702+0000 | 2026-12-06T12:55:29.702+0000 |
| 02 Encoded PowerShell (T1059.001, T1027) | 100100 | SOC-LAB: PowerShell dijalankan dengan encoded command (kemungkinan obfuscation) | 12 | 3 | 2026-12-06T12:08:57.521+0000 | 2026-12-06T12:13:05.546+0000 |
| 03 Persistence: akun + admin + schtask (T1136, T1098, T1053.005) | 100101 | SOC-LAB: Akun lokal baru dibuat lewat command line (net user /add) | 12 | 2 | 2026-12-06T12:09:39.268+0000 | 2026-12-06T12:09:39.300+0000 |
| 03 Persistence: akun + admin + schtask (T1136, T1098, T1053.005) | 100102 | SOC-LAB: User ditambahkan ke grup Administrators | 12 | 2 | 2026-12-06T12:09:39.453+0000 | 2026-12-06T12:09:39.467+0000 |
| 03 Persistence: akun + admin + schtask (T1136, T1098, T1053.005) | 100103 | SOC-LAB: Scheduled task dibuat lewat schtasks (kemungkinan persistence) | 10 | 3 | 2026-12-06T12:09:39.506+0000 | 2026-12-06T12:13:16.407+0000 |
| 03 Persistence: akun + admin + schtask (T1136, T1098, T1053.005) | 100105 | SOC-LAB: Perintah discovery akun/domain terdeteksi | 8 | 1 | 2026-12-06T12:09:39.553+0000 | 2026-12-06T12:09:39.553+0000 |
| 04 File Integrity Monitoring (T1565.001) | 100120 | SOC-LAB: File di folder rahasia C:\LabSecrets berubah/ditambah/dihapus | 10 | 4 | 2026-12-06T12:10:56.495+0000 | 2026-12-06T12:19:05.027+0000 |
| 05 Atomic Red Team (beragam) | 100100 | SOC-LAB: PowerShell dijalankan dengan encoded command (kemungkinan obfuscation) | 12 | 3 | 2026-12-06T12:08:57.521+0000 | 2026-12-06T12:13:05.546+0000 |
| 05 Atomic Red Team (beragam) | 100103 | SOC-LAB: Scheduled task dibuat lewat schtasks (kemungkinan persistence) | 10 | 3 | 2026-12-06T12:09:39.506+0000 | 2026-12-06T12:13:16.407+0000 |
| 05 Atomic Red Team (beragam) | 100104 | SOC-LAB: certutil dipakai untuk download file (LOLBin) | 12 | 1 | 2026-12-06T12:14:09.168+0000 | 2026-12-06T12:14:09.168+0000 |
| 05 Atomic Red Team (beragam) | 100105 | SOC-LAB: Perintah discovery akun/domain terdeteksi | 8 | 1 | 2026-12-06T12:09:39.553+0000 | 2026-12-06T12:09:39.553+0000 |
| 05 Atomic Red Team (beragam) | 100107 | SOC-LAB: Enumerasi akun/grup lokal (net user / net localgroup) | 6 | 7 | 2026-12-06T12:13:21.684+0000 | 2026-12-06T12:13:22.125+0000 |

## Ringkasan per skenario

| Skenario | Status |
|---|---|
| 01 | ✅ Terdeteksi |
| 02 | ✅ Terdeteksi |
| 03 | ✅ Terdeteksi |
| 04 | ✅ Terdeteksi |
| 05 | ✅ Terdeteksi |

## Top 15 rule (semua alert dalam periode)

| Rule | Level | Deskripsi | Jumlah |
|---|---|---|---|
| 67027 | 3 | A process was created. | 154 |
| 5502 | 3 | PAM: Login session closed. | 43 |
| 67028 | 3 | Special privileges assigned to new logon. | 40 |
| 5501 | 3 | PAM: Login session opened. | 40 |
| 60122 | 5 | Logon Failure - Unknown user or bad password | 39 |
| 60137 | 3 | Windows User Logoff | 23 |
| 5402 | 3 | Successful sudo to ROOT executed. | 23 |
| 92652 | 6 | Successful Remote Logon Detected - User:\\vagrant - NTLM authentication, possible pass-the-hash attack. | 22 |
| 92213 | 15 | Executable file dropped in folder commonly used by malware | 18 |
| 67022 | 3 | Non network or service local logon. | 18 |
| 67023 | 3 | Non service account logged off. | 17 |
| 5715 | 3 | sshd: authentication success. | 17 |
| 92052 | 4 | Windows command prompt started by an abnormal process | 12 |
| 60228 | 4 | A scheduled task was created | 8 |
| 100107 | 6 | SOC-LAB: Enumerasi akun/grup lokal (net user / net localgroup) | 7 |
