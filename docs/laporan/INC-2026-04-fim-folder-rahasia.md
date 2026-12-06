# Laporan Insiden - Perubahan File di Folder Rahasia (FIM)

| Field | Isi |
|---|---|
| ID Insiden | INC-2026-04 |
| Tanggal | 2026-12-06 |
| Analis | Nelson Arbet |
| Severity | Medium |
| Status | Closed (simulasi lab) |

> Semua waktu dalam UTC (WIB = UTC+7). Bukti mentah: `output/evidence/alerts-100120.json`.

## 1. Ringkasan Eksekutif
File Integrity Monitoring (FIM) realtime Wazuh mendeteksi tiga perubahan di `C:\LabSecrets` dalam 11 detik: file `gaji-karyawan.txt` dimodifikasi, file baru `exfil.txt` dibuat, lalu `exfil.txt` dihapus. Polanya cocok dengan pelaku yang mengubah data lalu menyiapkan dan membersihkan file staging. Semua tercatat oleh rule custom 100120.

## 2. Timeline
| Waktu (UTC) | Kejadian | MD5 setelah | Sumber bukti |
|---|---|---|---|
| 12:18:54.217 | `c:\labsecrets\gaji-karyawan.txt` **modified** (baris baru ditambahkan) | `4e81718a5661f8e3dbe6ee5ff3aff27d` | Rule **100120** |
| 12:18:57.085 | `c:\labsecrets\exfil.txt` **added** | `4169e48e89352e886870962c474cf9cd` | Rule **100120** |
| 12:19:05.027 | `c:\labsecrets\exfil.txt` **deleted** | - | Rule **100120** |

## 3. Detail Teknis
- **Host terdampak:** win-endpoint (192.168.56.20)
- **Folder yang dipantau:** `C:\LabSecrets` (`realtime="yes" report_changes="yes" check_all="yes"`), konfigurasi terpusat di `agent.conf`
- **Teknik MITRE:** T1565.001 Stored Data Manipulation
- **Rule Wazuh:** 100120 (level 10, custom, child dari grup `syscheck`)

### Bukti
```
rule.id        : 100120
syscheck.path  : c:\labsecrets\gaji-karyawan.txt
syscheck.event : modified
md5_after      : 4e81718a5661f8e3dbe6ee5ff3aff27d
```
Karena `report_changes="yes"`, Wazuh juga menyimpan diff isi file (field `syscheck.diff`), jadi analis bisa melihat baris apa yang ditambahkan tanpa login ke host.

## 4. Analisis
Folder data sensitif seharusnya jarang berubah. Modifikasi diikuti pembuatan file baru yang lalu dihapus beberapa detik kemudian adalah pola staging data: kumpulkan di satu file, kirim, hapus jejak. Meskipun file sudah dihapus, FIM tetap menyimpan hash-nya, jadi hash `4169e48e...` bisa dicari di host lain.

Temuan saat pengujian: pada versi awal skenario, `exfil.txt` dibuat dan dihapus dalam hitungan milidetik dan FIM realtime **hanya** mencatat event `modified`. Event added/deleted hilang. Skenario diberi jeda 8 detik agar mendekati perilaku nyata. Pelajaran untuk deteksi: FIM bukan pengganti Sysmon Event 11/23 (file create/delete), yang mencatat per operasi.

## 5. Dampak
Integritas `gaji-karyawan.txt` rusak (data dummy). Tidak ada bukti exfiltrasi jaringan di skenario ini.

## 6. Respons & Mitigasi
- Containment: pulihkan file dari backup, bandingkan dengan diff di alert, cari proses penulis lewat Sysmon Event 11 (target filename sama, waktu sama).
- Hardening: batasi ACL folder sensitif, aktifkan audit object access (Event 4663) untuk folder tersebut supaya nama user penulis ikut tercatat.

## 7. Lesson Learned
- FIM menjawab "apa yang berubah", tapi tidak selalu "siapa". Gabungkan dengan Sysmon/4663 untuk atribusi.
- Event yang sangat cepat bisa tergabung. Jangan anggap tidak ada alert berarti tidak ada aktivitas.
- Integrasi VirusTotal (`integrations/virustotal/`) bisa otomatis mengecek hash file baru di folder ini.
