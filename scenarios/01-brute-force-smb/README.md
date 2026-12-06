# Skenario 01: Brute Force SMB

| Item | Isi |
|---|---|
| Taktik MITRE | Credential Access |
| Teknik | T1110.001 Password Guessing, T1110.003 Password Spraying |
| Penyerang | Kali (192.168.56.30) |
| Target | Windows (192.168.56.20), user `labuser` |
| Log sumber | Windows Security Event 4625 (gagal), 4624 (sukses) |

## Cara jalan

```bash
vagrant ssh kali -c "bash /vagrant/scenarios/01-brute-force-smb/run.sh"
```

## Yang harus muncul di Wazuh

| Rule ID | Level | Arti |
|---|---|---|
| 60122 | 5 | Logon gagal, password salah (muncul berkali-kali) |
| **100130** | 12 | Custom korelasi: 8+ logon gagal dari IP yang sama dalam 2 menit |
| **100131** | 14 | Custom korelasi: logon **sukses** dari IP yang baru saja brute force (akun dibobol) |
| 60106 | 3 | Logon sukses, muncul di akhir saat password benar ketemu |

Query di Threat Hunting:

```
agent.name:win-endpoint AND data.win.system.eventID:(4625 OR 4624)
```

## Analisis yang ditulis di laporan

1. Pola: banyak 4625 dalam waktu singkat dari satu IP sumber, diikuti satu 4624.
2. Kenapa berbahaya: tidak ada akun yang normal gagal login belasan kali dalam hitungan detik.
3. Mitigasi: aktifkan account lockout policy, pakai password kuat, batasi akses SMB/RDP dengan firewall, aktifkan MFA.
