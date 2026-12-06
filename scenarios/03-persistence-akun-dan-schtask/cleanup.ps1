# Bersihkan artefak skenario 03. Jalankan sebagai Administrator.
net user svc_backup /delete 2>$null
schtasks /delete /tn "LabUpdater" /f 2>$null
Write-Host "[+] Artefak skenario 03 dibersihkan." -ForegroundColor Green
