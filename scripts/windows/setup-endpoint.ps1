<#
  Setup endpoint Windows untuk Mini SOC Lab.
  Dipanggil otomatis oleh Vagrant. Bisa juga dijalankan manual (PowerShell as Administrator):
    .\setup-endpoint.ps1 -ManagerIp 192.168.56.10

  Yang dilakukan:
    1. Audit policy + PowerShell Script Block Logging
    2. Install Sysmon (config sysmon-modular)
    3. Install Wazuh agent dan daftarkan ke manager
    4. Buat user korban "labuser" (untuk skenario brute force)
    5. Buat folder C:\LabSecrets (untuk skenario FIM)
    6. Install Atomic Red Team (untuk skenario 05)
#>
param(
  [string]$ManagerIp    = "192.168.56.10",
  [string]$AgentVersion = "4.14.11-1",
  [string]$AgentName    = "win-endpoint",
  [string]$LabUser      = "labuser",
  [string]$LabPassword  = "Summer2026!",
  [string]$StaticIp     = "192.168.56.20",
  [switch]$SkipAtomic
)

$ErrorActionPreference = "Stop"
$ProgressPreference    = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Tmp = "C:\SocLabSetup"
New-Item -ItemType Directory -Force -Path $Tmp | Out-Null

function Info($m) { Write-Host "[*] $m" -ForegroundColor Cyan }
function Done($m) { Write-Host "[+] $m" -ForegroundColor Green }

# ---------------------------------------------------------------- 0. Jaringan host-only
# Box gusztavvargadr/windows-10 sering tidak menerapkan IP statis dari private_network
# dan malah ambil DHCP (mis. .102). Akibatnya Kali tidak bisa menyerang target .20.
# Paksa IP statis + profil Private (kalau Public, firewall blok SMB dari Kali).
Info "Pastikan adapter host-only pakai IP statis $StaticIp (Private)..."
$hostOnly = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
  Where-Object { $_.IPAddress -like "192.168.56.*" } | Select-Object -First 1
if ($hostOnly) {
  $ifa = $hostOnly.InterfaceAlias
  if ($hostOnly.IPAddress -ne $StaticIp) {
    Remove-NetIPAddress -InterfaceAlias $ifa -AddressFamily IPv4 -Confirm:$false -ErrorAction SilentlyContinue
    Set-NetIPInterface -InterfaceAlias $ifa -Dhcp Disabled -ErrorAction SilentlyContinue
    New-NetIPAddress -InterfaceAlias $ifa -IPAddress $StaticIp -PrefixLength 24 -ErrorAction SilentlyContinue | Out-Null
  }
  Set-NetConnectionProfile -InterfaceAlias $ifa -NetworkCategory Private -ErrorAction SilentlyContinue
  Done "Host-only: $StaticIp di '$ifa' (Private)"
} else {
  Write-Warning "Adapter host-only 192.168.56.x tidak ditemukan; cek konfigurasi jaringan VM."
}

# ---------------------------------------------------------------- 1. Logging
Info "Aktifkan audit policy (logon, process creation, account management)..."
auditpol /set /subcategory:"Logon" /success:enable /failure:enable | Out-Null
auditpol /set /subcategory:"Process Creation" /success:enable | Out-Null
auditpol /set /subcategory:"User Account Management" /success:enable /failure:enable | Out-Null
auditpol /set /subcategory:"Other Object Access Events" /success:enable | Out-Null

# Tampilkan command line di Event 4688
New-Item -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\Audit" -Force | Out-Null
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\Audit" `
  -Name "ProcessCreationIncludeCmdLine_Enabled" -Value 1 -Type DWord

Info "Aktifkan PowerShell Script Block Logging (Event 4104)..."
$sbl = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging"
New-Item -Path $sbl -Force | Out-Null
Set-ItemProperty -Path $sbl -Name "EnableScriptBlockLogging" -Value 1 -Type DWord
Done "Logging aktif"

