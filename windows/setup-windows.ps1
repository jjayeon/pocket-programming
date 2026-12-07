#Requires -RunAsAdministrator
param(
    [string]$DistroName = "Ubuntu-24.04",
    [string]$LinuxHostname = "minibox",
    [string]$Memory = "",
    [int]$Processors = 0,
    [string]$Swap = "",
    [string]$TaskName = "WSL2-KeepAlive"
)

$ErrorActionPreference = "Stop"

Write-Host "==> 1. Updating WSL2 engine & verifying distro '$DistroName'..." -ForegroundColor Cyan
Write-Host "    Running 'wsl.exe --update' to ensure modern WSL2 engine (vmIdleTimeout & systemd support)..." -ForegroundColor Gray
wsl.exe --update

$distros = wsl.exe -l -q | ForEach-Object { $_.Trim() -replace "`0", "" } | Where-Object { $_ -ne "" }
if ($distros -notcontains $DistroName) {
    throw "Distro '$DistroName' not found. Installed distros: $($distros -join ', '). Install it first with: wsl --install -d $DistroName"
}
Write-Host "    Verified distro '$DistroName' is installed." -ForegroundColor Gray

Write-Host "==> 2. Calculating safe WSL2 resource limits from host hardware..." -ForegroundColor Cyan
$cs = Get-CimInstance Win32_ComputerSystem
$totalRamGB = [math]::Floor($cs.TotalPhysicalMemory / 1GB)
$logicalProcs = [int]$cs.NumberOfLogicalProcessors

if ($totalRamGB -lt 8) {
    throw "Host has only ${totalRamGB}GB RAM; at least 8GB is recommended for always-on WSL2."
}

$calcRamGB = [math]::Min(24, [math]::Max(4, [math]::Floor($totalRamGB * 0.5)))
if ([string]::IsNullOrWhiteSpace($Memory)) {
    $Memory = "${calcRamGB}GB"
}

if ($Processors -le 0) {
    $Processors = [math]::Min(8, [math]::Max(2, [math]::Floor($logicalProcs * 0.5)))
}

if ([string]::IsNullOrWhiteSpace($Swap)) {
    $calcSwapGB = [math]::Min(8, [math]::Max(2, [math]::Floor($calcRamGB * 0.25)))
    $Swap = "${calcSwapGB}GB"
}
Write-Host "    Host detected: ${totalRamGB}GB RAM, $logicalProcs logical CPUs -> Allocating Memory=$Memory, Processors=$Processors, Swap=$Swap" -ForegroundColor Gray

Write-Host "==> 3. Modifying active Windows power scheme (SCHEME_CURRENT)..." -ForegroundColor Cyan
Write-Host "    Setting AC standby sleep timeout to 0 (Never)..." -ForegroundColor Gray
powercfg /change standby-timeout-ac 0
Write-Host "    Unhiding 'System unattended sleep timeout' (GUID 7bc4a2f9-d8fc-4469-b07b-33eb785aaca0) and setting AC timeout to 0..." -ForegroundColor Gray
powercfg -attributes SUB_SLEEP 7bc4a2f9-d8fc-4469-b07b-33eb785aaca0 -ATTRIB_HIDE
powercfg /setacvalueindex SCHEME_CURRENT SUB_SLEEP 7bc4a2f9-d8fc-4469-b07b-33eb785aaca0 0
Write-Host "    Reloading active Windows power scheme..." -ForegroundColor Gray
powercfg /setactive SCHEME_CURRENT

Write-Host "==> 4. Configuring global WSL2 settings at '$env:USERPROFILE\.wslconfig'..." -ForegroundColor Cyan
$wslConfigPath = Join-Path $env:USERPROFILE ".wslconfig"
if (Test-Path $wslConfigPath) {
    $timestamp = Get-Date -Format "yyyyMMddHHmmss"
    $backupPath = "$wslConfigPath.bak.$timestamp"
    Write-Host "    Existing .wslconfig found -> Backing up previous version to: $backupPath" -ForegroundColor Yellow
    Copy-Item -Path $wslConfigPath -Destination $backupPath -Force
}

$wslConfig = @"
[general]
instanceIdleTimeout=-1

[wsl2]
vmIdleTimeout=-1
memory=$Memory
processors=$Processors
swap=$Swap
"@
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
Write-Host "    Writing new BOM-free UTF-8 config to: $wslConfigPath" -ForegroundColor Gray
[System.IO.File]::WriteAllText($wslConfigPath, $wslConfig, $utf8NoBom)

Write-Host "==> 5. Writing '/etc/wsl.conf' inside '$DistroName' (systemd=true, hostname=$LinuxHostname)..." -ForegroundColor Cyan
$ts = Get-Date -Format 'yyyyMMddHHmmss'
wsl.exe -d $DistroName -u root -- sh -c "if [ -f /etc/wsl.conf ]; then cp /etc/wsl.conf /etc/wsl.conf.bak.$ts && echo '    Existing /etc/wsl.conf backed up to /etc/wsl.conf.bak.$ts'; fi; printf '[boot]\nsystemd=true\n\n[network]\nhostname=$LinuxHostname\ngenerateHosts=true\n' > /etc/wsl.conf && echo '    Wrote [boot] systemd=true and [network] hostname=$LinuxHostname to /etc/wsl.conf'"

Write-Host "==> 6. Shutting down WSL2 and registering Windows Scheduled Task '$TaskName'..." -ForegroundColor Cyan
Write-Host "    Running 'wsl.exe --shutdown' to apply .wslconfig and /etc/wsl.conf..." -ForegroundColor Gray
wsl.exe --shutdown

$action = New-ScheduledTaskAction -Execute "wsl.exe" -Argument "-d $DistroName -u root -- sleep infinity" -WorkingDirectory "$env:USERPROFILE"
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType S4U -RunLevel Highest
$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -ExecutionTimeLimit (New-TimeSpan -Days 0) `
    -MultipleInstances IgnoreNew

Write-Host "    Registering Task Scheduler job '$TaskName' (User: $env:USERNAME, LogonType: S4U, Trigger: AtLogOn)..." -ForegroundColor Gray
Register-ScheduledTask `
    -TaskName $TaskName `
    -Action $action `
    -Trigger $trigger `
    -Principal $principal `
    -Settings $settings `
    -Force | Out-Null

Write-Host "    Starting Scheduled Task '$TaskName' now..." -ForegroundColor Gray
Start-ScheduledTask -TaskName $TaskName

Write-Host "`nDone! Open '$DistroName', verify 'ps -p 1 -o comm=' prints 'systemd' and 'pgrep -a sleep' shows 'sleep infinity', then run ./ubuntu/setup-ubuntu.sh." -ForegroundColor Green
