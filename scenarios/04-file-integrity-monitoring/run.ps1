<#
  Skenario 04: File Integrity Monitoring.
  Jalankan DI VM Windows. Mengubah isi folder C:\LabSecrets yang dipantau FIM realtime.
#>

$f = "C:\LabSecrets\gaji-karyawan.txt"

Write-Host "[*] Ubah file rahasia..." -ForegroundColor Cyan
Add-Content -Path $f -Value "baris baru ditambahkan attacker $(Get-Date)"
Start-Sleep 3

Write-Host "[*] Buat file baru..." -ForegroundColor Cyan
"data curian" | Out-File "C:\LabSecrets\exfil.txt" -Encoding utf8
# Jeda: kalau file dibuat lalu langsung dihapus (milidetik), FIM realtime tidak sempat mencatatnya.
Start-Sleep 8

Write-Host "[*] Hapus file..." -ForegroundColor Cyan
Remove-Item "C:\LabSecrets\exfil.txt" -Force

Write-Host "[+] Selesai. Cek Wazuh rule 100120 dan modul FIM (syscheck)." -ForegroundColor Green
