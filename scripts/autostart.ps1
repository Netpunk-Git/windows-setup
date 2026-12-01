# =====================================================================
#  Teil: Programme aus dem Autostart nehmen
#  - Deaktiviert Autostart-Eintraege so, wie es der Task-Manager tut
#    (StartupApproved). Der Eintrag des Programms bleibt, wird aber nicht
#    mehr ausgefuehrt - auch wenn das Programm ihn spaeter neu schreibt.
#  - Deckt auch Store-Apps (StartupTask) ab, z.B. Teams.
#  - Laeuft bei install.ps1 und zusaetzlich bei jeder Anmeldung, weil
#    manche Programme ihren Autostart erst beim ersten Start anlegen.
#  - Bewusst ASCII (keine Umlaute) fuer Windows PowerShell 5.1.
# =====================================================================

# Alles, was im Namen oder Befehl einen dieser Begriffe enthaelt
$Patterns = @('Discord', 'Steam', 'Battle.net', 'Spotify', 'Teams', 'MSTeams', 'Outlook')

function Test-Match([string]$text) {
    foreach ($p in $Patterns) { if ($text -like "*$p*") { return $true } }
    return $false
}

# Wert fuer "deaktiviert": 03 00 00 00 + Zeitstempel (FILETIME)
$disabled = [byte[]](@(3, 0, 0, 0) + [BitConverter]::GetBytes([DateTime]::Now.ToFileTime()))

function Disable-Startup($runKey, $approvedKey) {
    if (-not (Test-Path $runKey)) { return }
    $props = Get-ItemProperty -Path $runKey
    foreach ($name in $props.PSObject.Properties.Name) {
        if ($name -like 'PS*') { continue }
        $cmd = [string]$props.$name
        if ((Test-Match $name) -or (Test-Match $cmd)) {
            if (-not (Test-Path $approvedKey)) { New-Item -Path $approvedKey -Force | Out-Null }
            $cur = (Get-ItemProperty -Path $approvedKey -Name $name -ErrorAction SilentlyContinue).$name
            if (-not $cur -or $cur[0] -ne 3) {
                New-ItemProperty -Path $approvedKey -Name $name -Value $disabled -PropertyType Binary -Force | Out-Null
                Write-Host "  > Autostart aus: $name" -ForegroundColor Green
            }
        }
    }
}

$sa = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'
Disable-Startup 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' "HKCU:\$sa\Run"

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if ($isAdmin) {
    Disable-Startup 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'             "HKLM:\$sa\Run"
    Disable-Startup 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run' "HKLM:\$sa\Run32"
}

# Verknuepfungen im Autostart-Ordner
$startupDir = [Environment]::GetFolderPath('Startup')
Get-ChildItem $startupDir -Filter '*.lnk' -ErrorAction SilentlyContinue | Where-Object { Test-Match $_.BaseName } | ForEach-Object {
    $key = "HKCU:\$sa\StartupFolder"
    if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
    New-ItemProperty -Path $key -Name $_.Name -Value $disabled -PropertyType Binary -Force | Out-Null
    Write-Host "  > Autostart aus: $($_.BaseName)" -ForegroundColor Green
}

# Store-Apps (StartupTask), State 1 = vom Benutzer deaktiviert
$appData = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData'
if (Test-Path $appData) {
    Get-ChildItem $appData -ErrorAction SilentlyContinue | Where-Object { Test-Match $_.PSChildName } | ForEach-Object {
        Get-ChildItem $_.PSPath -ErrorAction SilentlyContinue | ForEach-Object {
            $state = (Get-ItemProperty $_.PSPath -Name State -ErrorAction SilentlyContinue).State
            if ($null -ne $state -and $state -ne 1) {
                Set-ItemProperty $_.PSPath -Name State -Value 1
                Write-Host "  > Autostart aus: $($_.PSChildName)" -ForegroundColor Green
            }
        }
    }
}
