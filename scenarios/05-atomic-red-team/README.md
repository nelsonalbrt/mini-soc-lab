# Skenario 05: Atomic Red Team

| Item | Isi |
|---|---|
| Taktik MITRE | Beragam (Execution, Persistence, Discovery, Command & Control) |
| Tools | Red Canary Atomic Red Team |
| Dijalankan di | VM Windows (Administrator) |
| Log sumber | Sysmon, PowerShell, Security |

Atomic Red Team adalah kumpulan test kecil yang tiap test-nya terpetakan ke satu teknik MITRE ATT&CK. Cocok untuk menguji apakah deteksi SOC kamu "melihat" teknik tertentu.

## Cara jalan

Cek prasyarat dulu (tidak mengeksekusi serangan):

```powershell
powershell -ExecutionPolicy Bypass -File C:\vagrant\scenarios\05-atomic-red-team\run.ps1 -CheckOnly
```

Jalankan test (otomatis cleanup setelah tiap test):

```powershell
powershell -ExecutionPolicy Bypass -File C:\vagrant\scenarios\05-atomic-red-team\run.ps1
```

## Yang dilakukan

| Atomic test (nama) | Teknik MITRE | Rule custom yang relevan |
|---|---|---|
| PowerShell Command Execution | T1059.001 | 100100 |
| Scheduled task Local | T1053.005 | 100103 |
| Enumerate all accounts on Windows (Local) | T1087.001 | 100107 / 100105 |
| certutil download (urlcache) | T1105 | 100104 |

Test dipanggil lewat `-TestNames` (bukan nomor) supaya tetap benar walau urutan test di repo Atomic berubah.

## Analisis

- Tujuan latihan ini: ukur **detection coverage**. Untuk tiap teknik, apakah ada alert? Kalau tidak, berarti ada gap deteksi yang perlu dibuatkan rule.
- Buka modul **MITRE ATT&CK** di Wazuh untuk lihat teknik mana saja yang ketangkap.
- Output latihan: tabel "teknik vs terdeteksi/tidak" sebagai dasar perbaikan rule.
