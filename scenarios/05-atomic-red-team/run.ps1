<#
  Skenario 05: Atomic Red Team.
  Jalankan DI VM Windows sebagai Administrator.
  Menjalankan beberapa atomic test yang terpetakan ke MITRE ATT&CK,
  lalu petakan alert-nya di Wazuh.

  Test dipanggil berdasarkan NAMA (bukan nomor) supaya tidak rusak
  kalau Red Canary menambah/mengurutkan ulang test di repo atomics.
#>
param([switch]$CheckOnly)

$mod = "C:\AtomicRedTeam\invoke-atomicredteam\Invoke-AtomicRedTeam.psd1"
if (-not (Test-Path $mod)) {
  Write-Warning "Atomic Red Team belum terpasang. Jalankan ulang: vagrant provision windows"
  exit 1
}
Import-Module $mod -Force
$PSDefaultParameterValues = @{ "Invoke-AtomicTest:PathToAtomicsFolder" = "C:\AtomicRedTeam\atomics" }

# Daftar test Windows yang ramah lab (tidak merusak, ada cleanup)
$tests = @(
  @{ Tech = "T1059.001"; Name = "PowerShell Command Execution" },              # encoded PowerShell
  @{ Tech = "T1053.005"; Name = "Scheduled task Local" },                      # schtasks /create
  @{ Tech = "T1087.001"; Name = "Enumerate all accounts on Windows (Local)" }, # net user / localgroup
  @{ Tech = "T1105";     Name = "certutil download (urlcache)" }               # LOLBin download
)

foreach ($t in $tests) {
  Write-Host "`n[*] $($t.Tech) :: $($t.Name)" -ForegroundColor Cyan
  try {
    if ($CheckOnly) {
      Invoke-AtomicTest $t.Tech -TestNames $t.Name -CheckPrereqs
    } else {
      Invoke-AtomicTest $t.Tech -TestNames $t.Name -GetPrereqs | Out-Null
      Invoke-AtomicTest $t.Tech -TestNames $t.Name
      Start-Sleep 3
      Invoke-AtomicTest $t.Tech -TestNames $t.Name -Cleanup
    }
  } catch {
    Write-Warning "Test $($t.Tech) gagal: $($_.Exception.Message)"
  }
}

Write-Host "`n[+] Selesai. Petakan alert di Wazuh > MITRE ATT&CK." -ForegroundColor Green
