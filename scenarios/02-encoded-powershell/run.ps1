<#
  Skenario 02: PowerShell dengan encoded command.
  Jalankan DI VM Windows (bukan Kali), dari PowerShell:
    vagrant ssh windows      # kalau pakai winrm: vagrant winrm ... atau RDP ke 192.168.56.20
  atau salin-tempel isi file ini ke PowerShell di Windows.

  Ini meniru teknik attacker yang menyembunyikan perintah di balik Base64.
  Perintah di dalamnya cuma menulis teks (tidak berbahaya) -- khusus lab.
#>

# Perintah jinak: hanya menampilkan teks. Di-encode persis seperti attacker.
$plain = 'Write-Output "halo dari encoded command - simulasi lab"'
$bytes = [System.Text.Encoding]::Unicode.GetBytes($plain)
$enc   = [Convert]::ToBase64String($bytes)

Write-Host "[*] Menjalankan powershell -EncodedCommand ..." -ForegroundColor Cyan
powershell.exe -NoProfile -EncodedCommand $enc

Write-Host "[+] Selesai. Cek Wazuh: rule 100100 (encoded command) dan Sysmon Event 1." -ForegroundColor Green
