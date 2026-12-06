<#
  Mini SOC Lab - orkestrator satu perintah (Windows host, PowerShell).

  Pemakaian:
    .\lab.ps1                  # all: preflight -> up -> attack -> evidence
    .\lab.ps1 preflight        # cek VirtualBox, Vagrant, RAM, disk
    .\lab.ps1 up               # bangun VM bertahap (wazuh -> windows -> kali)
    .\lab.ps1 attack           # jalankan 5 skenario serangan + kumpulkan bukti
    .\lab.ps1 attack -Only 01,04   # hanya skenario tertentu
    .\lab.ps1 evidence         # ekspor alert jadi output/evidence/coverage.md
    .\lab.ps1 status           # cek kesehatan Wazuh + agent
    .\lab.ps1 creds            # tampilkan password dashboard
    .\lab.ps1 halt | destroy   # matikan / hapus semua VM

  Semua output dicatat di output/logs/.
#>
param(
  [ValidateSet('all', 'preflight', 'up', 'attack', 'evidence', 'status', 'creds', 'halt', 'destroy')]
  [string]$Action = 'all',
  [string[]]$Only = @('01', '02', '03', '04', '05'),
  [switch]$SkipKali
)

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
# "-Only 02,04" diparse PowerShell sebagai angka (2,4); samakan jadi "02","04"
$Only = @($Only | ForEach-Object { '{0:D2}' -f [int]"$_" })
$vagrantBin = 'C:\Program Files\Vagrant\bin'
if ((Test-Path $vagrantBin) -and ($env:Path -notlike "*$vagrantBin*")) { $env:Path = "$vagrantBin;$env:Path" }
$LogDir = Join-Path $PSScriptRoot 'output\logs'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

