<#
  Skenario 03: Persistence - buat akun baru + tambah ke admin + scheduled task.
  Jalankan DI VM Windows sebagai Administrator.
  Semua yang dibuat jinak dan dibersihkan lagi di bagian cleanup.
#>

Write-Host "[*] 1. Buat user backdoor..." -ForegroundColor Cyan
net user svc_backup P@ssw0rdLab123 /add

Write-Host "[*] 2. Tambahkan ke grup Administrators..." -ForegroundColor Cyan
net localgroup administrators svc_backup /add

Write-Host "[*] 3. Buat scheduled task yang jalan tiap logon..." -ForegroundColor Cyan
schtasks /create /tn "LabUpdater" /tr "powershell.exe -NoProfile -Command Write-Output lab" /sc onlogon /ru SYSTEM /f

Write-Host "[*] 4. Discovery: lihat info akun..." -ForegroundColor Cyan
whoami /all | Out-Null

Write-Host "[+] Selesai. Cek Wazuh rule 100101, 100102, 100103." -ForegroundColor Green
Write-Host ""
Write-Host "--- CLEANUP (jalankan untuk mengembalikan sistem) ---" -ForegroundColor Yellow
Write-Host "net user svc_backup /delete"
Write-Host "schtasks /delete /tn LabUpdater /f"
