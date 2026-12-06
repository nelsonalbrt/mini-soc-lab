# Laporan Insiden - [Judul Singkat]

| Field | Isi |
|---|---|
| ID Insiden | INC-2026-XX |
| Tanggal | YYYY-MM-DD |
| Analis | Nelson Arbet |
| Severity | Low / Medium / High / Critical |
| Status | Open / Investigating / Closed |

## 1. Ringkasan Eksekutif
Dua tiga kalimat: apa yang terjadi, dampaknya apa, sudah ditangani atau belum.

## 2. Timeline
| Waktu | Kejadian | Sumber bukti |
|---|---|---|
| 10:00:01 | Percobaan login gagal pertama | Event 4625 |
| 10:00:08 | Login berhasil | Event 4624 |

## 3. Detail Teknis
- **Host terdampak:** win-endpoint (192.168.56.20)
- **Sumber serangan:** 192.168.56.30
- **Teknik MITRE:** Txxxx
- **Rule Wazuh yang trigger:** 100xxx (level xx)

### Bukti (screenshot / log)
```
tempel potongan alert JSON atau screenshot di sini
```

## 4. Analisis
Jelaskan apa artinya pola log ini, kenapa dianggap serangan, apa yang berhasil/gagal dilakukan attacker.

## 5. Dampak
Data apa yang terekspos? Sistem apa yang terpengaruh? Seberapa parah?

## 6. Respons & Mitigasi
- Tindakan segera (containment): ...
- Perbaikan jangka panjang (hardening): ...

## 7. Lesson Learned
Apa yang bisa dipelajari, rule/deteksi apa yang perlu ditambah.