function Info($m) { Write-Host "[*] $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "[+] $m" -ForegroundColor Green }
function Warn($m) { Write-Host "[!] $m" -ForegroundColor Yellow }

# Jalankan vagrant, tampilkan + simpan log, gagal kalau exit code != 0
function Invoke-Vagrant {
  param([string]$Step, [string[]]$VArgs, [switch]$AllowFail)
  $log = Join-Path $LogDir ("{0:yyyyMMdd-HHmmss}-{1}.log" -f (Get-Date), $Step)
  Info "vagrant $($VArgs -join ' ')   (log: output\logs\$(Split-Path $log -Leaf))"
  $prev = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
  & vagrant @VArgs 2>&1 | ForEach-Object { "$_" } | Tee-Object -FilePath $log
  $code = $LASTEXITCODE
  $ErrorActionPreference = $prev
  if ($code -ne 0 -and -not $AllowFail) { throw "Langkah '$Step' gagal (exit $code). Lihat $log" }
  return $code
}

function Invoke-WinScenario($Id, $Path) {
  $cmd = "powershell -NoProfile -ExecutionPolicy Bypass -File C:\vagrant\$Path"
  Invoke-Vagrant "scenario-$Id" @('winrm', 'windows', '-e', '-s', 'powershell', '-c', $cmd) -AllowFail | Out-Null
}

function Step-Preflight {
  Info 'Preflight check'
  $vbox = 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe'
  if (-not (Test-Path $vbox)) { throw 'VirtualBox belum terpasang: winget install Oracle.VirtualBox' }
  Ok ("VirtualBox " + (& $vbox --version))
  if (-not (Get-Command vagrant -ErrorAction SilentlyContinue)) { throw 'Vagrant belum terpasang: winget install Hashicorp.Vagrant' }
  Ok ((& vagrant --version) -join '')

  $os = Get-CimInstance Win32_OperatingSystem
  $freeGB = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
  function EnvInt($name, $def) { $v = [Environment]::GetEnvironmentVariable($name); if ($v) { [int]$v } else { $def } }
  $kali = if ($SkipKali) { 0 } else { EnvInt 'KALI_RAM' 1536 }
  $needGB = [math]::Round(((EnvInt 'WAZUH_RAM' 4608) + (EnvInt 'WIN_RAM' 3072) + $kali) / 1024, 1)
  if ($freeGB -lt $needGB) {
    Warn "RAM kosong $freeGB GB, VM butuh ~$needGB GB. Tutup aplikasi berat (Chrome, Steam, Notion, dll) supaya lab tidak lambat/crash."
  } else { Ok "RAM kosong $freeGB GB (butuh ~$needGB GB)" }

  $disk = [math]::Round((Get-PSDrive C).Free / 1GB)
  if ($disk -lt 60) { Warn "Disk C: tinggal $disk GB (disarankan >= 60 GB)" } else { Ok "Disk C: kosong $disk GB" }
  if ((Get-CimInstance Win32_ComputerSystem).HypervisorPresent) {
    Warn 'Hyper-V/WSL aktif: VirtualBox tetap jalan tapi lebih lambat (mode NEM). Ini normal.'
  }
}

function Step-Up {
  Info 'Bangun VM bertahap supaya RAM tidak melonjak bersamaan'
  Invoke-Vagrant 'up-wazuh'   @('up', 'wazuh')   | Out-Null
  Invoke-Vagrant 'up-windows' @('up', 'windows') | Out-Null
  if (-not $SkipKali) { Invoke-Vagrant 'up-kali' @('up', 'kali') | Out-Null }
  Step-Status
  Ok 'Lab siap. Dashboard: https://localhost:8443  (user admin, password: .\lab.ps1 creds)'
}

function Step-Status {
  Invoke-Vagrant 'status' @('ssh', 'wazuh', '-c', 'sudo bash /vagrant/scripts/wazuh-server/verify-lab.sh') -AllowFail | Out-Null
}

# Kalau "vagrant up windows" sempat timeout, synced folder C:\vagrant tidak dibuat.
# Buat ulang link ke shared folder VirtualBox (\\vboxsvr\vagrant). UNC disusun dari
# [char]92 karena backslash ganda hilang saat lewat vagrant winrm.
function Ensure-WinShare {
  $ps = '$b=[string][char]92; if (-not (Test-Path C:\vagrant\scenarios)) { if (Test-Path C:\vagrant) { (Get-Item C:\vagrant).Delete() }; ' +
        'New-Item -ItemType SymbolicLink -Path C:\vagrant -Target ($b+$b+''vboxsvr''+$b+''vagrant'') | Out-Null }; Test-Path C:\vagrant\scenarios'
  Invoke-Vagrant 'win-share' @('winrm', 'windows', '-s', 'powershell', '-c', $ps) -AllowFail | Out-Null
}

function Step-Attack {
  if ($Only | Where-Object { $_ -ne '01' }) { Ensure-WinShare }
  $since = (Get-Date).ToUniversalTime().AddMinutes(-1).ToString('yyyy-MM-ddTHH:mm')
  Info "Mulai simulasi serangan (alert dihitung sejak $since UTC)"

  if ('01' -in $Only) {
    if ($SkipKali) { Warn 'Skenario 01 dilewati (-SkipKali)' }
    else { Invoke-Vagrant 'scenario-01' @('ssh', 'kali', '-c', 'bash /vagrant/scenarios/01-brute-force-smb/run.sh') -AllowFail | Out-Null }
  }
  if ('02' -in $Only) { Invoke-WinScenario '02' 'scenarios\02-encoded-powershell\run.ps1' }
  if ('03' -in $Only) {
    Invoke-WinScenario '03' 'scenarios\03-persistence-akun-dan-schtask\run.ps1'
    Start-Sleep 10
    Invoke-WinScenario '03-cleanup' 'scenarios\03-persistence-akun-dan-schtask\cleanup.ps1'
  }
  if ('04' -in $Only) { Invoke-WinScenario '04' 'scenarios\04-file-integrity-monitoring\run.ps1' }
  if ('05' -in $Only) { Invoke-WinScenario '05' 'scenarios\05-atomic-red-team\run.ps1' }

  Info 'Tunggu 60 detik supaya semua event sampai ke Wazuh...'
  Start-Sleep 60
  Step-Evidence $since
}

function Step-Evidence([string]$Since = '1970-01-01') {
  Invoke-Vagrant 'evidence' @('ssh', 'wazuh', '-c', "sudo bash /vagrant/scripts/wazuh-server/collect-evidence.sh $Since") | Out-Null
  Ok 'Laporan coverage: output\evidence\coverage.md'
}

Write-Host "`n=== Mini SOC Lab :: $Action ===`n" -ForegroundColor Magenta
switch ($Action) {
  'preflight' { Step-Preflight }
  'up'        { Step-Preflight; Step-Up }
  'attack'    { Step-Attack }
  'evidence'  { Step-Evidence }
  'status'    { Step-Status }
  'creds'     { Get-Content (Join-Path $PSScriptRoot 'output\credentials.txt') }
  'halt'      { Invoke-Vagrant 'halt' @('halt') | Out-Null }
  'destroy'   { Invoke-Vagrant 'destroy' @('destroy', '-f') | Out-Null }
  'all'       { Step-Preflight; Step-Up; Step-Attack }
}
