# Skenario 03: Persistence (Akun Baru + Scheduled Task)

| Item | Isi |
|---|---|
| Taktik MITRE | Persistence, Privilege Escalation |
| Teknik | T1136.001 Create Account, T1098 Account Manipulation, T1053.005 Scheduled Task |
| Dijalankan di | VM Windows (Administrator) |
| Log sumber | Sysmon Event 1, Security Event 4720/4732/4698 |

## Cara jalan

```powershell
powershell -ExecutionPolicy Bypass -File C:\vagrant\scenarios\03-persistence-akun-dan-schtask\run.ps1
```

## Yang harus muncul di Wazuh

| Rule ID | Level | Arti |
|---|---|---|
| 100101 | 12 | **(custom)** net user /add |
| 100102 | 12 | **(custom)** user ditambah ke Administrators |
| 100103 | 10 | **(custom)** schtasks /create |
| 100105 | 8 | **(custom)** whoami /all (discovery) |
| 60109/60110 | - | perubahan akun bawaan Wazuh |

## Analisis

- Tiga aksi ini pola klasik: attacker bikin akun sendiri, naikkan hak akses, lalu pasang scheduled task supaya tetap bertahan setelah reboot.
- Deteksi berlapis: sekali lihat `net user /add` + `net localgroup administrators /add` berurutan dalam hitungan detik dari proses yang sama, itu sinyal kuat.
- Mitigasi: batasi siapa yang boleh bikin akun lokal, monitor Event 4720/4732/4698, principle of least privilege.

## Jangan lupa cleanup

```powershell
powershell -ExecutionPolicy Bypass -File C:\vagrant\scenarios\03-persistence-akun-dan-schtask\cleanup.ps1
```
