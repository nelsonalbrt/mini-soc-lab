# Skenario 04: File Integrity Monitoring (FIM)

| Item | Isi |
|---|---|
| Taktik MITRE | Impact, Collection |
| Teknik | T1565.001 Stored Data Manipulation |
| Dijalankan di | VM Windows |
| Log sumber | Modul Syscheck Wazuh (realtime) |

## Cara jalan

```powershell
powershell -ExecutionPolicy Bypass -File C:\vagrant\scenarios\04-file-integrity-monitoring\run.ps1
```

## Yang harus muncul di Wazuh

| Rule ID | Level | Arti |
|---|---|---|
| 100120 | 10 | **(custom)** file di C:\LabSecrets berubah/ditambah/dihapus |
| 550/553/554 | - | FIM bawaan: modified/deleted/added |

Buka dashboard: modul **File Integrity Monitoring** untuk lihat before/after hash dan `report_changes`.

## Analisis

- FIM memberi tahu kapan file penting diubah, siapa (kalau audit on), dan apa yang berubah.
- Berguna untuk deteksi tampering, ransomware (massal), dan perubahan file config kritikal.
- Mitigasi: backup, hak akses file ketat, dan alerting cepat begitu folder sensitif disentuh.
