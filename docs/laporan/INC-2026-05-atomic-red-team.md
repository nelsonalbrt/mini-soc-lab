# Laporan Insiden - Emulasi Adversary dengan Atomic Red Team

| Field | Isi |
|---|---|
| ID Insiden | INC-2026-05 |
| Tanggal | 2026-12-06 |
| Analis | Nelson Arbet |
| Severity | High |
| Status | Closed (simulasi lab) |

> Semua waktu dalam UTC (WIB = UTC+7). Atomic test dijalankan oleh `scenarios/05-atomic-red-team/run.ps1`.

## 1. Ringkasan Eksekutif
Empat atomic test Red Canary dijalankan di `win-endpoint` untuk menguji coverage deteksi: encoded PowerShell, scheduled task, enumerasi akun lokal, dan download file memakai `certutil`. Keempatnya terdeteksi oleh custom rule Wazuh. Teknik `certutil` juga dideteksi dan diblokir oleh Microsoft Defender, dan event Defender ikut masuk ke Wazuh.

## 2. Hasil per test
| Atomic test | MITRE | Waktu (UTC) | Rule custom | Rule bawaan / sumber lain | Hasil |
|---|---|---|---|---|---|
| T1059.001-17 PowerShell Command Execution | T1059.001, T1027 | 12:13:05 | **100100** (x2: cmd.exe dan powershell.exe) | 92057, 91822 | Terdeteksi |
| T1053.005-2 Scheduled task Local | T1053.005 | 12:13:16 | **100103** (x2) | 60228 (task `\spawn`) | Terdeteksi |
| T1087.001-8 Enumerate all accounts (Local) | T1087.001 | 12:13:21-22 | **100107** (x7) | - | Terdeteksi |
| T1105-7 certutil download (urlcache) | T1105 | 12:14:09 | **100104** | Defender 62123 (level 12) dan 62124 | Terdeteksi + diblokir |

## 3. Detail Teknis
- **Host:** win-endpoint (192.168.56.20)
- **Framework:** Invoke-AtomicRedTeam, folder `C:\AtomicRedTeam` (dikecualikan dari Defender, tetapi `certutil` tetap terdeteksi karena berjalan dari `System32`)

### Bukti utama
```
12:13:05 100100 powershell.exe  -e  JgAgACgAZwBjAG0AIAAoACcAaQBlAHsAMAB9ACcA...   (parent cmd.exe)
12:13:16 100103 SCHTASKS  /Create /SC ONCE /TN spawn /TR C:\windows\system32\cmd.exe /ST 20:10
12:13:21 100107 "cmd.exe" /c net user & dir c:\Users\ & cmdkey.exe /list & net localgroup "Users"
12:14:09 100104 "cmd.exe" /c cmd /c certutil -urlcache -split -f https://raw.githubusercontent.com/.../LICENSE.txt Atomic-license.txt
12:14:10 62123  Defender: Trojan:Win32/Ceprolad.A (Severe) - CmdLine certutil -urlcache ...
12:15:09 62124  Defender: action = Remove
```

## 4. Analisis
- **Deteksi berlapis bekerja.** Untuk T1059.001, custom rule (4688) dan rule bawaan (Sysmon) sama-sama terpicu. Kalau salah satu sumber log mati, deteksi tetap ada.
- **Defender vs SIEM.** Pada percobaan pertama (11:57 UTC), Defender memblokir `certutil` sebelum proses berjalan ("Access is denied"). Wazuh tetap menerima event Defender 62123. Ini menunjukkan nilai mengirim log EDR/AV ke SIEM: blokir yang berhasil tetap perlu diinvestigasi karena menandakan ada pelaku di host.
- **Volume.** T1087.001 menghasilkan 7 alert level 6 dalam 1 detik karena `net.exe` memanggil `net1.exe`. Di produksi, alert ini sebaiknya diagregasi (frequency rule) atau diturunkan untuk akun admin yang dikenal.

## 5. Dampak
Tidak ada. Semua test memiliki cleanup dan dijalankan di lab terisolasi.

## 6. Respons & Mitigasi
- Lanjutkan atomic test lain yang memetakan gap (misalnya T1003 credential dumping, T1547 registry run keys) dan tambah rule untuk yang belum terdeteksi.
- Jadwalkan pengujian ulang setelah setiap perubahan rule (regression test deteksi).

## 7. Lesson Learned
- Atomic Red Team adalah cara cepat membuktikan rule bekerja, bukan cuma valid secara sintaks.
- Tuning: rule bawaan 92213 (level 15) memicu belasan alert palsu untuk file `__PSScriptPolicyTest_*.ps1` yang dibuat PowerShell sendiri. Rule 100140 menurunkannya ke level 0 hanya jika path dan proses pembuatnya cocok. Setelah tuning, alert palsu berhenti (diverifikasi: jumlah 92213 tetap 72 setelah sesi PowerShell baru).
