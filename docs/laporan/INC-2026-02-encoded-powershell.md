# Laporan Insiden - Eksekusi PowerShell dengan Encoded Command

| Field | Isi |
|---|---|
| ID Insiden | INC-2026-02 |
| Tanggal | 2026-12-06 |
| Analis | Nelson Arbet |
| Severity | High |
| Status | Closed (simulasi lab) |

> Semua waktu dalam UTC (WIB = UTC+7). Data diambil dari `alerts.json` Wazuh, bukti mentah ada di `output/evidence/alerts-100100.json`.

## 1. Ringkasan Eksekutif
Pada 12:08:57 UTC, host `win-endpoint` menjalankan `powershell.exe -NoProfile -EncodedCommand <Base64>`. Teknik ini dipakai attacker untuk menyembunyikan perintah dari pengamatan sekilas dan dari filter berbasis kata kunci. Dua rule menangkapnya: custom rule 100100 (level 12) dan rule bawaan 92057 (level 12). Setelah di-decode, isi perintahnya hanya `Write-Output "halo dari encoded command - simulasi lab"`, jadi tidak ada dampak.

## 2. Timeline
| Waktu (UTC) | Kejadian | Sumber bukti |
|---|---|---|
| 12:08:22 | Login jaringan akun `vagrant` lewat NTLM (sesi WinRM pengujian) | Rule 92652, Event 4624 |
| 12:08:57.521 | Proses `powershell.exe -NoProfile -EncodedCommand VwByAGkAdABl...` dibuat, parent `powershell.exe` | Rule **100100**, Event 4688 |
| 12:08:57 | Sysmon Event 1 untuk proses yang sama: "Powershell.exe spawned a powershell process which executed a base64 encoded command" | Rule 92057 |

## 3. Detail Teknis
- **Host terdampak:** win-endpoint (192.168.56.20), agent ID 001
- **Akun:** `vagrant` (Administrator lokal)
- **Teknik MITRE:** T1059.001 PowerShell, T1027 Obfuscated Files or Information
- **Rule Wazuh:** 100100 (level 12, custom), 92057 (level 12, bawaan)

### Bukti
```
rule.id      : 100100
commandLine  : "C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -EncodedCommand VwByAGkAdABlAC0ATwB1AHQAcAB1AHQAIAAiAGgAYQBsAG8A...
parent       : C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe
user         : vagrant
```
Decode payload (PowerShell memakai UTF-16LE):
```powershell
[Text.Encoding]::Unicode.GetString([Convert]::FromBase64String('VwByAGkAdABlAC0A...'))
# -> Write-Output "halo dari encoded command - simulasi lab"
```

## 4. Analisis
Admin jarang punya alasan sah memakai `-EncodedCommand` secara interaktif. Pola ini umum di loader malware, makro dokumen, dan tool C2. Karena isinya Base64, analis wajib decode dulu sebelum memutuskan. Di insiden ini hasil decode jinak.

Saat pengujian pertama, rule 100100 **tidak** muncul. Penyebabnya: rule ini awalnya menempel ke grup `sysmon_event1`, dan ruleset bawaan Wazuh punya puluhan child rule di grup yang sama (`0800-sysmon_id_1.xml`). Wazuh mengevaluasi child rule sesuai urutan load dan berhenti di yang pertama cocok, jadi 92057 "merebut" event-nya. Rule kemudian dipindah ke parent 67027 (Security Event 4688), yang tidak punya child bawaan. Setelah itu kedua sumber (Sysmon dan 4688) sama-sama menghasilkan alert, jadi ada deteksi berlapis.

## 5. Dampak
Tidak ada. Payload hanya mencetak teks. Pada insiden nyata, perintah yang sama bisa mengunduh dan menjalankan payload tahap kedua.

## 6. Respons & Mitigasi
- Containment: decode payload, cek proses anak dan koneksi jaringan dari PID terkait (Sysmon Event 3), isolasi host jika payload berbahaya.
- Hardening: aktifkan PowerShell Constrained Language Mode untuk user non-admin, AppLocker/WDAC, dan pertahankan Script Block Logging (Event 4104) supaya isi perintah setelah decode ikut tercatat.

## 7. Lesson Learned
- Satu sumber log tidak cukup. Sysmon memberi hash dan parent process, Event 4688 memberi jalur deteksi cadangan yang tidak berebut dengan rule bawaan.
- Uji setiap custom rule dengan serangan nyata. Rule yang lolos validasi sintaks belum tentu pernah terpicu.
