# Skenario 02: Encoded PowerShell

| Item | Isi |
|---|---|
| Taktik MITRE | Execution, Defense Evasion |
| Teknik | T1059.001 PowerShell, T1027 Obfuscated Files/Information |
| Dijalankan di | VM Windows |
| Log sumber | Sysmon Event ID 1, PowerShell Event ID 4104 |

## Cara jalan

RDP atau login ke VM Windows (192.168.56.20), buka PowerShell, lalu:

```powershell
powershell -ExecutionPolicy Bypass -File C:\vagrant\scenarios\02-encoded-powershell\run.ps1
```

## Yang harus muncul di Wazuh

| Rule ID | Level | Arti |
|---|---|---|
| 100100 | 12 | **(custom)** PowerShell encoded command terdeteksi |
| 92052 | 3+ | Sysmon process creation |

## Analisis

- Attacker pakai `-EncodedCommand` supaya isi perintah tidak langsung terbaca di command line dan lolos filter sederhana.
- Deteksi: cari pola `powershell -enc <base64 panjang>` di field `win.eventdata.commandLine`. Itu yang ditangkap rule custom 100100.
- Mitigasi: aktifkan Script Block Logging (sudah on di lab), Constrained Language Mode, dan application control (WDAC/AppLocker).
