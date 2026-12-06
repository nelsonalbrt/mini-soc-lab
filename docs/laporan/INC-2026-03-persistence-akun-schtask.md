# Laporan Insiden - Persistence: Akun Backdoor, Admin, dan Scheduled Task

| Field | Isi |
|---|---|
| ID Insiden | INC-2026-03 |
| Tanggal | 2026-12-06 |
| Analis | Nelson Arbet |
| Severity | Critical |
| Status | Closed (simulasi lab, artefak sudah dibersihkan) |

> Semua waktu dalam UTC (WIB = UTC+7). Bukti mentah: `output/evidence/alerts-10010{1,2,3,5}.json`.

## 1. Ringkasan Eksekutif
Dalam satu detik (12:09:39 UTC) di host `win-endpoint`, akun baru `svc_backup` dibuat, langsung dimasukkan ke grup Administrators, lalu scheduled task `LabUpdater` dibuat agar menjalankan PowerShell sebagai SYSTEM setiap ada logon. Pelaku juga menjalankan `whoami /all`. Ini pola klasik attacker yang mengamankan akses permanen. Semua langkah terdeteksi oleh custom rule dan rule bawaan. Akun dan task dihapus pada 12:10:25 UTC.

## 2. Timeline
| Waktu (UTC) | Kejadian | Sumber bukti |
|---|---|---|
| 12:09:39.268 | `net.exe user svc_backup P@ssw0rdLab123 /add` (parent: powershell.exe) | Rule **100101**, Event 4688 |
| 12:09:39.300 | `net1 user svc_backup ... /add` (proses anak net.exe) | Rule **100101** |
| 12:09:39 | Akun `svc_backup` dibuat dan diaktifkan | Rule 60109, Event 4720/4722 |
| 12:09:39.453 | `net.exe localgroup administrators svc_backup /add` | Rule **100102** |
| 12:09:39 | Grup Administrators berubah, member SID `...-1005` | Rule 60154 (level 12), Event 4732 |
| 12:09:39.506 | `schtasks.exe /create /tn LabUpdater /tr "powershell.exe ..." /sc onlogon /ru SYSTEM` | Rule **100103**, Event 4688 |
| 12:09:39 | Task `\LabUpdater` terdaftar | Rule 60228, Event 4698 |
| 12:09:39.553 | `whoami.exe /all` (discovery hak akses) | Rule **100105** |
| 12:10:25 | Cleanup: grup Administrators berubah lagi, akun `svc_backup` dihapus | Rule 60154, 60111 |

## 3. Detail Teknis
- **Host terdampak:** win-endpoint (192.168.56.20), agent ID 001
- **Akun pelaku:** `vagrant` (Administrator lokal)
- **Artefak:** akun `svc_backup`, task `\LabUpdater`
- **Teknik MITRE:** T1136.001 Create Local Account, T1098 Account Manipulation, T1053.005 Scheduled Task, T1087 Account Discovery
- **Rule Wazuh:** 100101, 100102 (level 12), 100103 (level 10), 100105 (level 8), plus bawaan 60109, 60154, 60228

### Bukti
```
12:09:39 100101 "C:\Windows\system32\net.exe" user svc_backup P@ssw0rdLab123 /add
12:09:39 100102 "C:\Windows\system32\net.exe" localgroup administrators svc_backup /add
12:09:39 100103 "C:\Windows\system32\schtasks.exe" /create /tn LabUpdater /tr "powershell.exe -NoProfile -Command Write-Output lab" /sc onlogon /ru SYSTEM /f
12:09:39 100105 "C:\Windows\system32\whoami.exe" /all
```

## 4. Analisis
Urutan "buat akun -> jadikan admin -> pasang task SYSTEM" dalam satu detik menunjukkan skrip otomatis, bukan admin yang bekerja manual. Password akun ditulis polos di command line, sehingga terekam di Event 4688. Ini juga berarti password tersebut sekarang ada di SIEM dan harus dianggap bocor.

Dua lapis deteksi saling menguatkan:
1. **Command line** (custom rule 1001xx): menangkap niat pelaku, termasuk password dan target task.
2. **Event audit akun/task** (60109, 60154, 60228): menangkap perubahan state, walaupun pelaku memakai API selain `net.exe` (misalnya PowerShell `New-LocalUser`).

Catatan tuning: rule 60228 juga terpicu untuk task `WinRM_Elevated_Shell_*` yang dibuat Vagrant sendiri. Di lingkungan produksi, task semacam ini perlu di-whitelist berdasarkan nama dan pembuatnya.

Pada uji pertama, rule 100101-100103 tidak terpicu untuk `net.exe` karena decoder eventchannel menyimpan path ber-quote sebagai `\"C:\\...\\net.exe\"`. Regex diperbaiki agar menerima `[\\"]*` setelah nama exe.

## 5. Dampak
Seandainya nyata: pelaku punya akun admin cadangan dan eksekusi kode sebagai SYSTEM di setiap logon. Reset password akun utama tidak akan cukup untuk mengusir pelaku.

## 6. Respons & Mitigasi
- Containment: disable lalu hapus `svc_backup`, hapus task `LabUpdater` (`scenarios/03-.../cleanup.ps1`), cek logon akun tersebut (Event 4624 dengan targetUserName `svc_backup`).
- Investigasi: cari bagaimana akun `vagrant` dipakai pelaku (sesi WinRM 12:08-12:09).
- Hardening: LAPS untuk password admin lokal, batasi anggota Administrators, alert prioritas tinggi untuk 4732 di luar jam kerja.

## 7. Lesson Learned
- Korelasi tambahan yang layak dibuat: "akun baru + masuk Administrators dalam 60 detik" sebagai satu alert Critical.
- Regex terhadap command line harus diuji dengan data asli dari SIEM, bukan dengan contoh yang diketik manual. Script `scripts/wazuh-server/test-rules-offline.py` dibuat untuk ini.
