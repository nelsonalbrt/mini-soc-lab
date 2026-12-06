# Laporan Insiden - Brute Force SMB Sukses terhadap win-endpoint

| Field | Isi |
|---|---|
| ID Insiden | INC-2026-01 |
| Tanggal | 2026-12-06 |
| Analis | Nelson Arbet |
| Severity | Critical |
| Status | Closed (simulasi lab) |

> Semua waktu dalam UTC (WIB = UTC+7). Data dari `alerts.json` Wazuh, bukti mentah di `output/evidence/alerts-100130.json` dan `alerts-100131.json`.

## 1. Ringkasan Eksekutif
Dari host Kali (192.168.56.30), akun `labuser` di `win-endpoint` diserang dengan percobaan password berulang lewat SMB. Setelah 15 percobaan gagal beruntun, percobaan ke-16 berhasil dengan password `Summer2026!`. Wazuh mendeteksi pola brute force (rule 100130, level 12) dan secara khusus menandai login sukses yang menyusul sebagai akun terkompromi (rule 100131, level 14). Ini insiden paling parah dari lima skenario karena pelaku memperoleh kredensial valid.

## 2. Timeline
| Waktu (UTC) | Kejadian | Sumber bukti |
|---|---|---|
| 12:55:29.381 | Percobaan login gagal pertama untuk `labuser` dari 192.168.56.30 (Event 4625, status 0xc000006d) | Rule 60122 |
| 12:55:29.4xx | 15 percobaan gagal beruntun dalam < 1 detik, satu IP, satu akun | Rule 60122 (x15+) |
| 12:55:29 | Ambang brute force tercapai (8+ gagal dari IP sama dalam 2 menit) | Rule **100130** (level 12) |
| 12:55:29 | Login **berhasil** untuk `labuser` dari IP yang sama (Event 4624, logon type 3 - network) | Event 4624 / rule 92652 |
| 12:55:29 | Korelasi: login sukses setelah brute force dari IP sama = akun dibobol | Rule **100131** (level 14) |

> Catatan: semua stempel waktu berdekatan karena `nxc` mengirim percobaan sangat cepat dan Wazuh memproses batch log hampir bersamaan. Di serangan nyata rentangnya lebih panjang, tetapi pola (banyak 4625 lalu 4624 dari IP sama) identik.

## 3. Detail Teknis
- **Host terdampak:** win-endpoint (192.168.56.20), agent ID 001
- **Sumber serangan:** 192.168.56.30 (Kali attacker)
- **Akun target:** `labuser` (anggota grup Users)
- **Protokol:** SMB (445/tcp), autentikasi NTLM, SMB signing: False
- **Teknik MITRE:** T1110.001 Password Guessing, T1078 Valid Accounts
- **Rule Wazuh:** 60122 (gagal, bawaan), 100130 (korelasi brute force, custom level 12), 100131 (login sukses pasca brute force, custom level 14)

### Bukti
```
12:55:29 60122  labuser  192.168.56.30  Event 4625 status 0xc000006d (bad password)  [x15]
12:55:29 100130 level 12 192.168.56.30  Brute force - 8+ logon gagal dari IP 192.168.56.30 dalam 2 menit
12:55:29 100131 level 14 192.168.56.30  Login SUKSES setelah brute force - akun kemungkinan dibobol
```
Konfirmasi dari sisi attacker (log `nxc`):
```
SMB  192.168.56.20  445  [-] labuser:password    STATUS_LOGON_FAILURE
... (14 password gagal lainnya) ...
SMB  192.168.56.20  445  [+] labuser:Summer2026!
```

## 4. Analisis
Lebih dari 15 kegagalan login dalam hitungan detik dari satu IP ke satu akun bukan perilaku pengguna normal; itu tool otomatis. Diikuti login sukses dari IP yang sama, artinya password lemah akhirnya tertebak dan pelaku kini memegang kredensial valid. Account lockout dimatikan di lab ini untuk mendemokan serangan (`net accounts /lockoutthreshold:0`); di produksi lockout akan menghentikan serangan jauh lebih awal.

Dua custom rule saling melengkapi:
- **100130** menjawab "apakah sedang ada brute force?" (deteksi dini, bahkan jika gagal semua).
- **100131** menjawab "apakah brute force-nya berhasil?" (eskalasi ke Critical, perlu respons segera).

Temuan saat membangun: pada versi awal, rule 100131 memakai `if_sid 60106` untuk event sukses. Tapi logon jaringan SMB yang sukses ditangkap rule bawaan 92652 (NTLM remote logon), bukan 60106. Karena keduanya di grup `authentication_success`, rule diubah memakai `if_group authentication_success` sehingga menangkap event sukses yang sebenarnya. Ini pola "rule bawaan merebut event" yang sama seperti pada rule proses (lihat INC-02).

## 5. Dampak
Akun `labuser` terkompromi; pelaku bisa login kapan saja dengan kredensial valid. Belum ada bukti privilege escalation lanjutan pada insiden ini, tetapi akun valid adalah pijakan untuk langkah berikutnya (lihat INC-03 persistence).

## 6. Respons & Mitigasi
- Containment: disable akun `labuser`, reset password, putus sesi aktif, blokir 192.168.56.30 di firewall.
- Investigasi: cek apa yang dilakukan akun setelah login sukses (proses, akses file, pergerakan lateral).
- Hardening:
  - Account lockout (mis. 5 gagal / 15 menit).
  - Password policy kuat + larang password musiman (`Summer2026!`, `Winter2026!`).
  - Batasi SMB/RDP lewat firewall ke sumber tepercaya saja.
  - Aktifkan SMB signing.
  - Pertimbangkan MFA untuk akses jarak jauh.

## 7. Lesson Learned
- Deteksi brute force tidak cukup hanya menghitung kegagalan; yang paling penting adalah menandai **kegagalan diikuti keberhasilan dari IP yang sama**. Rule 100131 inilah yang mengubah "ada yang mencoba" menjadi "sudah kebobolan".
- Korelasi rule harus diuji terhadap event yang sebenarnya dihasilkan SIEM. `if_sid` yang menunjuk rule bawaan yang salah akan membuat korelasi diam tanpa error.