# ---------------------------------------------------------------- 2. Sysmon
if (-not (Get-Service -Name Sysmon64 -ErrorAction SilentlyContinue)) {
  Info "Download dan install Sysmon..."
  Invoke-WebRequest "https://download.sysinternals.com/files/Sysmon.zip" -OutFile "$Tmp\Sysmon.zip"
  Expand-Archive "$Tmp\Sysmon.zip" -DestinationPath "$Tmp\Sysmon" -Force
  # Config Sysmon disimpan di repo (SwiftOnSecurity sysmon-config) supaya build reproducible.
  $localCfg = Join-Path $PSScriptRoot "sysmonconfig.xml"
  if (-not (Test-Path $localCfg)) { $localCfg = "C:\vagrant\scripts\windows\sysmonconfig.xml" }
  if (Test-Path $localCfg) {
    Copy-Item $localCfg "$Tmp\sysmonconfig.xml" -Force
  } else {
    Invoke-WebRequest "https://raw.githubusercontent.com/SwiftOnSecurity/sysmon-config/master/sysmonconfig-export.xml" `
      -OutFile "$Tmp\sysmonconfig.xml"
  }
  & "$Tmp\Sysmon\Sysmon64.exe" -accepteula -i "$Tmp\sysmonconfig.xml" | Out-Null
  Done "Sysmon terpasang"
} else { Info "Sysmon sudah ada, skip." }

# ---------------------------------------------------------------- 3. Wazuh agent
$svc = Get-Service -Name WazuhSvc, Wazuh -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $svc) {
  Info "Download Wazuh agent $AgentVersion..."
  $msi = "$Tmp\wazuh-agent.msi"
  Invoke-WebRequest "https://packages.wazuh.com/4.x/windows/wazuh-agent-$AgentVersion.msi" -OutFile $msi
  Info "Install agent dan daftarkan ke manager $ManagerIp..."
  Start-Process msiexec.exe -Wait -ArgumentList "/i `"$msi`" /q WAZUH_MANAGER=`"$ManagerIp`" WAZUH_AGENT_NAME=`"$AgentName`""
  $svc = Get-Service -Name WazuhSvc, Wazuh -ErrorAction SilentlyContinue | Select-Object -First 1
}
if ($svc) {
  Restart-Service -Name $svc.Name -Force
  Done "Wazuh agent jalan (service: $($svc.Name))"
} else {
  Write-Warning "Service Wazuh agent tidak ditemukan. Cek C:\Program Files (x86)\ossec-agent\ossec.log"
}

# ---------------------------------------------------------------- 4. User korban
if (-not (Get-LocalUser -Name $LabUser -ErrorAction SilentlyContinue)) {
  Info "Buat user korban '$LabUser' (password lemah, KHUSUS LAB)..."
  $pw = ConvertTo-SecureString $LabPassword -AsPlainText -Force
  New-LocalUser -Name $LabUser -Password $pw -PasswordNeverExpires | Out-Null
  Add-LocalGroupMember -Group "Users" -Member $LabUser
  Done "User $LabUser dibuat"
}
# Pastikan SMB bisa diakses dari Kali
Set-NetFirewallRule -DisplayGroup "File and Printer Sharing" -Enabled True -Profile Any -ErrorAction SilentlyContinue
# Matikan account lockout supaya brute force bisa didemokan
net accounts /lockoutthreshold:0 | Out-Null

# ---------------------------------------------------------------- 5. Folder FIM
New-Item -ItemType Directory -Force -Path "C:\LabSecrets" | Out-Null
if (-not (Test-Path "C:\LabSecrets\gaji-karyawan.txt")) {
  "DOKUMEN DUMMY LAB - data palsu untuk uji FIM" | Out-File "C:\LabSecrets\gaji-karyawan.txt" -Encoding utf8
}
Done "Folder C:\LabSecrets siap"

# ---------------------------------------------------------------- 6. Atomic Red Team
if (-not $SkipAtomic -and -not (Test-Path "C:\AtomicRedTeam\atomics")) {
  Info "Install Atomic Red Team (folder dikecualikan dari Defender, KHUSUS LAB)..."
  Add-MpPreference -ExclusionPath "C:\AtomicRedTeam" -ErrorAction SilentlyContinue
  try {
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force | Out-Null
    Set-PSRepository -Name PSGallery -InstallationPolicy Trusted
    Install-Module -Name powershell-yaml -Force -Scope AllUsers
    IEX (IWR "https://raw.githubusercontent.com/redcanaryco/invoke-atomicredteam/master/install-atomicredteam.ps1" -UseBasicParsing)
    Install-AtomicRedTeam -getAtomics -Force
    Done "Atomic Red Team terpasang di C:\AtomicRedTeam"
  } catch {
    Write-Warning "Atomic Red Team gagal dipasang: $($_.Exception.Message). Lab tetap bisa dipakai untuk skenario 01-04."
  }
}

Done "Endpoint Windows siap. Cek agent di dashboard Wazuh > Agents."
